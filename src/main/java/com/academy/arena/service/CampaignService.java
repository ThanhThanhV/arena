package com.academy.arena.service;

import com.academy.arena.domain.catalog.EnemySpawn;
import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.StageDefinition;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class CampaignService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final EquipmentService equipmentService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combatEngine;
    private final CombatTeamBuilderService teamBuilder;
    private final QuestService questService;

    public CampaignService(PlayerBootstrapService bootstrapService,
                           PlayerProfileRepository playerRepo,
                           EquipmentService equipmentService,
                           GameCatalog catalog,
                           StatCalculatorService statCalc,
                           CombatEngineService combatEngine,
                           CombatTeamBuilderService teamBuilder,
                           QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.equipmentService = equipmentService;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.combatEngine = combatEngine;
        this.teamBuilder = teamBuilder;
        this.questService = questService;
    }

    /**
     * Epic 12 / BL-54 — trận "treo máy" để màn Ra Trận diễn hoạt liên tục như bản gốc:
     * đội hình hiện tại đánh quái của ải treo máy (ải cao nhất đã vượt, tối thiểu ải 1).
     * Chỉ để xem: KHÔNG trao thưởng, KHÔNG đổi tiến độ, không ghi nhiệm vụ.
     */
    @Transactional
    public BattleReportDto previewIdleBattle() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        int stageNumber = Math.max(1, Math.min(catalog.getAllStages().size(), profile.getHighestClearedStage()));
        return simulateStageBattle(profile, catalog.getStage(stageNumber), System.nanoTime());
    }

    private BattleReportDto simulateStageBattle(PlayerProfile profile, StageDefinition stage, long seed) {
        int stageNumber = stage.stageNumber();

        CombatTeamBuilderService.TeamBuild playerTeam = teamBuilder.buildActiveFormationTeam(profile);
        CombatEngineService.ArtifactCombatSpec artifactSpec = playerTeam.artifactSpec();
        FactionAuraDto playerAura = playerTeam.aura();
        List<CombatUnit> playerUnits = playerTeam.units();

        // Build enemy combat units
        List<Faction> enemyFactions = stage.enemies().stream()
                .map(e -> catalog.getHero(e.templateCode()).faction())
                .toList();
        FactionAuraDto enemyAura = statCalc.computeFactionAura(enemyFactions);

        List<CombatUnit> enemyUnits = new ArrayList<>();
        FormationPattern enemyPat = FormationPattern.values()[(stageNumber - 1) % FormationPattern.values().length];
        for (EnemySpawn e : stage.enemies()) {
            HeroTemplate t = catalog.getHero(e.templateCode());
            HeroStatsDto base = statCalc.computeHeroStats(t, e.level(), e.tier(), t.rarity().getBaseStars());
            double pveScale = 0.72 + stageNumber * 0.025 + (e.boss() ? 0.25 : 0.0);
            HeroStatsDto tuned = new HeroStatsDto(
                    Math.round(base.hp() * pveScale),
                    Math.round(base.atk() * (pveScale * 0.85)),
                    Math.round(base.def() * (pveScale * 0.85)),
                    base.spd(),
                    base.critRate(),
                    base.combatPower()
            );
            HeroStatsDto effective = statCalc.applyFormationAndAura(tuned, e.slotIndex(), enemyPat, enemyAura);
            enemyUnits.add(new CombatUnit(
                    "E_" + e.slotIndex(),
                    false,
                    e.slotIndex(),
                    t,
                    e.level(),
                    e.tier(),
                    e.boss(),
                    effective
            ));
        }

        BattleReportDto sim = combatEngine.simulate(
                stage.stageNumber(),
                stage.stageCode(),
                stage.title(),
                stage.backgroundKey(),
                playerUnits,
                enemyUnits,
                playerAura,
                enemyAura,
                seed,
                artifactSpec,
                playerTeam.duelDiskSpec()
        );
        return sim;
    }

    @Transactional
    public BattleReportDto battleStage(int stageNumber) {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        StageDefinition stage = catalog.getStage(stageNumber);

        if (stageNumber > profile.getHighestClearedStage() + 1) {
            throw new IllegalStateException("Bạn cần vượt ải " + (stageNumber - 1) + " trước khi khiêu chiến ải này.");
        }

        BattleReportDto sim = simulateStageBattle(profile, stage, System.nanoTime() ^ ((long) stageNumber * 31L));

        RewardBundleDto rewards = new RewardBundleDto(0, 0, 0, 0, 0, false, null);
        if (sim.victory()) {
            boolean firstClear = stageNumber > profile.getHighestClearedStage();
            EquipmentDto drop = (firstClear || ThreadLocalRandom.current().nextDouble() < 0.60)
                    ? equipmentService.grantRandomDrop(profile.getId(), stageNumber)
                    : null;

            if (firstClear) {
                profile.setHighestClearedStage(stageNumber);
                profile.setPlayerLevel(Math.max(profile.getPlayerLevel(), 1 + stageNumber / 2));
                rewards = new RewardBundleDto(
                        stage.firstClearGold(),
                        stage.firstClearExp(),
                        stage.firstClearStones(),
                        stage.firstClearGems(),
                        stage.firstClearTickets(),
                        true,
                        drop
                );
            } else {
                rewards = new RewardBundleDto(
                        stage.repeatGold(),
                        stage.repeatExp(),
                        stage.repeatStones(),
                        0L,
                        0,
                        false,
                        drop
                );
            }
            profile.setGold(profile.getGold() + rewards.gold());
            profile.setHeroExp(profile.getHeroExp() + rewards.heroExp());
            profile.setBreakthroughStones(profile.getBreakthroughStones() + rewards.breakthroughStones());
            profile.setGems(profile.getGems() + rewards.gems());
            profile.setSummonTickets(profile.getSummonTickets() + rewards.summonTickets());
            playerRepo.save(profile);
        }
        questService.recordBattle(profile.getId(), sim.victory(), false, false);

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

    public long estimateStagePower(StageDefinition stage) {
        long total = 0L;
        for (EnemySpawn e : stage.enemies()) {
            HeroTemplate t = catalog.getHero(e.templateCode());
            HeroStatsDto base = statCalc.computeHeroStats(t, e.level(), e.tier(), t.rarity().getBaseStars());
            double pveScale = 0.72 + stage.stageNumber() * 0.025 + (e.boss() ? 0.25 : 0.0);
            total += Math.round(base.combatPower() * pveScale);
        }
        return total;
    }
}
