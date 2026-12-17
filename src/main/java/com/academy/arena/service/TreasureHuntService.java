package com.academy.arena.service;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.Epic13Dtos.MilestoneDto;
import com.academy.arena.dto.Epic13Dtos.TreasureSpinResultDto;
import com.academy.arena.dto.Epic13Dtos.TreasureStateDto;
import com.academy.arena.dto.Epic13Dtos.WheelSlotDto;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;
import java.util.function.BiConsumer;

/**
 * Epic 13 / BL-59 — Tầm Bảo theo bản gốc Học Viện Bá Vương: vòng quay 8 ô (Thường / Cao cấp),
 * thanh May mắn 0/1000 với rương mốc 100/300/500/700/1000, làm mới vòng quay miễn phí mỗi 3 giờ.
 * Giá & phần thưởng là giá trị tự đặt (bản gốc không công bố).
 */
@Service
public class TreasureHuntService {

    public static final int WHEEL_SIZE = 8;
    public static final long NORMAL_GOLD_COST = 5_000L;
    public static final long PREMIUM_GEM_COST = 50L;
    public static final long FREE_REFRESH_SECONDS = 3L * 3600L;
    public static final long PAID_REFRESH_GEMS = 20L;
    public static final int LUCK_MAX = 1000;
    public static final int LUCK_NORMAL = 2;
    public static final int LUCK_PREMIUM = 10;
    private static final int HISTORY_SIZE = 8;

    private record Reward(String code, String label, String icon, String rarity, int weight,
                          BiConsumer<TreasureHuntService, PlayerProfile> apply) {
    }

    private static final List<Reward> NORMAL_POOL = List.of(
            new Reward("GOLD_20K", "20K Vàng", "🪙", "C", 30, (s, p) -> p.setGold(p.getGold() + 20_000L)),
            new Reward("EXP_10K", "10K EXP Tướng", "📘", "C", 26, (s, p) -> p.setHeroExp(p.getHeroExp() + 10_000L)),
            new Reward("STONES_50", "50 Đá Tiến Bậc", "🔮", "C", 22, (s, p) -> p.setBreakthroughStones(p.getBreakthroughStones() + 50L)),
            new Reward("FRIEND_10", "10 Điểm Tình Bạn", "💗", "C", 18, (s, p) -> p.setFriendshipPoints(p.getFriendshipPoints() + 10)),
            new Reward("NORMAL_TICKET", "1 Vé Triệu Hồi Thường", "🎟️", "R", 12, (s, p) -> p.setNormalSummonTickets(p.getNormalSummonTickets() + 1)),
            new Reward("CRYSTAL_1", "1 Bảo Thạch Ma Lực", "🔹", "R", 8, (s, p) -> p.setMagicCrystals(p.getMagicCrystals() + 1)),
            new Reward("GEMS_20", "20 Kim Cương", "💎", "R", 8, (s, p) -> p.setGems(p.getGems() + 20L)),
            new Reward("GOLD_POUCH", "Túi Vàng", "💰", "R", 6, (s, p) -> s.inventoryService.addItem(p.getId(), InventoryItemCode.GOLD_POUCH, 1)),
            new Reward("TRANSMUTE_1", "1 Lệnh Xuyên Không", "🌀", "E", 3, (s, p) -> p.setTransmuteOrders(p.getTransmuteOrders() + 1)),
            new Reward("SHARD_BOX", "Rương Chọn 25 Mảnh", "📦", "E", 2, (s, p) -> s.inventoryService.addItem(p.getId(), InventoryItemCode.SHARD_SELECTOR_25, 1))
    );

