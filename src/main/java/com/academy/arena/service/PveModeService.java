package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.DungeonType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.BossBattleReportDto;
import com.academy.arena.dto.BossMilestoneClaimDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.PveOverviewDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;
import java.util.stream.Collectors;

@Service
public class PveModeService {

    public static final int MAX_TOWER_FLOOR = 0; // 0 = Vô cực (không giới hạn tầng)
    public static final int MAX_FACTION_FLOOR = 30;
    public static final int MAX_DUNGEON_DAILY = 2;
    public static final int MAX_BOSS_DAILY = 3;
    public static final int WORLD_BOSS_HP = 350_000;

    private record BossMilestoneSpec(long threshold, long gold, long gems, int tickets, InventoryItemCode bonusItem) {
    }

    private static final List<BossMilestoneSpec> BOSS_MILESTONES = List.of(
            new BossMilestoneSpec(10_000L, 2_000L, 80L, 0, null),
            new BossMilestoneSpec(25_000L, 4_000L, 120L, 1, null),
            new BossMilestoneSpec(60_000L, 7_000L, 180L, 1, InventoryItemCode.GEAR_CHEST_BLUE),
            new BossMilestoneSpec(120_000L, 12_000L, 260L, 2, InventoryItemCode.GEAR_CHEST_BLUE),
            new BossMilestoneSpec(250_000L, 20_000L, 400L, 3, InventoryItemCode.SHARD_SELECTOR_25)
    );

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final PveProgressRepository pveRepo;
    private final EquipmentService equipmentService;
    private final InventoryService inventoryService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combatEngine;
    private final CombatTeamBuilderService teamBuilder;
    private final QuestService questService;
    private DuelDiskService legacyDuelDiskService;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setLegacyDuelDiskService(DuelDiskService legacyDuelDiskService) {
        this.legacyDuelDiskService = legacyDuelDiskService;
    }

    public PveModeService(PlayerBootstrapService bootstrapService,
                          PlayerProfileRepository playerRepo,
                          HeroInstanceRepository heroRepo,
                          PveProgressRepository pveRepo,
                          EquipmentService equipmentService,
                          InventoryService inventoryService,
                          GameCatalog catalog,
                          StatCalculatorService statCalc,
                          CombatEngineService combatEngine,
                          CombatTeamBuilderService teamBuilder,
                          QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.pveRepo = pveRepo;
        this.equipmentService = equipmentService;
        this.inventoryService = inventoryService;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.combatEngine = combatEngine;
        this.teamBuilder = teamBuilder;
        this.questService = questService;
    }

