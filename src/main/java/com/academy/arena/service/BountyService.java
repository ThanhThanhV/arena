package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.dto.Epic13Dtos.BountyBoardDto;
import com.academy.arena.dto.Epic13Dtos.BountyQuestDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Epic 13 / BL-61 — "Lịch Luyện" theo bản gốc: mỗi ngày có bảng nhiệm vụ; cử anh hùng đạt điều kiện
 * (số sao tối thiểu, có đủ hệ yêu cầu) đi làm nhiệm vụ có thời gian, hết giờ thì nhận thưởng.
 * "Phái nhanh" tự chọn tướng phù hợp. Bảng lưu trong PlayerProfile.bountyBoard (chuỗi), làm mới mỗi ngày.
 * Mã hóa 1 nhiệm vụ: id|stars|minutes|slots|minStars|factions(,)|heroIds(-)|startEpoch|claimed(0/1)  — nối bằng ';'
 */
@Service
public class BountyService {

    public static final int BOARD_SIZE = 6;
    public static final long REFRESH_GEMS = 20L;
    private static final int[] DURATIONS = {60, 120, 240, 480};
    private static final String[] NAMES = {
            "Tuần tra Cổng Học Viện", "Hộ tống thương đoàn", "Truy bắt kẻ trộm sách cấm", "Thám hiểm hầm ngầm",
            "Canh giữ Tháp Chuông", "Thu thập thảo dược", "Diệt quái rừng Sương Mù", "Điều tra tàn tích cổ",
            "Bảo vệ lễ hội trường", "Săn thưởng truy nã"
    };

    private static final class Quest {
        int id;
        int stars;
        int minutes;
        int slots;
        int minStars;
        List<Faction> factions = new ArrayList<>();
        List<Long> heroIds = new ArrayList<>();
        long startEpoch;
        boolean claimed;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final GameCatalog catalog;

    public BountyService(PlayerBootstrapService bootstrapService,
                         PlayerProfileRepository playerRepo,
                         HeroInstanceRepository heroRepo,
                         GameCatalog catalog) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
    }