    private static final List<Reward> PREMIUM_POOL = List.of(
            new Reward("GEMS_100", "100 Kim Cương", "💎", "R", 22, (s, p) -> p.setGems(p.getGems() + 100L)),
            new Reward("GOLD_100K", "100K Vàng", "🪙", "C", 22, (s, p) -> p.setGold(p.getGold() + 100_000L)),
            new Reward("STONES_200", "200 Đá Tiến Bậc", "🔮", "C", 20, (s, p) -> p.setBreakthroughStones(p.getBreakthroughStones() + 200L)),
            new Reward("CRYSTAL_3", "3 Bảo Thạch Ma Lực", "🔹", "R", 16, (s, p) -> p.setMagicCrystals(p.getMagicCrystals() + 3)),
            new Reward("SUMMON_TICKET", "1 Vé Chiêu Mộ", "🎫", "R", 14, (s, p) -> p.setSummonTickets(p.getSummonTickets() + 1)),
            new Reward("HERO_CARDS_30", "30 Thẻ Anh Hùng", "🃏", "R", 12, (s, p) -> p.setHeroCards(p.getHeroCards() + 30)),
            new Reward("TRANSMUTE_2", "2 Lệnh Xuyên Không", "🌀", "E", 8, (s, p) -> p.setTransmuteOrders(p.getTransmuteOrders() + 2)),
            new Reward("GEAR_CHEST", "Rương Trang Bị Lam/Tím", "🎁", "E", 8, (s, p) -> s.inventoryService.addItem(p.getId(), InventoryItemCode.GEAR_CHEST_BLUE, 1)),
            new Reward("SHARD_BOX", "Rương Chọn 25 Mảnh", "📦", "E", 6, (s, p) -> s.inventoryService.addItem(p.getId(), InventoryItemCode.SHARD_SELECTOR_25, 1)),
            new Reward("RED_SIGIL_BOX", "Túi Ấn Ký Đỏ Tự Chọn", "🔴", "L", 2, (s, p) -> s.inventoryService.addItem(p.getId(), InventoryItemCode.RED_SIGIL_BOX, 1))
    );

    private record Milestone(int luck, String label, BiConsumer<TreasureHuntService, PlayerProfile> apply) {
    }

    private static final List<Milestone> MILESTONES = List.of(
            new Milestone(100, "2 Bảo Thạch Ma Lực", (s, p) -> p.setMagicCrystals(p.getMagicCrystals() + 2)),
            new Milestone(300, "2 Vé Chiêu Mộ", (s, p) -> p.setSummonTickets(p.getSummonTickets() + 2)),
            new Milestone(500, "2 Lệnh Xuyên Không", (s, p) -> p.setTransmuteOrders(p.getTransmuteOrders() + 2)),
            new Milestone(700, "300 Kim Cương", (s, p) -> p.setGems(p.getGems() + 300L)),
            new Milestone(1000, "Rương Chọn 25 Mảnh ×2 + 100 Thẻ Anh Hùng", (s, p) -> {
                s.inventoryService.addItem(p.getId(), InventoryItemCode.SHARD_SELECTOR_25, 2);
                p.setHeroCards(p.getHeroCards() + 100);
            })
    );

    private static final Map<String, Reward> NORMAL_BY_CODE = index(NORMAL_POOL);
    private static final Map<String, Reward> PREMIUM_BY_CODE = index(PREMIUM_POOL);

    private static Map<String, Reward> index(List<Reward> pool) {
        Map<String, Reward> m = new LinkedHashMap<>();
        pool.forEach(r -> m.put(r.code(), r));
        return m;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    final InventoryService inventoryService;

    public TreasureHuntService(PlayerBootstrapService bootstrapService,
                               PlayerProfileRepository playerRepo,
                               InventoryService inventoryService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.inventoryService = inventoryService;
    }

    @Transactional
    public TreasureStateDto getState() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        if (ensureWheels(p)) {
            p = playerRepo.save(p);
        }
        return toDto(p);
    }

