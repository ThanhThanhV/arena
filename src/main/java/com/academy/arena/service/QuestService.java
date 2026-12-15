package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.domain.entity.QuestProgress;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.QuestClaimResultDto;
import com.academy.arena.dto.QuestOverviewDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.repository.QuestProgressRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class QuestService {

    private record QuestSpec(
            String code,
            String category, // DAILY, WEEKLY, ACHIEVEMENT
            String title,
            String description,
            int target,
            long gold,
            long heroExp,
            long stones,
            long gems,
            int tickets,
            long vipExp,
            InventoryItemCode item,
            String rewardSummary
    ) {
    }

    private static final List<QuestSpec> ALL_QUESTS = List.of(
            // === DAILY QUESTS (6) ===
            new QuestSpec("D_AFK", "DAILY", "Thu Hoạch AFK", "Nhận rương AFK hoặc Tác chiến nhanh 1 lần", 1,
                    1500L, 1000L, 20L, 40L, 0, 15L, null, "🪙 1.500 • 💎 40 • +15 VIP"),
            new QuestSpec("D_UPGRADE", "DAILY", "Rèn Luyện Anh Hùng", "Nâng cấp hoặc Đột phá/Tăng sao tướng 2 lần", 2,
                    2000L, 1200L, 30L, 40L, 0, 15L, null, "🪙 2.000 • 🔮 30 • 💎 40 • +15 VIP"),
            new QuestSpec("D_SUMMON", "DAILY", "Triệu Hồi Hàng Ngày", "Quay Chiêu Mộ ít nhất 1 lần", 1,
                    2000L, 0L, 0L, 60L, 1, 20L, null, "💎 60 • 🎫 1 • +20 VIP"),
            new QuestSpec("D_BATTLE", "DAILY", "Chiến Binh Chăm Chỉ", "Hoàn thành 3 trận chiến đấu bất kỳ", 3,
                    3000L, 1800L, 40L, 80L, 0, 25L, null, "🪙 3.000 • 💎 80 • +25 VIP"),
            new QuestSpec("D_ARENA", "DAILY", "Khẳng Định Bản Lĩnh", "Khiêu chiến Đấu Trường PvP 1 lần", 1,
                    2500L, 0L, 30L, 60L, 0, 20L, null, "🪙 2.500 • 💎 60 • +20 VIP"),
            new QuestSpec("D_GUILD", "DAILY", "Đoàn Kết Bang Hội", "Điểm danh, Cống hiến hoặc đánh Boss Bang 1 lần", 1,
                    2500L, 1000L, 0L, 70L, 0, 25L, null, "🪙 2.500 • 💎 70 • +25 VIP"),

            // === WEEKLY QUESTS (5) ===
            new QuestSpec("W_BATTLES", "WEEKLY", "Chinh Chiến Không Ngừng", "Tham gia 15 trận chiến đấu trong tuần", 15,
                    10_000L, 6_000L, 120L, 250L, 2, 60L, null, "💎 250 • 🎫 2 • 🔮 120 • +60 VIP"),
            new QuestSpec("W_SUMMON", "WEEKLY", "Nghi Thức Triệu Hồi", "Quay Chiêu Mộ 10 lần trong tuần", 10,
                    8_000L, 0L, 0L, 300L, 3, 80L, null, "💎 300 • 🎫 3 • +80 VIP"),
            new QuestSpec("W_ARENA_WIN", "WEEKLY", "Cao Thủ Đấu Trường", "Thắng 5 trận Đấu Trường trong tuần", 5,
                    9_000L, 4_000L, 100L, 220L, 2, 70L, null, "💎 220 • 🎫 2 • +70 VIP"),
            new QuestSpec("W_BOSS", "WEEKLY", "Thợ Săn Quái Thú", "Đánh Boss Thế Giới hoặc Boss Bang 3 lần", 3,
                    10_000L, 5_000L, 150L, 250L, 0, 75L, InventoryItemCode.GEAR_CHEST_BLUE, "💎 250 • 🧰 Rương TB • +75 VIP"),
            new QuestSpec("W_SHOP", "WEEKLY", "Thương Nhân Học Viện", "Mua 3 món đồ tại các Cửa Hàng trong tuần", 3,
                    12_000L, 0L, 120L, 200L, 2, 65L, null, "🪙 12.000 • 💎 200 • 🎫 2 • +65 VIP"),

            // === ACHIEVEMENTS (6) ===
            new QuestSpec("A_STAGE_5", "ACHIEVEMENT", "Vượt Ải Chương I", "Vượt qua Chiến dịch ải 5 (1-5)", 5,
                    5_000L, 3_000L, 80L, 250L, 2, 80L, null, "💎 250 • 🎫 2 • +80 VIP"),
            new QuestSpec("A_STAGE_15", "ACHIEVEMENT", "Chinh Phục Học Viện", "Hoàn thành toàn bộ 15 ải Chiến dịch", 15,
                    20_000L, 10_000L, 250L, 600L, 5, 200L, InventoryItemCode.SHARD_SELECTOR_25, "💎 600 • 🎫 5 • 📦 25 Mảnh • +200 VIP"),
            new QuestSpec("A_TOWER_10", "ACHIEVEMENT", "Thợ Leo Tháp", "Đạt Tầng 10 Tháp Thử Thách Vô Cực", 10,
                    8_000L, 4_000L, 120L, 300L, 2, 100L, InventoryItemCode.GEAR_CHEST_BLUE, "💎 300 • 🎫 2 • 🧰 Rương TB • +100 VIP"),
            new QuestSpec("A_HEROES_8", "ACHIEVEMENT", "Sưu Tập Anh Hùng", "Sở hữu từ 8 anh hùng khác nhau trở lên", 8,
                    8_000L, 5_000L, 100L, 300L, 3, 100L, null, "💎 300 • 🎫 3 • +100 VIP"),
            new QuestSpec("A_SUMMON_30", "ACHIEVEMENT", "Triệu Hồi Sư Đại Tài", "Thực hiện tổng cộng 30 lượt Chiêu Mộ", 30,
                    10_000L, 0L, 150L, 400L, 5, 140L, InventoryItemCode.SHARD_SELECTOR_25, "💎 400 • 🎫 5 • 📦 25 Mảnh • +140 VIP"),
            new QuestSpec("A_ARENA_1150", "ACHIEVEMENT", "Danh Tướng Đấu Trường", "Đạt 1.150 Điểm Rank Đấu Trường trở lên", 1150,
                    12_000L, 6_000L, 180L, 450L, 3, 150L, null, "💎 450 • 🎫 3 • +150 VIP")
    );

    private static final Map<String, QuestSpec> QUEST_MAP = ALL_QUESTS.stream()
            .collect(Collectors.toMap(QuestSpec::code, Function.identity()));

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final QuestProgressRepository questRepo;
    private final HeroInstanceRepository heroRepo;
    private final PveProgressRepository pveRepo;
    private final ArenaProfileRepository arenaRepo;
    private final InventoryService inventoryService;
    private final WelfareService welfareService;
    private final BattlePassService battlePassService;

    public QuestService(PlayerBootstrapService bootstrapService,
                        PlayerProfileRepository playerRepo,
                        QuestProgressRepository questRepo,
                        HeroInstanceRepository heroRepo,
                        PveProgressRepository pveRepo,
                        ArenaProfileRepository arenaRepo,
                        InventoryService inventoryService,
                        WelfareService welfareService,
                        BattlePassService battlePassService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.questRepo = questRepo;
        this.heroRepo = heroRepo;
        this.pveRepo = pveRepo;
        this.arenaRepo = arenaRepo;
        this.inventoryService = inventoryService;
        this.welfareService = welfareService;
        this.battlePassService = battlePassService;
    }

    @Transactional
    public void recordAfkClaim(Long playerId) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setDailyAfkClaims(qp.getDailyAfkClaims() + 1);
        questRepo.save(qp);
    }

    @Transactional
    public void recordHeroUpgrade(Long playerId) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setDailyHeroUpgrades(qp.getDailyHeroUpgrades() + 1);
        questRepo.save(qp);
    }

    @Transactional
    public void recordSummon(Long playerId, int count) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setDailySummons(qp.getDailySummons() + count);
        qp.setWeeklySummons(qp.getWeeklySummons() + count);
        qp.setTotalSummons(qp.getTotalSummons() + count);
        questRepo.save(qp);
    }

    @Transactional
    public void recordBattle(Long playerId, boolean victory, boolean isArena, boolean isBoss) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setDailyBattles(qp.getDailyBattles() + 1);
        qp.setWeeklyBattles(qp.getWeeklyBattles() + 1);
        if (victory) {
            qp.setTotalBattlesWon(qp.getTotalBattlesWon() + 1);
        }
        if (isArena) {
            qp.setDailyArenaBattles(qp.getDailyArenaBattles() + 1);
            if (victory) {
                qp.setWeeklyArenaWins(qp.getWeeklyArenaWins() + 1);
            }
        }
        if (isBoss) {
            qp.setWeeklyBossBattles(qp.getWeeklyBossBattles() + 1);
        }
        questRepo.save(qp);
        battlePassService.addBattleXp(playerId); // BL-64 Chiến Lệnh
    }

    @Transactional
    public void recordGuildAction(Long playerId, boolean isBossBattle) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setDailyGuildActions(qp.getDailyGuildActions() + 1);
        if (isBossBattle) {
            qp.setDailyBattles(qp.getDailyBattles() + 1);
            qp.setWeeklyBattles(qp.getWeeklyBattles() + 1);
            qp.setWeeklyBossBattles(qp.getWeeklyBossBattles() + 1);
        }
        questRepo.save(qp);
        if (isBossBattle) {
            battlePassService.addBattleXp(playerId); // Guild Boss is a battle for BL-64 too.
        }
    }

    @Transactional
    public void recordShopBuy(Long playerId) {
        QuestProgress qp = getOrResetProgress(playerId);
        qp.setWeeklyShopBuys(qp.getWeeklyShopBuys() + 1);
        questRepo.save(qp);
    }

    @Transactional
    public QuestOverviewDto getOverview() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        QuestProgress qp = getOrResetProgress(profile.getId());

        int highestTower = pveRepo.findByPlayerId(profile.getId()).map(PveProgress::getHighestTowerFloor).orElse(0);
        int heroCount = (int) heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .map(HeroInstance::getTemplateCode).distinct().count();
        int peakRating = arenaRepo.findByPlayerId(profile.getId()).map(ArenaProfile::getPeakRating).orElse(1000);

        Set<String> dailyClaimed = parseCodes(qp.getDailyClaimedCodes());
        Set<String> weeklyClaimed = parseCodes(qp.getWeeklyClaimedCodes());
        Set<String> achClaimed = parseCodes(qp.getAchievementClaimedCodes());

        List<QuestOverviewDto.QuestEntryDto> daily = new ArrayList<>();
        List<QuestOverviewDto.QuestEntryDto> weekly = new ArrayList<>();
        List<QuestOverviewDto.QuestEntryDto> achievements = new ArrayList<>();
        int claimableCount = 0;

        for (QuestSpec spec : ALL_QUESTS) {
            int progress = resolveProgress(spec.code(), qp, profile, highestTower, heroCount, peakRating);
            Set<String> claimedSet = switch (spec.category()) {
                case "DAILY" -> dailyClaimed;
                case "WEEKLY" -> weeklyClaimed;
                default -> achClaimed;
            };
            boolean claimed = claimedSet.contains(spec.code());
            boolean completed = progress >= spec.target();
            if (completed && !claimed) {
                claimableCount++;
            }
            QuestOverviewDto.QuestEntryDto dto = new QuestOverviewDto.QuestEntryDto(
                    spec.code(), spec.category(), spec.title(), spec.description(),
                    Math.min(progress, spec.target()), spec.target(), completed, claimed,
                    spec.rewardSummary(), spec.vipExp()
            );
            switch (spec.category()) {
                case "DAILY" -> daily.add(dto);
                case "WEEKLY" -> weekly.add(dto);
                default -> achievements.add(dto);
            }
        }

        return new QuestOverviewDto(daily, weekly, achievements, claimableCount);
    }

    @Transactional
    public QuestClaimResultDto claimQuest(String code) {
        QuestSpec spec = QUEST_MAP.get(code);
        if (spec == null) {
            throw new IllegalArgumentException("Nhiệm vụ không tồn tại: " + code);
        }

        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        QuestProgress qp = getOrResetProgress(profile.getId());

        int highestTower = pveRepo.findByPlayerId(profile.getId()).map(PveProgress::getHighestTowerFloor).orElse(0);
        int heroCount = (int) heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .map(HeroInstance::getTemplateCode).distinct().count();
        int peakRating = arenaRepo.findByPlayerId(profile.getId()).map(ArenaProfile::getPeakRating).orElse(1000);

        int progress = resolveProgress(spec.code(), qp, profile, highestTower, heroCount, peakRating);
        if (progress < spec.target()) {
            throw new IllegalStateException("Nhiệm vụ \"" + spec.title() + "\" chưa hoàn thành (" + progress + "/" + spec.target() + ").");
        }

        switch (spec.category()) {
            case "DAILY" -> {
                Set<String> set = parseCodes(qp.getDailyClaimedCodes());
                if (!set.add(spec.code())) {
                    throw new IllegalStateException("Bạn đã nhận thưởng nhiệm vụ này hôm nay rồi.");
                }
                qp.setDailyClaimedCodes(String.join(",", set));
            }
            case "WEEKLY" -> {
                Set<String> set = parseCodes(qp.getWeeklyClaimedCodes());
                if (!set.add(spec.code())) {
                    throw new IllegalStateException("Bạn đã nhận thưởng nhiệm vụ tuần này rồi.");
                }
                qp.setWeeklyClaimedCodes(String.join(",", set));
            }
            default -> {
                Set<String> set = parseCodes(qp.getAchievementClaimedCodes());
                if (!set.add(spec.code())) {
                    throw new IllegalStateException("Bạn đã nhận thưởng thành tựu này rồi.");
                }
                qp.setAchievementClaimedCodes(String.join(",", set));
            }
        }
        questRepo.save(qp);

        profile.setGold(profile.getGold() + spec.gold());
        profile.setHeroExp(profile.getHeroExp() + spec.heroExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + spec.stones());
        profile.setGems(profile.getGems() + spec.gems());
        profile.setSummonTickets(profile.getSummonTickets() + spec.tickets());
        playerRepo.save(profile);

        if (spec.item() != null) {
            inventoryService.addItem(profile.getId(), spec.item(), 1);
        }
        battlePassService.addQuestXp(profile.getId(), spec.category()); // BL-64 Chiến Lệnh

        int newVip = welfareService.addVipExp(profile.getId(), spec.vipExp());
        return new QuestClaimResultDto(
                spec.code(),
                "Đã nhận thưởng [" + spec.title() + "]: " + spec.rewardSummary(),
                spec.vipExp(),
                newVip
        );
    }

    private QuestProgress getOrResetProgress(Long playerId) {
        // All quest progress writers (including event callbacks from other services) must
        // serialize on the owning player before reading, creating or resetting this row.
        playerRepo.findByIdForUpdate(playerId)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));

        LocalDate today = GameTime.today();
        LocalDate monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        QuestProgress qp = questRepo.findByPlayerId(playerId).orElseGet(() -> {
            QuestProgress created = new QuestProgress();
            created.setPlayerId(playerId);
            created.setDailyResetDate(today);
            created.setWeekStartDate(monday);
            return questRepo.save(created);
        });

        boolean dirty = false;
        if (!today.equals(qp.getDailyResetDate())) {
            qp.setDailyResetDate(today);
            qp.setDailyBattles(0);
            qp.setDailySummons(0);
            qp.setDailyHeroUpgrades(0);
            qp.setDailyAfkClaims(0);
            qp.setDailyArenaBattles(0);
            qp.setDailyGuildActions(0);
            qp.setDailyClaimedCodes("");
            dirty = true;
        }
        if (!monday.equals(qp.getWeekStartDate())) {
            qp.setWeekStartDate(monday);
            qp.setWeeklyBattles(0);
            qp.setWeeklySummons(0);
            qp.setWeeklyArenaWins(0);
            qp.setWeeklyBossBattles(0);
            qp.setWeeklyShopBuys(0);
            qp.setWeeklyClaimedCodes("");
            dirty = true;
        }
        return dirty ? questRepo.save(qp) : qp;
    }

    private int resolveProgress(String code, QuestProgress qp, PlayerProfile profile,
                                int highestTower, int heroCount, int peakRating) {
        return switch (code) {
            case "D_AFK" -> qp.getDailyAfkClaims();
            case "D_UPGRADE" -> qp.getDailyHeroUpgrades();
            case "D_SUMMON" -> qp.getDailySummons();
            case "D_BATTLE" -> qp.getDailyBattles();
            case "D_ARENA" -> qp.getDailyArenaBattles();
            case "D_GUILD" -> qp.getDailyGuildActions();
            case "W_BATTLES" -> qp.getWeeklyBattles();
            case "W_SUMMON" -> qp.getWeeklySummons();
            case "W_ARENA_WIN" -> qp.getWeeklyArenaWins();
            case "W_BOSS" -> qp.getWeeklyBossBattles();
            case "W_SHOP" -> qp.getWeeklyShopBuys();
            case "A_STAGE_5", "A_STAGE_15" -> profile.getHighestClearedStage();
            case "A_TOWER_10" -> highestTower;
            case "A_HEROES_8" -> heroCount;
            case "A_SUMMON_30" -> qp.getTotalSummons();
            case "A_ARENA_1150" -> peakRating;
            default -> 0;
        };
    }

    private Set<String> parseCodes(String raw) {
        if (raw == null || raw.isBlank()) {
            return new HashSet<>();
        }
        return Arrays.stream(raw.split(","))
                .filter(s -> !s.isBlank())
                .collect(Collectors.toCollection(HashSet::new));
    }
}
