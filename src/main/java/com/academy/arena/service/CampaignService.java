package com.academy.arena.service;

import com.academy.arena.domain.catalog.EnemySpawn;
import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.StageDefinition;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.RewardBundleDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class CampaignService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final EquipmentService equipmentService;
    private final ArtifactService artifactService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combatEngine;

    public CampaignService(PlayerBootstrapService bootstrapService,
                           PlayerProfileRepository playerRepo,
                           HeroInstanceRepository heroRepo,
                           FormationSlotRepository slotRepo,
                           EquipmentInstanceRepository equipmentRepo,
                           EquipmentService equipmentService,
                           ArtifactService artifactService,
                           GameCatalog catalog,
                           StatCalculatorService statCalc,
                           CombatEngineService combatEngine) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.equipmentService = equipmentService;
        this.artifactService = artifactService;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.combatEngine = combatEngine;
    }

    @Transactional
    public BattleReportDto battleStage(int stageNumber) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        StageDefinition stage = catalog.getStage(stageNumber);

        if (stageNumber > profile.getHighestClearedStage() + 1) {
            throw new IllegalStateException("Bạn cần vượt ải " + (stageNumber - 1) + " trước khi khiêu chiến ải này.");
        }

        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        Map<Long, HeroInstance> heroMap = new HashMap<>();
        for (HeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            heroMap.put(h.getId(), h);
        }

        Map<Long, List<EquipmentInstance>> eqByHero = new HashMap<>();
        for (EquipmentInstance eq : equipmentRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            if (eq.getEquippedHeroId() != null) {
                eqByHero.computeIfAbsent(eq.getEquippedHeroId(), k -> new ArrayList<>()).add(eq);
            }
        }

        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);

        // Build player combat units
        List<Faction> playerFactions = new ArrayList<>();
        record Deployed(FormationSlot slot, HeroInstance hero, HeroTemplate template) {}
        List<Deployed> deployedList = new ArrayList<>();

        for (FormationSlot slot : slots) {
            if (slot.getHeroInstanceId() != null) {
                HeroInstance h = heroMap.get(slot.getHeroInstanceId());
                if (h != null) {
                    HeroTemplate t = catalog.getHero(h.getTemplateCode());
                    playerFactions.add(t.faction());
                    deployedList.add(new Deployed(slot, h, t));
                }
            }
        }
        if (deployedList.isEmpty()) {
            throw new IllegalStateException("Chưa có tướng nào trong đội hình! Hãy vào tab Đội Hình để xếp tướng.");
        }

        FactionAuraDto playerAura = statCalc.computeFactionAura(playerFactions);
        List<CombatUnit> playerUnits = new ArrayList<>();
        for (Deployed d : deployedList) {
            List<EquipmentInstance> gear = eqByHero.getOrDefault(d.hero().getId(), List.of());
            HeroStatsDto base = statCalc.computeHeroStatsWithEquipment(d.template(), d.hero(), gear);
            if (artifactSpec != null) {
                base = statCalc.applyArtifactPassive(base, artifactSpec.definition(), artifactSpec.level());
            }
            HeroStatsDto effective = statCalc.applyFormationAndAura(base, d.slot().getSlotIndex(), profile.getFormationPattern(), playerAura);
            playerUnits.add(new CombatUnit(
                    "P_" + d.slot().getSlotIndex(),
                    true,
                    d.slot().getSlotIndex(),
                    d.template(),
                    d.hero().getLevel(),
                    false,
                    effective
            ));
        }

        // Build enemy combat units
        List<Faction> enemyFactions = stage.enemies().stream()
                .map(e -> catalog.getHero(e.templateCode()).faction())
                .toList();
        FactionAuraDto enemyAura = statCalc.computeFactionAura(enemyFactions);

        List<CombatUnit> enemyUnits = new ArrayList<>();
        for (EnemySpawn e : stage.enemies()) {
            HeroTemplate t = catalog.getHero(e.templateCode());
            HeroStatsDto base = statCalc.computeHeroStats(t, e.level(), e.tier(), t.rarity().getBaseStars());
            double pveScale = 0.72 + stageNumber * 0.025 + (e.boss() ? 0.25 : 0.0);
            HeroStatsDto tuned = new HeroStatsDto(
                    (int) Math.round(base.hp() * pveScale),
                    (int) Math.round(base.atk() * (pveScale * 0.85)),
                    (int) Math.round(base.def() * (pveScale * 0.85)),
                    base.spd(),
                    base.critRate(),
                    base.combatPower()
            );
            HeroStatsDto effective = statCalc.applyFormationAndAura(tuned, e.slotIndex(), FormationPattern.BALANCED, enemyAura);
            enemyUnits.add(new CombatUnit(
                    "E_" + e.slotIndex(),
                    false,
                    e.slotIndex(),
                    t,
                    e.level(),
                    e.boss(),
                    effective
            ));
        }

        long seed = System.nanoTime() ^ ((long) stageNumber * 31L);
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
                artifactSpec
        );

        RewardBundleDto rewards = new RewardBundleDto(0, 0, 0, 0, 0, false, null);
        if (sim.victory()) {
            boolean firstClear = stageNumber > profile.getHighestClearedStage();
            EquipmentDto drop = (firstClear || ThreadLocalRandom.current().nextDouble() < 0.60)
                    ? equipmentService.grantRandomDrop(profile.getId(), stageNumber)
                    : null;

            if (firstClear) {
                profile.setHighestClearedStage(stageNumber);
                profile.setPlayerLevel(1 + stageNumber / 2);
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

    public int estimateStagePower(StageDefinition stage) {
        int total = 0;
        for (EnemySpawn e : stage.enemies()) {
            HeroTemplate t = catalog.getHero(e.templateCode());
            HeroStatsDto base = statCalc.computeHeroStats(t, e.level(), e.tier(), t.rarity().getBaseStars());
            double pveScale = 0.72 + stage.stageNumber() * 0.025 + (e.boss() ? 0.25 : 0.0);
            total += (int) Math.round(base.combatPower() * pveScale);
        }
        return total;
    }
}