    @Transactional
    public PveOverviewDto getOverview() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());
        List<HeroInstance> allHeroes = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());

        int nextTower = prog.getHighestTowerFloor() + 1;
        long nextTowerPower = estimateEnemyGroupPower(buildTowerEnemies(nextTower, null));

        List<PveOverviewDto.FactionTowerStatusDto> factionTowers = new ArrayList<>();
        for (Faction f : Faction.values()) {
            if (!f.isCore()) {
                continue;
            }
            int count = (int) allHeroes.stream()
                    .filter(h -> catalog.getHero(h.getTemplateCode()).faction() == f)
                    .count();
            int fFloor = Math.min(MAX_FACTION_FLOOR, prog.getFactionFloor(f) + 1);
            long recPower = estimateEnemyGroupPower(buildTowerEnemies(fFloor, f));
            factionTowers.add(new PveOverviewDto.FactionTowerStatusDto(
                    f, f.getDisplayName(), f.getColorHex(),
                    prog.getFactionFloor(f), MAX_FACTION_FLOOR, count, recPower
            ));
        }

        List<PveOverviewDto.DungeonStatusDto> dungeons = List.of(
                buildDungeonStatus(DungeonType.GOLD, prog.getGoldDungeonUsed()),
                buildDungeonStatus(DungeonType.EXP, prog.getExpDungeonUsed()),
                buildDungeonStatus(DungeonType.STONES, prog.getStoneDungeonUsed()),
                buildDungeonStatus(DungeonType.SHARDS, prog.getShardDungeonUsed())
        );

        Set<Integer> claimedSet = parseClaimedSet(prog.getClaimedBossMilestones());
        List<PveOverviewDto.BossMilestoneDto> milestones = new ArrayList<>();
        for (int i = 0; i < BOSS_MILESTONES.size(); i++) {
            BossMilestoneSpec spec = BOSS_MILESTONES.get(i);
            milestones.add(new PveOverviewDto.BossMilestoneDto(
                    i,
                    spec.threshold(),
                    spec.gold(),
                    spec.gems(),
                    spec.tickets(),
                    spec.bonusItem() != null ? spec.bonusItem().getDisplayName() : null,
                    prog.getDailyBossDamage() >= spec.threshold(),
                    claimedSet.contains(i)
            ));
        }

        PveOverviewDto.BossStatusDto bossDto = new PveOverviewDto.BossStatusDto(
                "Huyết Kiếm Ma Đế Vex",
                "Thử Thách Boss Học Viện (Hàng Ngày)",
                WORLD_BOSS_HP,
                prog.getBossAttemptsUsed(),
                MAX_BOSS_DAILY,
                prog.getDailyBossDamage(),
                prog.getBestBossDamage(),
                milestones
        );

        return new PveOverviewDto(
                prog.getHighestTowerFloor(),
                MAX_TOWER_FLOOR,
                nextTowerPower,
                factionTowers,
                dungeons,
                bossDto
        );
    }

    @Transactional
    public BattleReportDto battleEndlessTower() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());
        int floor = prog.getHighestTowerFloor() + 1;

        CombatTeamBuilderService.TeamBuild playerTeam = teamBuilder.buildActiveFormationTeam(profile);
        List<CombatUnit> enemyUnits = buildTowerEnemies(floor, null);
        FactionAuraDto enemyAura = statCalc.computeFactionAura(
                enemyUnits.stream().map(u -> u.getTemplate().faction()).toList()
        );

        String bg = floor % 10 == 0 ? "celestial_ruins" : (floor % 2 == 0 ? "arcane_spire" : "academy_courtyard");
        BattleReportDto sim = combatEngine.simulate(
                floor,
                "T-" + floor,
                "Tháp Thử Thách - Tầng " + floor + (floor % 5 == 0 ? " [BOSS]" : ""),
                bg,
                playerTeam.units(),
                enemyUnits,
                playerTeam.aura(),
                enemyAura,
                System.nanoTime() ^ (floor * 97L),
                playerTeam.artifactSpec(),
                playerTeam.duelDiskSpec()
        );

        RewardBundleDto rewards = new RewardBundleDto(0, 0, 0, 0, 0, false, null);
        if (sim.victory()) {
            prog.setHighestTowerFloor(floor);
            pveRepo.save(prog);

            boolean milestone = (floor % 5 == 0);
            int rewardFloor = Math.min(200, floor);
            long gold = 1800L + rewardFloor * 350L;
            long exp = 1400L + rewardFloor * 260L;
            long stones = 25L + rewardFloor * 8L;
            long gems = milestone ? 220L : 80L + rewardFloor * 5L;
            int tickets = milestone ? 2 : 0;

            EquipmentDto drop = null;
            String bonusNote = null;
            if (milestone) {
                inventoryService.addItem(profile.getId(), InventoryItemCode.GEAR_CHEST_BLUE, 1);
                drop = equipmentService.grantRandomDrop(profile.getId(), Math.min(15, 3 + floor / 3));
                bonusNote = "🧰 +1 Rương Trang Bị Lam/Tím (đã vào Túi Đồ)";
            }

            profile.setGold(profile.getGold() + gold);
            profile.setHeroExp(profile.getHeroExp() + exp);
            profile.setBreakthroughStones(profile.getBreakthroughStones() + stones);
            profile.setGems(profile.getGems() + gems);
            profile.setSummonTickets(profile.getSummonTickets() + tickets);
            playerRepo.save(profile);

            rewards = new RewardBundleDto(gold, exp, stones, gems, tickets, true, drop, bonusNote);
        }
        questService.recordBattle(profile.getId(), sim.victory(), false, false);

        return withRewards(sim, rewards);
    }

    @Transactional
    public BattleReportDto battleFactionTower(Faction faction) {
        if (faction == null || !faction.isCore()) {
            throw new IllegalArgumentException("Hệ không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());
        int current = prog.getFactionFloor(faction);
        if (current >= MAX_FACTION_FLOOR) {
            throw new IllegalStateException("Bạn đã hoàn thành Tháp Hệ " + faction.getDisplayName() + "!");
        }
        int floor = current + 1;

        CombatTeamBuilderService.TeamBuild factionTeam = teamBuilder.buildMonoFactionTeam(profile, faction);
        List<CombatUnit> enemyUnits = buildTowerEnemies(floor, faction);
        FactionAuraDto enemyAura = statCalc.computeFactionAura(
                enemyUnits.stream().map(u -> u.getTemplate().faction()).toList()
        );

        BattleReportDto sim = combatEngine.simulate(
                floor,
                faction.name().substring(0, 3) + "-" + floor,
                "Tháp Hệ " + faction.getDisplayName() + " - Tầng " + floor,
                "arcane_spire",
                factionTeam.units(),
                enemyUnits,
                factionTeam.aura(),
                enemyAura,
                System.nanoTime() ^ (floor * 131L),
                factionTeam.artifactSpec(),
                factionTeam.duelDiskSpec()
        );

        RewardBundleDto rewards = new RewardBundleDto(0, 0, 0, 0, 0, false, null);
        if (sim.victory()) {
            prog.setFactionFloor(faction, floor);
            pveRepo.save(prog);

            boolean milestone = (floor % 5 == 0);
            long gold = 1600L + floor * 320L;
            long exp = 1200L + floor * 220L;
            long stones = 30L + floor * 10L;
            long gems = milestone ? 260L : 100L + floor * 6L;
            int tickets = milestone ? 1 : 0;

            String bonusNote = null;
            if (milestone) {
                inventoryService.addItem(profile.getId(), InventoryItemCode.SHARD_SELECTOR_25, 1);
                bonusNote = "📦 +1 Rương Chọn 25 Mảnh Tướng (đã vào Túi Đồ)";
            }

            profile.setGold(profile.getGold() + gold);
            profile.setHeroExp(profile.getHeroExp() + exp);
            profile.setBreakthroughStones(profile.getBreakthroughStones() + stones);
            profile.setGems(profile.getGems() + gems);
            profile.setSummonTickets(profile.getSummonTickets() + tickets);
            playerRepo.save(profile);

            rewards = new RewardBundleDto(gold, exp, stones, gems, tickets, true, null, bonusNote);
        }
        questService.recordBattle(profile.getId(), sim.victory(), false, false);

        return withRewards(sim, rewards);
    }

    @Transactional
    public BattleReportDto battleDailyDungeon(DungeonType type, int tier) {
        if (type == null || tier < 1 || tier > 3) {
            throw new IllegalArgumentException("Loại phó bản hoặc cấp độ (1–3) không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());

        int used = switch (type) {
            case GOLD -> prog.getGoldDungeonUsed();
            case EXP -> prog.getExpDungeonUsed();
            case STONES -> prog.getStoneDungeonUsed();
            case SHARDS -> prog.getShardDungeonUsed();
        };
        if (used >= MAX_DUNGEON_DAILY) {
            throw new IllegalStateException("Bạn đã hết lượt " + type.getDisplayName() + " hôm nay (" + MAX_DUNGEON_DAILY + "/" + MAX_DUNGEON_DAILY + ").");
        }

        CombatTeamBuilderService.TeamBuild playerTeam = teamBuilder.buildActiveFormationTeam(profile);
        switch (type) {
            case GOLD -> prog.setGoldDungeonUsed(used + 1);
            case EXP -> prog.setExpDungeonUsed(used + 1);
            case STONES -> prog.setStoneDungeonUsed(used + 1);
            case SHARDS -> prog.setShardDungeonUsed(used + 1);
        }
        pveRepo.save(prog);

        List<CombatUnit> enemyUnits = buildDungeonEnemies(tier);
        FactionAuraDto enemyAura = statCalc.computeFactionAura(
                enemyUnits.stream().map(u -> u.getTemplate().faction()).toList()
        );

        BattleReportDto sim = combatEngine.simulate(
                tier,
                "PB-" + tier,
                type.getDisplayName() + " (Độ khó " + tier + ")",
                "academy_courtyard",
                playerTeam.units(),
                enemyUnits,
                playerTeam.aura(),
                enemyAura,
                System.nanoTime() ^ (tier * 53L),
                playerTeam.artifactSpec(),
                playerTeam.duelDiskSpec()
        );

        RewardBundleDto rewards = new RewardBundleDto(0, 0, 0, 0, 0, false, null);
        if (sim.victory()) {

            long gold = 0;
            long exp = 0;
            long stones = 0;
            String bonusNote = null;
            switch (type) {
                case GOLD -> gold = switch (tier) { case 1 -> 8_000L; case 2 -> 16_000L; default -> 28_000L; };
                case EXP -> exp = switch (tier) { case 1 -> 6_500L; case 2 -> 13_000L; default -> 24_000L; };
                case STONES -> {
                    stones = switch (tier) { case 1 -> 120L; case 2 -> 240L; default -> 420L; };
                    gold = 1500L * tier;
                }
                case SHARDS -> {
                    int shardBonus = switch (tier) { case 1 -> 15; case 2 -> 25; default -> 40; };
                    List<HeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
                    if (!owned.isEmpty()) {
                        HeroInstance recipient = owned.get(ThreadLocalRandom.current().nextInt(owned.size()));
                        recipient.setShards(recipient.getShards() + shardBonus);
                        heroRepo.save(recipient);
                        String recipientName = catalog.getHero(recipient.getTemplateCode()).name();
                        bonusNote = "🧩 +" + shardBonus + " Mảnh cho tướng " + recipientName;
                    }
                    gold = 2000L * tier;
                }
            }

            profile.setGold(profile.getGold() + gold);
            profile.setHeroExp(profile.getHeroExp() + exp);
            profile.setBreakthroughStones(profile.getBreakthroughStones() + stones);
            playerRepo.save(profile);

            rewards = new RewardBundleDto(gold, exp, stones, 0L, 0, false, null, bonusNote);
        }
        questService.recordBattle(profile.getId(), sim.victory(), false, false);

        return withRewards(sim, rewards);
    }

    @Transactional
    public BossBattleReportDto battleWorldBoss() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());
        if (prog.getBossAttemptsUsed() >= MAX_BOSS_DAILY) {
            throw new IllegalStateException("Bạn đã hết lượt Săn Boss hôm nay (" + MAX_BOSS_DAILY + "/" + MAX_BOSS_DAILY + ").");
        }

        CombatTeamBuilderService.TeamBuild playerTeam = teamBuilder.buildActiveFormationTeam(profile);
        HeroTemplate bossTpl = catalog.getHero("DEM_VEX");
        HeroStatsDto bossStats = new HeroStatsDto(WORLD_BOSS_HP, 520, 260, 108, 0.12, 35000);
        CombatUnit bossUnit = new CombatUnit("E_1", false, 1, bossTpl, 30, 6, true, bossStats);

        CombatEngineService.DuelDiskCombatSpec diskSpec = playerTeam.duelDiskSpec();
        if (diskSpec == null && legacyDuelDiskService != null) {
            diskSpec = legacyDuelDiskService.buildCombatSpec(profile, playerTeam.units());
        }
        FactionAuraDto noneAura = new FactionAuraDto("Ác Ma Đế Vương", "Boss Học Viện", 0, 0, 0);
        BattleReportDto sim = combatEngine.simulate(
                99,
                "BOSS",
                "Săn Boss: Huyết Kiếm Ma Đế Vex",
                "celestial_ruins",
                playerTeam.units(),
                List.of(bossUnit),
                playerTeam.aura(),
                noneAura,
                System.nanoTime() ^ 777L,
                playerTeam.artifactSpec(),
                diskSpec
        );

        long totalDamage = 0L;
        for (BattleEventDto ev : sim.events()) {
            if (CombatEngineService.isPlayerDamageAgainstEnemy(ev)) {
                totalDamage += ev.amount();
            }
        }
        // Cap recorded damage at Boss max HP for clean accounting
        totalDamage = Math.min(WORLD_BOSS_HP, totalDamage);

        prog.setBossAttemptsUsed(prog.getBossAttemptsUsed() + 1);
        prog.setDailyBossDamage(prog.getDailyBossDamage() + totalDamage);
        prog.setBestBossDamage(Math.max(prog.getBestBossDamage(), totalDamage));
        pveRepo.save(prog);

        long partGold = 2500L;
        long partExp = 1800L;
        long partStones = 30L;
        profile.setGold(profile.getGold() + partGold);
        profile.setHeroExp(profile.getHeroExp() + partExp);
        profile.setBreakthroughStones(profile.getBreakthroughStones() + partStones);
        playerRepo.save(profile);
        questService.recordBattle(profile.getId(), sim.victory(), false, true);

        RewardBundleDto rewards = new RewardBundleDto(partGold, partExp, partStones, 0L, 0, false, null);
        return new BossBattleReportDto(
                withRewards(sim, rewards),
                totalDamage,
                prog.getDailyBossDamage(),
                prog.getBestBossDamage()
        );
    }

    @Transactional
    public BossMilestoneClaimDto claimBossMilestone(int milestoneIndex) {
        if (milestoneIndex < 0 || milestoneIndex >= BOSS_MILESTONES.size()) {
            throw new IllegalArgumentException("Mốc thưởng Boss không hợp lệ.");
        }
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        PveProgress prog = getOrResetProgress(profile.getId());
        BossMilestoneSpec spec = BOSS_MILESTONES.get(milestoneIndex);

        if (prog.getDailyBossDamage() < spec.threshold()) {
            throw new IllegalStateException("Chưa đạt mốc sát thương " + spec.threshold() + ".");
        }
        Set<Integer> claimed = parseClaimedSet(prog.getClaimedBossMilestones());
        if (claimed.contains(milestoneIndex)) {
            throw new IllegalStateException("Bạn đã nhận mốc thưởng này hôm nay rồi.");
        }

        claimed.add(milestoneIndex);
        prog.setClaimedBossMilestones(claimed.stream().sorted().map(String::valueOf).collect(Collectors.joining(",")));
        pveRepo.save(prog);

        profile.setGold(profile.getGold() + spec.gold());
        profile.setGems(profile.getGems() + spec.gems());
        profile.setSummonTickets(profile.getSummonTickets() + spec.tickets());
        playerRepo.save(profile);

        String chestName = null;
        if (spec.bonusItem() != null) {
            inventoryService.addItem(profile.getId(), spec.bonusItem(), 1);
            chestName = spec.bonusItem().getDisplayName();
        }

        return new BossMilestoneClaimDto(milestoneIndex, spec.gold(), spec.gems(), spec.tickets(), chestName);
    }

    private List<CombatUnit> buildTowerEnemies(int floor, Faction onlyFaction) {
        List<HeroTemplate> pool = catalog.getAllHeroes().stream()
                .filter(h -> h.faction().isCore())
                .filter(h -> onlyFaction == null || h.faction() == onlyFaction)
                .toList();
        int count = Math.min(FormationPattern.MAX_TEAM_SIZE, 3 + (floor / 4));
        int lv = 3 + Math.max(0, floor - 1) * 2;
        int tier = 1 + Math.max(0, floor - 1) / 7;
        FormationPattern pat = FormationPattern.values()[Math.max(0, floor - 1) % FormationPattern.values().length];
        double scale = 0.72 + floor * 0.032;

        List<CombatUnit> units = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            int gridCell = pat.getGridCellForSlot(i);
            HeroTemplate t = pool.get((floor * 2 + i) % pool.size());
            boolean boss = (floor % 5 == 0) && i == 0;
            HeroStatsDto base = statCalc.computeHeroStats(t, lv + (boss ? 3 : 0), tier, t.rarity().getBaseStars());
            long tunedHp = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(base.hp() * scale * (boss ? 1.35 : 1.0))));
            long tunedAtk = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(1L, Math.round(base.atk() * scale * 0.85)));
            long tunedDef = Math.min(StatCalculatorService.MAX_SAFE_STAT, Math.max(0L, Math.round(base.def() * scale * 0.85)));
            int tunedSpd = base.spd() + Math.min(200, floor / 5);
            HeroStatsDto tuned = new HeroStatsDto(
                    tunedHp,
                    tunedAtk,
                    tunedDef,
                    tunedSpd,
                    base.critRate(),
                    statCalc.computeCombatPower(tunedHp, tunedAtk, tunedDef, tunedSpd, base.critRate())
            );
            units.add(new CombatUnit("E_" + gridCell, false, gridCell, t, lv, tier, boss, tuned));
        }
        return units;
    }

    private List<CombatUnit> buildDungeonEnemies(int tier) {
        List<HeroTemplate> pool = new ArrayList<>(catalog.getAllHeroes().stream().filter(h -> h.faction().isCore()).toList());
        int count = switch (tier) { case 1 -> 3; case 2 -> 4; default -> 5; };
        int lv = switch (tier) { case 1 -> 4; case 2 -> 12; default -> 22; };
        int eqTier = Math.min(4, tier);
        double scale = switch (tier) { case 1 -> 0.74; case 2 -> 0.90; default -> 1.15; };
        FormationPattern pat = switch (tier) {
            case 1 -> FormationPattern.ARROW;
            case 2 -> FormationPattern.BALANCED;
            default -> FormationPattern.VANGUARD;
        };

        List<CombatUnit> units = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            int gridCell = pat.getGridCellForSlot(i);
            HeroTemplate t = pool.get((tier * 5 + i * 2) % pool.size());
            boolean boss = (tier == 3 && i == 0);
            HeroStatsDto base = statCalc.computeHeroStats(t, lv, eqTier, t.rarity().getBaseStars());
            HeroStatsDto tuned = new HeroStatsDto(
                    Math.round(base.hp() * scale * (boss ? 1.25 : 1.0)),
                    Math.round(base.atk() * scale * 0.82),
                    Math.round(base.def() * scale * 0.82),
                    base.spd(),
                    base.critRate(),
                    base.combatPower()
            );
            units.add(new CombatUnit("E_" + gridCell, false, gridCell, t, lv, eqTier, boss, tuned));
        }
        return units;
    }

    private long estimateEnemyGroupPower(List<CombatUnit> units) {
        long total = 0L;
        for (CombatUnit u : units) {
            total += statCalc.computeCombatPower(u.getMaxHp(), u.getBaseAtk(), u.getBaseDef(), u.getSpd(), u.getCritRate());
        }
        return Math.min(9_000_000_000_000_000L, total);
    }

    private PveOverviewDto.DungeonStatusDto buildDungeonStatus(DungeonType type, int usedToday) {
        long p1 = estimateEnemyGroupPower(buildDungeonEnemies(1));
        long p2 = estimateEnemyGroupPower(buildDungeonEnemies(2));
        long p3 = estimateEnemyGroupPower(buildDungeonEnemies(3));

        List<PveOverviewDto.DungeonTierInfo> tiers = switch (type) {
            case GOLD -> List.of(
                    new PveOverviewDto.DungeonTierInfo(1, "Cấp 1 (Dễ)", p1, "+8.000 🪙"),
                    new PveOverviewDto.DungeonTierInfo(2, "Cấp 2 (Vừa)", p2, "+16.000 🪙"),
                    new PveOverviewDto.DungeonTierInfo(3, "Cấp 3 (Khó)", p3, "+28.000 🪙")
            );
            case EXP -> List.of(
                    new PveOverviewDto.DungeonTierInfo(1, "Cấp 1 (Dễ)", p1, "+6.500 📘"),
                    new PveOverviewDto.DungeonTierInfo(2, "Cấp 2 (Vừa)", p2, "+13.000 📘"),
                    new PveOverviewDto.DungeonTierInfo(3, "Cấp 3 (Khó)", p3, "+24.000 📘")
            );
            case STONES -> List.of(
                    new PveOverviewDto.DungeonTierInfo(1, "Cấp 1 (Dễ)", p1, "+120 🔮"),
                    new PveOverviewDto.DungeonTierInfo(2, "Cấp 2 (Vừa)", p2, "+240 🔮"),
                    new PveOverviewDto.DungeonTierInfo(3, "Cấp 3 (Khó)", p3, "+420 🔮")
            );
            case SHARDS -> List.of(
                    new PveOverviewDto.DungeonTierInfo(1, "Cấp 1 (Dễ)", p1, "+15 Mảnh"),
                    new PveOverviewDto.DungeonTierInfo(2, "Cấp 2 (Vừa)", p2, "+25 Mảnh"),
                    new PveOverviewDto.DungeonTierInfo(3, "Cấp 3 (Khó)", p3, "+40 Mảnh")
            );
        };
        return new PveOverviewDto.DungeonStatusDto(
                type, type.getDisplayName(), type.getIcon(), type.getDescription(),
                usedToday, MAX_DUNGEON_DAILY, tiers
        );
    }

    private PveProgress getOrResetProgress(Long playerId) {
        LocalDate today = GameTime.today();
        PveProgress prog = pveRepo.findByPlayerId(playerId).orElseGet(() -> {
            PveProgress p = new PveProgress();
            p.setPlayerId(playerId);
            p.setHighestTowerFloor(0);
            p.setScienceTowerFloor(0);
            p.setMagicTowerFloor(0);
            p.setCombatTowerFloor(0);
            p.setDemonTowerFloor(0);
            p.setDivineTowerFloor(0);
            p.setDailyResetDate(today);
            p.setGoldDungeonUsed(0);
            p.setExpDungeonUsed(0);
            p.setStoneDungeonUsed(0);
            p.setShardDungeonUsed(0);
            p.setBossAttemptsUsed(0);
            p.setDailyBossDamage(0L);
            p.setBestBossDamage(0L);
            p.setClaimedBossMilestones("");
            return pveRepo.save(p);
        });
        if (!today.equals(prog.getDailyResetDate())) {
            prog.setDailyResetDate(today);
            prog.setGoldDungeonUsed(0);
            prog.setExpDungeonUsed(0);
            prog.setStoneDungeonUsed(0);
            prog.setShardDungeonUsed(0);
            prog.setBossAttemptsUsed(0);
            prog.setDailyBossDamage(0L);
            prog.setClaimedBossMilestones("");
            prog = pveRepo.save(prog);
        }
        return prog;
    }

    private Set<Integer> parseClaimedSet(String raw) {
        if (raw == null || raw.isBlank()) return new HashSet<>();
        return Arrays.stream(raw.split(","))
                .filter(s -> !s.isBlank())
                .map(Integer::parseInt)
                .collect(Collectors.toSet());
    }

    private BattleReportDto withRewards(BattleReportDto sim, RewardBundleDto rewards) {
        return new BattleReportDto(
                sim.stageNumber(),
                sim.stageCode(),
                sim.stageTitle(),
                sim.backgroundKey(),
                sim.victory(),
                sim.totalRounds(),
                sim.playerAura(),
                sim.enemyAura(),
                sim.initialUnits(),
                sim.events(),
                rewards
        );
    }
}
