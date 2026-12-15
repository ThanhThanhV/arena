package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattlePassDtos.BattlePassDto;
import com.academy.arena.dto.BattlePassDtos.PassClaimResultDto;
import com.academy.arena.dto.BattlePassDtos.PassLevelDto;
import com.academy.arena.dto.BattlePassDtos.PassRewardDto;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Collectors;

/**
 * BL-64 — Chiến Lệnh (Battle Pass). Mùa 28 ngày, 30 cấp × 100 XP. 2 hàng thưởng: Thường (miễn phí) và Cao cấp
 * (mở bằng Kim Cương — dự án không có nạp tiền thật). XP: nhận thưởng nhiệm vụ ngày +20, tuần +60, mỗi trận +2 (tối đa 40/ngày).
 * Toàn bộ số liệu và phần thưởng là số tự đặt, chờ đối chiếu bản gốc.
 */
@Service
public class BattlePassService {

    public static final int MAX_LEVEL = 30;
    public static final int XP_PER_LEVEL = 100;
    public static final int SEASON_DAYS = 28;
    public static final int DAILY_QUEST_XP = 20;
    public static final int WEEKLY_QUEST_XP = 60;
    public static final int BATTLE_XP = 2;
    public static final int BATTLE_XP_CAP = 40;
    public static final long PREMIUM_GEM_COST = 1000L;
    public static final long LEVEL_GEM_COST = 100L;
    private static final LocalDate SEASON_EPOCH = LocalDate.of(2026, 1, 5);

    private enum Kind { GOLD, HERO_EXP, STONES, GEMS, PREMIUM_TICKET, NORMAL_TICKET, FRIEND_POINTS }

    private record Reward(Kind kind, long amount) {
    }

    private static final Map<Kind, String[]> META = Map.of(
            Kind.GOLD, new String[]{"🪙", "Vàng"},
            Kind.HERO_EXP, new String[]{"📘", "EXP Tướng"},
            Kind.STONES, new String[]{"🔮", "Đá Đột Phá"},
            Kind.GEMS, new String[]{"💎", "Kim Cương"},
            Kind.PREMIUM_TICKET, new String[]{"🎫", "Vé Chiêu Mộ"},
            Kind.NORMAL_TICKET, new String[]{"🎟️", "Vé Triệu Hồi Thường"},
            Kind.FRIEND_POINTS, new String[]{"💗", "Điểm Tình Bạn"}
    );

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;