    @Transactional
    public BountyBoardDto getBoard() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<Quest> qs = loadOrGenerate(p);
        return toDto(qs);
    }

    @Transactional
    public BountyBoardDto refresh() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<Quest> qs = loadOrGenerate(p);
        if (p.getGems() < REFRESH_GEMS) {
            throw new IllegalStateException("Cần " + REFRESH_GEMS + " Kim Cương để làm mới Lịch Luyện.");
        }
        p.setGems(p.getGems() - REFRESH_GEMS);
        // Giữ nhiệm vụ đang làm / chưa nhận; thay các nhiệm vụ còn trống
        Random rng = new Random(System.nanoTime());
        int nextId = qs.stream().mapToInt(q -> q.id).max().orElse(0) + 1;
        List<Quest> out = new ArrayList<>();
        for (Quest q : qs) {
            if (!q.heroIds.isEmpty() && !q.claimed) {
                out.add(q);
            }
        }
        while (out.size() < BOARD_SIZE) {
            out.add(randomQuest(nextId++, rng));
        }
        save(p, out);
        return toDto(out);
    }

    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Transactional
    public BountyBoardDto dispatch(int questId, List<Long> heroIds, boolean quick) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<Quest> qs = loadOrGenerate(p);
        Quest q = qs.stream().filter(x -> x.id == questId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy nhiệm vụ #" + questId));
        if (!q.heroIds.isEmpty()) {
            throw new IllegalStateException("Nhiệm vụ này đã có anh hùng thực hiện.");
        }
        Set<Long> busy = busyHeroIds(qs);
        Map<Long, HeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .collect(Collectors.toMap(HeroInstance::getId, h -> h));
        List<Long> chosen = quick ? autoPick(q, owned.values(), busy) : (heroIds == null ? List.of() : heroIds);
        validate(q, chosen, owned, busy);
        q.heroIds = new ArrayList<>(chosen);
        q.startEpoch = Instant.now().getEpochSecond();
        save(p, qs);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_RISKS, 1);
            if (q.stars >= 5) {
                missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_RISKS_ORANGE, 1);
            }
        }
        return toDto(qs);
    }

    @Transactional
    public BountyBoardDto claim(int questId) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        List<Quest> qs = loadOrGenerate(p);
        Quest q = qs.stream().filter(x -> x.id == questId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy nhiệm vụ #" + questId));
        if (q.heroIds.isEmpty() || q.claimed) {
            throw new IllegalStateException("Nhiệm vụ chưa thực hiện hoặc đã nhận thưởng.");
        }
        if (secondsLeft(q) > 0) {
            throw new IllegalStateException("Nhiệm vụ chưa hoàn thành.");
        }
        applyReward(p, q.stars);
        q.claimed = true;
        save(p, qs);
        return toDto(qs);
    }

    // ---------- helpers ----------

    private static long secondsLeft(Quest q) {
        if (q.heroIds.isEmpty()) {
            return q.minutes * 60L;
        }
        return Math.max(0L, q.startEpoch + q.minutes * 60L - Instant.now().getEpochSecond());
    }

    private static Set<Long> busyHeroIds(List<Quest> qs) {
        Set<Long> busy = new HashSet<>();
        for (Quest q : qs) {
            if (!q.claimed) {
                busy.addAll(q.heroIds);
            }
        }
        return busy;
    }

    private List<Long> autoPick(Quest q, Collection<HeroInstance> heroes, Set<Long> busy) {
        List<HeroInstance> free = heroes.stream()
                .filter(h -> !busy.contains(h.getId()) && h.getStars() >= q.minStars)
                .sorted((a, b) -> Integer.compare(a.getStars(), b.getStars()))
                .toList();
        List<Long> picked = new ArrayList<>();
        Set<Faction> need = new HashSet<>(q.factions);
        // Ưu tiên tướng thuộc hệ yêu cầu
        for (Faction f : q.factions) {
            for (HeroInstance h : free) {
                if (picked.size() >= q.slots) {
                    break;
                }
                if (!picked.contains(h.getId()) && catalog.getHero(h.getTemplateCode()).faction() == f && need.remove(f)) {
                    picked.add(h.getId());
                    break;
                }
            }
        }
        for (HeroInstance h : free) {
            if (picked.size() >= q.slots) {
                break;
            }
            if (!picked.contains(h.getId())) {
                picked.add(h.getId());
            }
        }
        if (!need.isEmpty() || picked.size() < q.slots) {
            throw new IllegalStateException("Không đủ anh hùng rảnh đạt điều kiện (cần " + q.slots + " tướng ≥" + q.minStars + "★"
                    + (q.factions.isEmpty() ? "" : ", có hệ " + q.factions.stream().map(Faction::getDisplayName).collect(Collectors.joining(", "))) + ").");
        }
        return picked;
    }

    private void validate(Quest q, List<Long> chosen, Map<Long, HeroInstance> owned, Set<Long> busy) {
        if (chosen.size() != q.slots || new HashSet<>(chosen).size() != chosen.size()) {
            throw new IllegalArgumentException("Nhiệm vụ cần đúng " + q.slots + " anh hùng khác nhau.");
        }
        Set<Faction> have = new HashSet<>();
        for (Long id : chosen) {
            HeroInstance h = owned.get(id);
            if (h == null) {
                throw new IllegalArgumentException("Không tìm thấy tướng #" + id);
            }
            if (busy.contains(id)) {
                throw new IllegalStateException("Tướng đang làm nhiệm vụ Lịch Luyện khác.");
            }
            if (h.getStars() < q.minStars) {
                throw new IllegalStateException("Cần tướng từ " + q.minStars + "★ trở lên.");
            }
            have.add(catalog.getHero(h.getTemplateCode()).faction());
        }
        if (!have.containsAll(q.factions)) {
            throw new IllegalStateException("Chưa đạt điều kiện hệ của nhiệm vụ.");
        }
    }

    private static void applyReward(PlayerProfile p, int stars) {
        switch (stars) {
            case 1 -> p.setGold(p.getGold() + 15_000L);
            case 2 -> p.setHeroExp(p.getHeroExp() + 20_000L);
            case 3 -> p.setBreakthroughStones(p.getBreakthroughStones() + 120L);
            case 4 -> p.setMagicCrystals(p.getMagicCrystals() + 1);
            default -> {
                p.setGems(p.getGems() + 100L);
                p.setSummonTickets(p.getSummonTickets() + 1);
            }
        }
    }

    private static String rewardLabel(int stars) {
        return switch (stars) {
            case 1 -> "🪙 15K Vàng";
            case 2 -> "📘 20K EXP";
            case 3 -> "🔮 120 Đá Tiến Bậc";
            case 4 -> "🔹 1 Bảo Thạch Ma Lực";
            default -> "💎 100 KC + 🎫 1 Vé Chiêu Mộ";
        };
    }

    private static Quest randomQuest(int id, Random rng) {
        Quest q = new Quest();
        q.id = id;
        double r = rng.nextDouble();
        q.stars = r < 0.30 ? 1 : r < 0.58 ? 2 : r < 0.80 ? 3 : r < 0.94 ? 4 : 5;
        q.minutes = DURATIONS[Math.min(DURATIONS.length - 1, (q.stars - 1) * DURATIONS.length / 5)];
        q.slots = q.stars <= 2 ? 1 : q.stars <= 4 ? 2 : 3;
        q.minStars = q.stars <= 2 ? 3 : q.stars <= 4 ? 4 : 5;
        Faction[] all = java.util.Arrays.stream(Faction.values()).filter(Faction::isCore).toArray(Faction[]::new);
        int nFactions = q.stars <= 1 ? 0 : Math.min(q.slots, q.stars <= 3 ? 1 : 2);
        while (q.factions.size() < nFactions) {
            Faction f = all[rng.nextInt(all.length)];
            if (!q.factions.contains(f)) {
                q.factions.add(f);
            }
        }
        return q;
    }

    private List<Quest> loadOrGenerate(PlayerProfile p) {
        LocalDate today = GameTime.today();
        if (!today.equals(p.getBountyDate()) || p.getBountyBoard() == null || p.getBountyBoard().isBlank()) {
            List<Quest> keep = new ArrayList<>();
            if (p.getBountyBoard() != null && !p.getBountyBoard().isBlank()) {
                for (Quest q : parse(p.getBountyBoard())) {
                    if (!q.heroIds.isEmpty() && !q.claimed) {
                        keep.add(q); // nhiệm vụ đang làm dở vẫn giữ sang ngày mới
                    }
                }
            }
            Random rng = new Random(p.getId() * 31L + today.toEpochDay());
            int nextId = keep.stream().mapToInt(q -> q.id).max().orElse(0) + 1;
            while (keep.size() < BOARD_SIZE) {
                keep.add(randomQuest(nextId++, rng));
            }
            p.setBountyDate(today);
            save(p, keep);
            return keep;
        }
        return parse(p.getBountyBoard());
    }

    private void save(PlayerProfile p, List<Quest> qs) {
        p.setBountyBoard(qs.stream().map(BountyService::encode).collect(Collectors.joining(";")));
        playerRepo.save(p);
    }

    private static String encode(Quest q) {
        return q.id + "|" + q.stars + "|" + q.minutes + "|" + q.slots + "|" + q.minStars + "|"
                + q.factions.stream().map(Enum::name).collect(Collectors.joining(",")) + "|"
                + q.heroIds.stream().map(String::valueOf).collect(Collectors.joining("-")) + "|"
                + q.startEpoch + "|" + (q.claimed ? 1 : 0);
    }

    private static List<Quest> parse(String raw) {
        List<Quest> out = new ArrayList<>();
        for (String s : raw.split(";")) {
            String[] f = s.split("\\|", -1);
            if (f.length < 9) {
                continue;
            }
            Quest q = new Quest();
            q.id = Integer.parseInt(f[0]);
            q.stars = Integer.parseInt(f[1]);
            q.minutes = Integer.parseInt(f[2]);
            q.slots = Integer.parseInt(f[3]);
            q.minStars = Integer.parseInt(f[4]);
            if (!f[5].isBlank()) {
                Arrays.stream(f[5].split(",")).map(Faction::valueOf).forEach(q.factions::add);
            }
            if (!f[6].isBlank()) {
                Arrays.stream(f[6].split("-")).map(Long::valueOf).forEach(q.heroIds::add);
            }
            q.startEpoch = Long.parseLong(f[7]);
            q.claimed = "1".equals(f[8]);
            out.add(q);
        }
        return out;
    }

    private BountyBoardDto toDto(List<Quest> qs) {
        Map<Integer, String> names = new HashMap<>();
        List<BountyQuestDto> out = new ArrayList<>();
        for (Quest q : qs) {
            names.put(q.id, NAMES[Math.floorMod(q.id * 7 + q.stars, NAMES.length)]);
            long left = secondsLeft(q);
            String status = q.claimed ? "CLAIMED" : q.heroIds.isEmpty() ? "OPEN" : left > 0 ? "RUNNING" : "DONE";
            out.add(new BountyQuestDto(q.id, names.get(q.id), q.stars, q.minutes, q.slots, q.minStars,
                    q.factions.stream().map(Enum::name).toList(), rewardLabel(q.stars), List.copyOf(q.heroIds), left, status));
        }
        return new BountyBoardDto(out, REFRESH_GEMS, List.copyOf(busyHeroIds(qs)));
    }
}