    @Transactional
    public TreasureSpinResultDto spin(boolean premium, int count) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ Tầm Bảo x1 hoặc x10.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p = playerRepo.findByIdForUpdate(p.getId()).orElseThrow();
        ensureWheels(p);
        if (premium) {
            int fromTickets = Math.min(count, p.getTreasurePremiumTickets());
            long gems = (count - fromTickets) * PREMIUM_GEM_COST;
            if (p.getGems() < gems) {
                throw new IllegalStateException("Không đủ Vé Tầm Bảo Cao Cấp hoặc Kim Cương (cần " + gems + "💎).");
            }
            p.setTreasurePremiumTickets(p.getTreasurePremiumTickets() - fromTickets);
            p.setGems(p.getGems() - gems);
        } else {
            int fromTickets = Math.min(count, p.getTreasureNormalTickets());
            long gold = (count - fromTickets) * NORMAL_GOLD_COST;
            if (p.getGold() < gold) {
                throw new IllegalStateException("Không đủ Vé Tầm Bảo hoặc Vàng (cần " + gold + "🪙).");
            }
            p.setTreasureNormalTickets(p.getTreasureNormalTickets() - fromTickets);
            p.setGold(p.getGold() - gold);
        }

        List<String> wheel = wheelCodes(p, premium);
        Map<String, Reward> byCode = premium ? PREMIUM_BY_CODE : NORMAL_BY_CODE;
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        List<Integer> hits = new ArrayList<>();
        List<String> labels = new ArrayList<>();
        int totalWeight = wheel.stream().mapToInt(c -> byCode.get(c).weight()).sum();
        for (int i = 0; i < count; i++) {
            int roll = rng.nextInt(totalWeight);
            int idx = 0;
            for (; idx < wheel.size(); idx++) {
                roll -= byCode.get(wheel.get(idx)).weight();
                if (roll < 0) {
                    break;
                }
            }
            idx = Math.min(idx, wheel.size() - 1);
            Reward r = byCode.get(wheel.get(idx));
            r.apply().accept(this, p);
            hits.add(idx);
            labels.add(r.icon() + " " + r.label());
            pushHistory(p, (premium ? "Cao cấp" : "Thường") + ": " + r.label());
        }
        p.setTreasureLuck(Math.min(LUCK_MAX, p.getTreasureLuck() + count * (premium ? LUCK_PREMIUM : LUCK_NORMAL)));
        p = playerRepo.save(p);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TREASURE_SPIN, count);
        }
        return new TreasureSpinResultDto(hits, labels, toDto(p));
    }

    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Transactional
    public TreasureStateDto refreshWheels() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p = playerRepo.findByIdForUpdate(p.getId()).orElseThrow();
        ensureWheels(p);
        Instant now = Instant.now();
        boolean free = p.getTreasureFreeRefreshAt() == null || !now.isBefore(p.getTreasureFreeRefreshAt());
        if (free) {
            p.setTreasureFreeRefreshAt(now.plusSeconds(FREE_REFRESH_SECONDS));
        } else {
            if (p.getGems() < PAID_REFRESH_GEMS) {
                throw new IllegalStateException("Cần " + PAID_REFRESH_GEMS + " Kim Cương để làm mới vòng quay.");
            }
            p.setGems(p.getGems() - PAID_REFRESH_GEMS);
        }
        p.setTreasureWheel(serializeWheels(roll(NORMAL_POOL), roll(PREMIUM_POOL)));
        return toDto(playerRepo.save(p));
    }

    @Transactional
    public TreasureStateDto claimMilestone(int index) {
        if (index < 0 || index >= MILESTONES.size()) {
            throw new IllegalArgumentException("Mốc May mắn không hợp lệ.");
        }
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        p = playerRepo.findByIdForUpdate(p.getId()).orElseThrow();
        Set<String> claimed = claimed(p);
        Milestone m = MILESTONES.get(index);
        if (claimed.contains(String.valueOf(index))) {
            throw new IllegalStateException("Bạn đã nhận rương mốc này.");
        }
        if (p.getTreasureLuck() < m.luck()) {
            throw new IllegalStateException("Cần " + m.luck() + " điểm May mắn (hiện có " + p.getTreasureLuck() + ").");
        }
        m.apply().accept(this, p);
        claimed.add(String.valueOf(index));
        if (index == MILESTONES.size() - 1) {
            // Đủ 1000 May mắn: bắt đầu vòng mới
            p.setTreasureLuck(0);
            claimed.clear();
        }
        p.setTreasureMilestones(String.join(",", claimed));
        return toDto(playerRepo.save(p));
    }

    // ---------- helpers ----------

    private static List<String> roll(List<Reward> pool) {
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        List<Reward> remaining = new ArrayList<>(pool);
        List<String> out = new ArrayList<>();
        while (out.size() < WHEEL_SIZE && !remaining.isEmpty()) {
            int total = remaining.stream().mapToInt(Reward::weight).sum();
            int r = rng.nextInt(total);
            for (int i = 0; i < remaining.size(); i++) {
                r -= remaining.get(i).weight();
                if (r < 0) {
                    out.add(remaining.remove(i).code());
                    break;
                }
            }
        }
        return out;
    }

    private static String serializeWheels(List<String> normal, List<String> premium) {
        return "N:" + String.join(",", normal) + ";P:" + String.join(",", premium);
    }

    /** Tạo vòng quay lần đầu; trả về true nếu có thay đổi cần lưu. */
    private static boolean ensureWheels(PlayerProfile p) {
        String raw = p.getTreasureWheel();
        if (raw != null && raw.startsWith("N:") && raw.contains(";P:")) {
            return false;
        }
        p.setTreasureWheel(serializeWheels(roll(NORMAL_POOL), roll(PREMIUM_POOL)));
        return true;
    }

    private static List<String> wheelCodes(PlayerProfile p, boolean premium) {
        String raw = p.getTreasureWheel();
        String part = raw.split(";")[premium ? 1 : 0].substring(2);
        Map<String, Reward> byCode = premium ? PREMIUM_BY_CODE : NORMAL_BY_CODE;
        return Arrays.stream(part.split(",")).filter(byCode::containsKey).toList();
    }

    private static Set<String> claimed(PlayerProfile p) {
        String raw = p.getTreasureMilestones();
        return raw == null || raw.isBlank() ? new HashSet<>() : new HashSet<>(Arrays.asList(raw.split(",")));
    }

    private static void pushHistory(PlayerProfile p, String line) {
        List<String> h = new ArrayList<>();
        h.add(line.replace("¦", " "));
        String raw = p.getTreasureHistory();
        if (raw != null && !raw.isBlank()) {
            h.addAll(Arrays.asList(raw.split("¦")));
        }
        p.setTreasureHistory(String.join("¦", h.subList(0, Math.min(HISTORY_SIZE, h.size()))));
    }

    private static List<WheelSlotDto> slots(List<String> codes, Map<String, Reward> byCode) {
        List<WheelSlotDto> out = new ArrayList<>();
        for (int i = 0; i < codes.size(); i++) {
            Reward r = byCode.get(codes.get(i));
            out.add(new WheelSlotDto(i, r.code(), r.label(), r.icon(), r.rarity()));
        }
        return out;
    }

    private TreasureStateDto toDto(PlayerProfile p) {
        Set<String> claimed = claimed(p);
        List<MilestoneDto> ms = new ArrayList<>();
        for (int i = 0; i < MILESTONES.size(); i++) {
            Milestone m = MILESTONES.get(i);
            boolean c = claimed.contains(String.valueOf(i));
            ms.add(new MilestoneDto(i, m.luck(), m.label(), c, !c && p.getTreasureLuck() >= m.luck()));
        }
        Instant now = Instant.now();
        boolean free = p.getTreasureFreeRefreshAt() == null || !now.isBefore(p.getTreasureFreeRefreshAt());
        long secs = free ? 0L : Duration.between(now, p.getTreasureFreeRefreshAt()).getSeconds();
        String rawHistory = p.getTreasureHistory();
        List<String> history = rawHistory == null || rawHistory.isBlank() ? List.of() : Arrays.asList(rawHistory.split("¦"));
        return new TreasureStateDto(
                slots(wheelCodes(p, false), NORMAL_BY_CODE),
                slots(wheelCodes(p, true), PREMIUM_BY_CODE),
                p.getTreasureNormalTickets(),
                p.getTreasurePremiumTickets(),
                NORMAL_GOLD_COST,
                PREMIUM_GEM_COST,
                p.getTreasureLuck(),
                LUCK_MAX,
                ms,
                free,
                secs,
                PAID_REFRESH_GEMS,
                history,
                p.getGold(),
                p.getGems()
        );
    }
}