    public BattlePassService(PlayerBootstrapService bootstrapService, PlayerProfileRepository playerRepo) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
    }

    // ------------------------------------------------------------ bảng thưởng (tự đặt)

    private static Reward freeReward(int level) {
        if (level == MAX_LEVEL) return new Reward(Kind.PREMIUM_TICKET, 3);
        if (level % 10 == 0) return new Reward(Kind.PREMIUM_TICKET, 1);
        if (level % 5 == 0) return new Reward(Kind.NORMAL_TICKET, 2);
        return switch (level % 3) {
            case 1 -> new Reward(Kind.GOLD, 3000L + level * 200L);
            case 2 -> new Reward(Kind.HERO_EXP, 1500L + level * 100L);
            default -> new Reward(Kind.STONES, 10L + level);
        };
    }

    private static Reward premiumReward(int level) {
        if (level == MAX_LEVEL) return new Reward(Kind.PREMIUM_TICKET, 10);
        if (level % 10 == 0) return new Reward(Kind.PREMIUM_TICKET, 3);
        if (level % 5 == 0) return new Reward(Kind.GEMS, 300);
        return switch (level % 3) {
            case 1 -> new Reward(Kind.GEMS, 60);
            case 2 -> new Reward(Kind.STONES, 30L + level * 2L);
            default -> new Reward(Kind.FRIEND_POINTS, 20);
        };
    }

    // ------------------------------------------------------------ cộng XP (gọi từ QuestService)

    @Transactional
    public void addQuestXp(Long playerId, String category) {
        int xp = "DAILY".equals(category) ? DAILY_QUEST_XP : "WEEKLY".equals(category) ? WEEKLY_QUEST_XP : 0;
        if (xp <= 0) return;
        playerRepo.findByIdForUpdate(playerId).ifPresent(p -> {
            ensureSeason(p);
            p.setPassXp(Math.min(MAX_LEVEL * XP_PER_LEVEL, p.getPassXp() + xp));
            playerRepo.save(p);
        });
    }

    @Transactional
    public void addBattleXp(Long playerId) {
        playerRepo.findByIdForUpdate(playerId).ifPresent(p -> {
            ensureSeason(p);
            LocalDate today = GameTime.today();
            if (!today.equals(p.getPassBattleXpDate())) {
                p.setPassBattleXpDate(today);
                p.setPassBattleXpToday(0);
            }
            int add = Math.min(BATTLE_XP, BATTLE_XP_CAP - p.getPassBattleXpToday());
            if (add <= 0) return;
            p.setPassBattleXpToday(p.getPassBattleXpToday() + add);
            p.setPassXp(Math.min(MAX_LEVEL * XP_PER_LEVEL, p.getPassXp() + add));
            playerRepo.save(p);
        });
    }

    // ------------------------------------------------------------ API

    @Transactional
    public BattlePassDto getPass() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        if (ensureSeason(p)) playerRepo.save(p);
        return toDto(p);
    }

    @Transactional
    public PassClaimResultDto claim(int level, boolean premiumTrack) {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureSeason(p);
        if (level < 1 || level > MAX_LEVEL) {
            throw new IllegalArgumentException("Cấp Chiến Lệnh không hợp lệ.");
        }
        if (level > levelOf(p)) {
            throw new IllegalStateException("Chưa đạt cấp " + level + " Chiến Lệnh.");
        }
        if (premiumTrack && !p.isPassPremium()) {
            throw new IllegalStateException("Cần mở Chiến Lệnh Cao Cấp để nhận phần thưởng này.");
        }
        Set<Integer> claimed = parse(premiumTrack ? p.getPassPremiumClaimed() : p.getPassFreeClaimed());
        if (!claimed.add(level)) {
            throw new IllegalStateException("Đã nhận phần thưởng này rồi.");
        }
        Reward r = premiumTrack ? premiumReward(level) : freeReward(level);
        grant(p, r);
        if (premiumTrack) p.setPassPremiumClaimed(join(claimed)); else p.setPassFreeClaimed(join(claimed));
        playerRepo.save(p);
        return new PassClaimResultDto("Nhận " + label(r), toDto(p));
    }

    @Transactional
    public PassClaimResultDto claimAll() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureSeason(p);
        int reached = levelOf(p);
        Set<Integer> free = parse(p.getPassFreeClaimed());
        Set<Integer> prem = parse(p.getPassPremiumClaimed());
        List<String> got = new ArrayList<>();
        for (int lv = 1; lv <= reached; lv++) {
            if (free.add(lv)) {
                Reward r = freeReward(lv);
                grant(p, r);
                got.add(label(r));
            }
            if (p.isPassPremium() && prem.add(lv)) {
                Reward r = premiumReward(lv);
                grant(p, r);
                got.add(label(r));
            }
        }
        if (got.isEmpty()) {
            throw new IllegalStateException("Chưa có phần thưởng Chiến Lệnh nào để nhận.");
        }
        p.setPassFreeClaimed(join(free));
        p.setPassPremiumClaimed(join(prem));
        playerRepo.save(p);
        return new PassClaimResultDto("Đã nhận " + got.size() + " phần thưởng Chiến Lệnh", toDto(p));
    }

    @Transactional
    public PassClaimResultDto unlockPremium() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureSeason(p);
        if (p.isPassPremium()) {
            throw new IllegalStateException("Bạn đã mở Chiến Lệnh Cao Cấp mùa này.");
        }
        spendGems(p, PREMIUM_GEM_COST);
        p.setPassPremium(true);
        playerRepo.save(p);
        return new PassClaimResultDto("Đã mở Chiến Lệnh Cao Cấp!", toDto(p));
    }

    @Transactional
    public PassClaimResultDto buyLevel() {
        PlayerProfile p = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ensureSeason(p);
        if (levelOf(p) >= MAX_LEVEL) {
            throw new IllegalStateException("Chiến Lệnh đã đạt cấp tối đa.");
        }
        spendGems(p, LEVEL_GEM_COST);
        int nextLevelXp = (levelOf(p) + 1) * XP_PER_LEVEL;
        p.setPassXp(Math.min(MAX_LEVEL * XP_PER_LEVEL, nextLevelXp));
        playerRepo.save(p);
        return new PassClaimResultDto("Lên cấp " + levelOf(p) + " Chiến Lệnh!", toDto(p));
    }

    // ------------------------------------------------------------ nội bộ

    private static LocalDate currentSeasonStart() {
        long days = ChronoUnit.DAYS.between(SEASON_EPOCH, GameTime.today());
        return SEASON_EPOCH.plusDays(Math.floorDiv(days, SEASON_DAYS) * SEASON_DAYS);
    }

    /** Sang mùa mới thì xóa tiến độ. Trả về true nếu có thay đổi. */
    private static boolean ensureSeason(PlayerProfile p) {
        LocalDate start = currentSeasonStart();
        if (start.equals(p.getPassSeasonStart())) return false;
        p.setPassSeasonStart(start);
        p.setPassXp(0);
        p.setPassPremium(false);
        p.setPassFreeClaimed("");
        p.setPassPremiumClaimed("");
        p.setPassBattleXpToday(0);
        return true;
    }

    private static int levelOf(PlayerProfile p) {
        return Math.min(MAX_LEVEL, p.getPassXp() / XP_PER_LEVEL);
    }

    private static void spendGems(PlayerProfile p, long cost) {
        if (p.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + "💎).");
        }
        p.setGems(p.getGems() - cost);
    }

    private static void grant(PlayerProfile p, Reward r) {
        switch (r.kind()) {
            case GOLD -> p.setGold(p.getGold() + r.amount());
            case HERO_EXP -> p.setHeroExp(p.getHeroExp() + r.amount());
            case STONES -> p.setBreakthroughStones(p.getBreakthroughStones() + r.amount());
            case GEMS -> p.setGems(p.getGems() + r.amount());
            case PREMIUM_TICKET -> p.setSummonTickets(p.getSummonTickets() + (int) r.amount());
            case NORMAL_TICKET -> p.setNormalSummonTickets(p.getNormalSummonTickets() + (int) r.amount());
            case FRIEND_POINTS -> p.setFriendshipPoints(p.getFriendshipPoints() + (int) r.amount());
        }
    }

    private static String label(Reward r) {
        String[] m = META.get(r.kind());
        return m[0] + " " + m[1] + " ×" + r.amount();
    }

    private static PassRewardDto dto(Reward r) {
        String[] m = META.get(r.kind());
        return new PassRewardDto(m[0], m[1], r.amount());
    }

    private static Set<Integer> parse(String raw) {
        if (raw == null || raw.isBlank()) return new TreeSet<>();
        return Arrays.stream(raw.split(",")).filter(s -> !s.isBlank()).map(String::trim)
                .map(Integer::valueOf).collect(Collectors.toCollection(TreeSet::new));
    }

    private static String join(Set<Integer> set) {
        return set.stream().map(String::valueOf).collect(Collectors.joining(","));
    }

    private BattlePassDto toDto(PlayerProfile p) {
        int level = levelOf(p);
        Set<Integer> free = parse(p.getPassFreeClaimed());
        Set<Integer> prem = parse(p.getPassPremiumClaimed());
        List<PassLevelDto> levels = new ArrayList<>(MAX_LEVEL);
        int claimable = 0;
        for (int lv = 1; lv <= MAX_LEVEL; lv++) {
            boolean reached = lv <= level;
            boolean fc = free.contains(lv);
            boolean pc = prem.contains(lv);
            if (reached && !fc) claimable++;
            if (reached && p.isPassPremium() && !pc) claimable++;
            levels.add(new PassLevelDto(lv, dto(freeReward(lv)), dto(premiumReward(lv)), reached, fc, pc));
        }
        LocalDate start = currentSeasonStart();
        long secondsLeft = Math.max(0L, Duration.between(GameTime.nowDateTime(), start.plusDays(SEASON_DAYS).atStartOfDay()).getSeconds());
        int seasonNumber = (int) (ChronoUnit.DAYS.between(SEASON_EPOCH, start) / SEASON_DAYS) + 1;
        LocalDate today = GameTime.today();
        int battleXpToday = today.equals(p.getPassBattleXpDate()) ? p.getPassBattleXpToday() : 0;
        List<String> sources = new ArrayList<>(new LinkedHashSet<>(List.of(
                "Nhận thưởng Nhiệm vụ ngày: +" + DAILY_QUEST_XP + " XP",
                "Nhận thưởng Nhiệm vụ tuần: +" + WEEKLY_QUEST_XP + " XP",
                "Mỗi trận chiến: +" + BATTLE_XP + " XP (tối đa " + BATTLE_XP_CAP + "/ngày)")));
        return new BattlePassDto(seasonNumber, start.toString(), secondsLeft, level, MAX_LEVEL,
                level >= MAX_LEVEL ? XP_PER_LEVEL : p.getPassXp() % XP_PER_LEVEL, XP_PER_LEVEL, p.getPassXp(),
                p.isPassPremium(), PREMIUM_GEM_COST, LEVEL_GEM_COST, battleXpToday, BATTLE_XP_CAP, claimable, sources, levels);
    }
}
