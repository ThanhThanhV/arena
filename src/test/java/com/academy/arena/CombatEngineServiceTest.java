package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.ArrayList;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

class CombatEngineServiceTest {

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();

    @Test
    void duelDiskDamageAgainstEnemyCountsAsPlayerDamage() {
        BattleEventDto duelDamage = new BattleEventDto(
                1, BattleEventType.DUEL_DISK_SKILL, "DUEL:RA_PHOENIX", "E_0",
                "Hỏa Điểu", 1200L, 0L, 3800L, 0, 0,
                false, false, StatusEffectType.BURN, List.of(), List.of(), "Duel Disk gây sát thương"
        );
        BattleEventDto duelHeal = new BattleEventDto(
                1, BattleEventType.DUEL_DISK_SKILL, "DUEL:WINGED_KURIBOH", "P_0",
                "Kuriboh", 500L, 300L, 4500L, 0, 0,
                false, false, StatusEffectType.SHIELD, List.of(), List.of(), "Duel Disk hồi máu"
        );

        assertTrue(CombatEngineService.isPlayerDamageAgainstEnemy(duelDamage));
        assertFalse(CombatEngineService.isPlayerDamageAgainstEnemy(duelHeal));
    }

    @Test
    void factionCounterRulesWorkAsExpected() {
        assertTrue(Faction.SCIENCE.counters(Faction.MAGIC));
        assertTrue(Faction.MAGIC.counters(Faction.COMBAT));
        assertTrue(Faction.COMBAT.counters(Faction.SCIENCE));
        assertTrue(Faction.DEMON.counters(Faction.DIVINE));
        assertTrue(Faction.DIVINE.counters(Faction.DEMON));
        assertFalse(Faction.SCIENCE.counters(Faction.COMBAT));
        assertFalse(Faction.SCIENCE.counters(Faction.SCIENCE));
    }

    @Test
    void skillCooldownCycleMatchesHocVienBaVuongRules() {
        // R1: Skill 1 (CD 2) -> R2: Skill 3 / Ult (CD 4) -> R3: Skill 1 -> R4: Basic -> R5: Skill 1 -> R6: Skill 3
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto tankyPlayerStats = new HeroStatsDto(200_000, 450, 300, 180, 0.0, 5000);
        HeroStatsDto tankyEnemyStats = new HeroStatsDto(200_000, 200, 300, 90, 0.0, 5000);

        CombatUnit pUnit = new CombatUnit("P_0", true, 0, kael, 10, 1, false, tankyPlayerStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, bram, 10, 1, false, tankyEnemyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Cooldown Cycle Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 42L
        );

        Set<BattleEventType> primaryActionTypes = Set.of(
                BattleEventType.ACTIVE_SKILL, BattleEventType.ULTIMATE, BattleEventType.BASIC_ATTACK
        );
        Map<Integer, BattleEventType> pActionsByRound = report.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && primaryActionTypes.contains(e.type()))
                .collect(Collectors.toMap(BattleEventDto::round, BattleEventDto::type, (a, b) -> a));

        assertEquals(BattleEventType.ACTIVE_SKILL, pActionsByRound.get(1), "Round 1 must cast Skill 1");
        assertEquals(BattleEventType.ULTIMATE, pActionsByRound.get(2), "Round 2 must cast Skill 3 (Ultimate)");
        assertEquals(BattleEventType.ACTIVE_SKILL, pActionsByRound.get(3), "Round 3 must cast Skill 1 again");
        assertEquals(BattleEventType.BASIC_ATTACK, pActionsByRound.get(4), "Round 4 (both on CD) must use Basic Attack");
        assertEquals(BattleEventType.ACTIVE_SKILL, pActionsByRound.get(5), "Round 5 must cast Skill 1");
        assertEquals(BattleEventType.ULTIMATE, pActionsByRound.get(6), "Round 6 must cast Skill 3 (Ultimate)");
    }

    @Test
    void higherSpeedActsFirstAndTriggersFactionCounterAndEndsCleanly() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");   // Science DPS
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");   // Magic DPS (countered by Science)

        HeroStatsDto fastPlayerStats = new HeroStatsDto(4000, 600, 150, 200, 0.0, 2000);
        HeroStatsDto slowEnemyStats = new HeroStatsDto(1800, 250, 100, 80, 0.0, 1000);

        CombatUnit pUnit = new CombatUnit("P_0", true, 0, kael, 10, 1, false, fastPlayerStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, lyra, 10, 1, false, slowEnemyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Speed & Counter Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 42L
        );

        assertTrue(report.victory());
        assertTrue(report.totalRounds() <= CombatEngineService.MAX_ROUNDS);

        // First combat action in Round 1 must be faster unit P_0 using ACTIVE_SKILL (Skill 1) with faction counter
        var firstAction = report.events().stream()
                .filter(e -> e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.BASIC_ATTACK)
                .findFirst()
                .orElseThrow();
        assertEquals("P_0", firstAction.actorUnitId());
        assertEquals(BattleEventType.ACTIVE_SKILL, firstAction.type());
        assertTrue(firstAction.factionCounter());
    }

    @Test
    void stunnedUnitSkipsTurn() {
        HeroTemplate orion = catalog.getHero("MAG_ORION");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto statsA = new HeroStatsDto(5000, 300, 150, 150, 0.0, 1500);
        HeroStatsDto statsB = new HeroStatsDto(5000, 300, 150, 100, 0.0, 1500);

        CombatUnit pUnit = new CombatUnit("P_0", true, 0, orion, 10, 1, false, statsA);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, bram, 10, 1, false, statsB);
        eUnit.applyStatus(StatusEffectType.STUN, 1, 0.0);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Stun Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 7L
        );

        var stunnedEv = report.events().stream()
                .filter(e -> e.type() == BattleEventType.STUNNED && "E_0".equals(e.actorUnitId()))
                .findFirst()
                .orElseThrow();
        assertTrue(stunnedEv.targetStatuses().contains(StatusEffectType.STUN), "Choáng 1 lượt còn tới cuối hiệp");
        assertEquals(1, stunnedEv.round());
        assertTrue(report.totalRounds() <= CombatEngineService.MAX_ROUNDS);
    }

    @Test
    void artifactSunBladeAndChronoOrbTriggerOnRoundThree() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto tankyStats = new HeroStatsDto(50000, 300, 300, 100, 0.0, 2000);
        CombatUnit pUnit = new CombatUnit("P_0", true, 0, aegis, 10, 1, false, tankyStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, bram, 10, 1, false, tankyStats);

        var sunBlade = catalog.getArtifact("ART_SUN_BLADE");
        var sunSpec = new CombatEngineService.ArtifactCombatSpec(
                sunBlade.code(), sunBlade.name(), sunBlade.colorHex(), 2, sunBlade
        );

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto reportSun = combatEngine.simulate(
                1, "1-1", "Artifact Sun Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 99L, sunSpec
        );
        assertTrue(reportSun.events().stream().anyMatch(e -> e.type() == BattleEventType.ARTIFACT_SKILL && e.round() == 3));

        // Chrono Orb reduces skill cooldowns by -1 on Round 3 -> P_0's Skill 2 cooldown becomes 1 instead of 2, so R4 can cast Skill 2 early!
        CombatUnit pOrb = new CombatUnit("P_0", true, 0, aegis, 10, 1, false, tankyStats);
        CombatUnit eOrb = new CombatUnit("E_0", false, 0, bram, 10, 1, false, tankyStats);
        var chronoOrb = catalog.getArtifact("ART_CHRONO_ORB");
        var orbSpec = new CombatEngineService.ArtifactCombatSpec(
                chronoOrb.code(), chronoOrb.name(), chronoOrb.colorHex(), 1, chronoOrb
        );
        BattleReportDto reportOrb = combatEngine.simulate(
                1, "1-1", "Artifact Chrono Test", "academy_courtyard",
                List.of(pOrb), List.of(eOrb), none, none, 99L, orbSpec
        );
        assertTrue(reportOrb.events().stream().anyMatch(e ->
                e.type() == BattleEventType.ARTIFACT_SKILL && e.round() == 3
                        && e.message().contains("giảm -1 lượt hồi chiêu")));
        assertTrue(reportOrb.events().stream().anyMatch(e ->
                e.round() == 5 && "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.ULTIMATE),
                "Chrono Orb -1 CD on R3 should allow Skill 3 (Ult) at R5 instead of R6");
    }

    @Test
    void bramAndSeraphinaUltimatesGrantTeamShield() {
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        HeroTemplate seraphina = catalog.getHero("DIV_SERAPHINA");
        HeroTemplate enemy = catalog.getHero("SCI_AEGIS");

        HeroStatsDto allyStats = new HeroStatsDto(15000, 500, 200, 150, 0.0, 2000);
        HeroStatsDto enemyStats = new HeroStatsDto(25000, 200, 200, 90, 0.0, 2000);

        CombatUnit pBram = new CombatUnit("P_0", true, 0, bram, 10, 2, false, allyStats);
        CombatUnit pSera = new CombatUnit("P_3", true, 3, seraphina, 10, 2, false, allyStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, enemy, 10, 1, false, enemyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Shield Test", "academy_courtyard",
                List.of(pBram, pSera), List.of(eUnit), none, none, 15L
        );

        assertTrue(report.events().stream().anyMatch(e ->
                e.type() == BattleEventType.BUFF && "P_0".equals(e.actorUnitId()) && e.appliedStatus() == StatusEffectType.SHIELD));
        assertTrue(report.events().stream().anyMatch(e ->
                e.type() == BattleEventType.BUFF && "P_3".equals(e.actorUnitId()) && e.appliedStatus() == StatusEffectType.SHIELD));
    }

    @Test
    void passive2CombatPassivesTriggerWhenTierAtLeastTwo() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");     // START_ROUND_SELF_SHIELD
        HeroTemplate nova = catalog.getHero("SCI_NOVA");       // POST_SKILL_HEAL_LOWEST
        HeroTemplate enemy = catalog.getHero("CMB_KIRA");

        HeroStatsDto tankStats = new HeroStatsDto(10000, 300, 250, 120, 0.0, 2000);
        HeroStatsDto novaStats = new HeroStatsDto(8000, 350, 150, 110, 0.0, 2000);
        HeroStatsDto foeStats = new HeroStatsDto(25000, 420, 200, 140, 0.0, 2000);

        CombatUnit pAegis = new CombatUnit("P_0", true, 0, aegis, 15, 2, false, tankStats);
        CombatUnit pNova = new CombatUnit("P_3", true, 3, nova, 15, 2, false, novaStats);
        pNova.applyDamage(2000); // Ensure an ally has lost HP so Nova's Post-Skill Heal has HP to restore
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, enemy, 15, 2, false, foeStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Passive 2 Test", "academy_courtyard",
                List.of(pAegis, pNova), List.of(eUnit), none, none, 21L
        );

        assertTrue(report.events().stream().anyMatch(e ->
                e.type() == BattleEventType.PASSIVE_TRIGGER && "P_0".equals(e.actorUnitId())
                        && e.skillName().equals(aegis.passive2Name())));
        assertTrue(report.events().stream().anyMatch(e ->
                e.type() == BattleEventType.PASSIVE_TRIGGER && "P_3".equals(e.actorUnitId())
                        && e.skillName().equals(nova.passive2Name())));
    }

    @Test
    void frontRowAndBackRowTargetingMatches3x3Grid() {
        // CMB_KIRA Skill 3 (R2) targets FRONT_ROW; DEM_MORVUS Skill 1 (R1) & Skill 3 (R2) target BACK_ROW
        HeroTemplate kira = catalog.getHero("CMB_KIRA");
        HeroTemplate morvus = catalog.getHero("DEM_MORVUS");
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");

        HeroStatsDto actorStats = new HeroStatsDto(80_000, 1200, 300, 220, 0.0, 5000);
        HeroStatsDto dummyStats = new HeroStatsDto(200_000, 50, 200, 60, 0.0, 2000);

        CombatUnit pKira = new CombatUnit("P_1", true, 1, kira, 20, 2, false, actorStats);
        CombatUnit pMorvus = new CombatUnit("P_6", true, 6, morvus, 20, 2, false, actorStats);

        // ARROW (1-2-2) enemy formation: 1 Front (cell 1), 2 Mid (cells 3, 5), 2 Back (cells 6, 8)
        CombatUnit eFront = new CombatUnit("E_1", false, 1, aegis, 10, 1, false, dummyStats);
        CombatUnit eMid0 = new CombatUnit("E_3", false, 3, aegis, 10, 1, false, dummyStats);
        CombatUnit eMid1 = new CombatUnit("E_5", false, 5, aegis, 10, 1, false, dummyStats);
        CombatUnit eBack0 = new CombatUnit("E_6", false, 6, aegis, 10, 1, false, dummyStats);
        CombatUnit eBack1 = new CombatUnit("E_8", false, 8, aegis, 10, 1, false, dummyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Arrow Targeting", "academy_courtyard",
                List.of(pKira, pMorvus), List.of(eFront, eMid0, eMid1, eBack0, eBack1), none, none, 77L
        );

        var r2FrontUltTargets = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_1".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_1"), r2FrontUltTargets, "FRONT_ROW must hit only Front column (E_1) while alive");

        var r2BackUltTargets = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_6".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_6", "E_8"), r2BackUltTargets, "BACK_ROW must hit only Back column (E_6, E_8)");
    }

    @Test
    void sameLanePriorityForBasicAttackAndLanePierce() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL"); // Skill 1 = LANE_PIERCE
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");

        HeroStatsDto actorStats = new HeroStatsDto(100_000, 500, 300, 200, 0.0, 4000);
        HeroStatsDto dummyStats = new HeroStatsDto(200_000, 10, 200, 50, 0.0, 2000);

        // Kael stands in Bottom lane (slot 8 -> col 2, lane 2)
        CombatUnit pKael = new CombatUnit("P_8", true, 8, kael, 10, 1, false, actorStats);
        // Enemies stand in Top lane (0, 3, 6) and Bottom lane (2, 5, 8)
        CombatUnit eTopFront = new CombatUnit("E_0", false, 0, aegis, 10, 1, false, dummyStats);
        CombatUnit eTopMid = new CombatUnit("E_3", false, 3, aegis, 10, 1, false, dummyStats);
        CombatUnit eBotFront = new CombatUnit("E_2", false, 2, aegis, 10, 1, false, dummyStats);
        CombatUnit eBotMid = new CombatUnit("E_5", false, 5, aegis, 10, 1, false, dummyStats);
        CombatUnit eBotBack = new CombatUnit("E_8", false, 8, aegis, 10, 1, false, dummyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Lane Priority & Pierce", "academy_courtyard",
                List.of(pKael), List.of(eTopFront, eTopMid, eBotFront, eBotMid, eBotBack), none, none, 101L
        );

        // R1 Skill 1 (LANE_PIERCE) from lane 2 must hit E_2, E_5, E_8 in column order and ignore Top lane!
        var r1PierceTargets = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.ACTIVE_SKILL && "P_8".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_2", "E_5", "E_8"), r1PierceTargets, "LANE_PIERCE must pierce Bottom lane Front->Mid->Back");

        // R4 Basic Attack from lane 2 must prefer E_2 (same lane 2) over E_0 (lane 0)!
        var r4BasicTarget = report.events().stream()
                .filter(e -> e.round() == 4 && e.type() == BattleEventType.BASIC_ATTACK && "P_8".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .findFirst()
                .orElseThrow();
        assertEquals("E_2", r4BasicTarget, "Basic Attack must prioritize Front-row foe in same horizontal lane");
    }

    @Test
    void highestAtkEnemyAndLowestHpAllies2TargetingWork() {
        HeroTemplate nyx = catalog.getHero("DEM_NYX");     // Skill 3 = HIGHEST_ATK_ENEMY
        HeroTemplate nova = catalog.getHero("SCI_NOVA");   // Skill 1 = LOWEST_HP_ALLIES_2
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");

        HeroStatsDto supportStats = new HeroStatsDto(10_000, 600, 200, 220, 0.0, 2000);
        HeroStatsDto nyxStats = new HeroStatsDto(10_000, 800, 200, 210, 0.0, 3000);
        HeroStatsDto tankStats = new HeroStatsDto(10_000, 200, 250, 90, 0.0, 1500);
        HeroStatsDto lowAtkFoe = new HeroStatsDto(200_000, 100, 200, 50, 0.0, 1000);
        HeroStatsDto highAtkFoe = new HeroStatsDto(200_000, 950, 200, 50, 0.0, 3000);

        CombatUnit pNova = new CombatUnit("P_6", true, 6, nova, 10, 1, false, supportStats);
        CombatUnit pNyx = new CombatUnit("P_7", true, 7, nyx, 10, 1, false, nyxStats);
        CombatUnit pTank = new CombatUnit("P_1", true, 1, aegis, 10, 1, false, tankStats);
        pNova.applyDamage(4000); // 60% HP
        pNyx.applyDamage(1000);  // 90% HP
        pTank.applyDamage(5000); // 50% HP -> Lowest 2 allies: P_1 (50%), P_6 (60%)

        CombatUnit eFront = new CombatUnit("E_0", false, 0, aegis, 10, 1, false, lowAtkFoe);
        CombatUnit eCarrier = new CombatUnit("E_8", false, 8, nyx, 10, 1, false, highAtkFoe);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Highest ATK & 2 Heal", "academy_courtyard",
                List.of(pNova, pNyx, pTank), List.of(eFront, eCarrier), none, none, 55L
        );

        var r1HealTargets = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.HEAL && "P_6".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("P_1", "P_6"), r1HealTargets, "LOWEST_HP_ALLIES_2 must heal 2 lowest HP% allies");

        var r2NyxUltTargets = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_7".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_8"), r2NyxUltTargets, "HIGHEST_ATK_ENEMY must snipe highest ATK foe regardless of row");
    }

    @Test
    void tauntRedirectsSingleAttacksAndFrontAndMidTargetingExcludesBackCol() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS"); // Skill 1 = FRONT_SINGLE + self TAUNT
        HeroTemplate bram = catalog.getHero("CMB_BRAM");   // Skill 3 = FRONT_AND_MID
        HeroTemplate kira = catalog.getHero("CMB_KIRA");

        HeroStatsDto actorStats = new HeroStatsDto(120_000, 600, 300, 210, 0.0, 4000);
        HeroStatsDto foeStats = new HeroStatsDto(120_000, 300, 200, 120, 0.0, 3000);

        // P_0 (Aegis, lane 0, faster SPD 210) acts first in R1 and activates TAUNT(2 -> 1).
        // E_2 (Aegis, lane 2, SPD 120) then casts Skill 1 (FRONT_SINGLE).
        // Without TAUNT, E_2 (lane 2) would hit P_2 (same lane 2); WITH TAUNT, E_2 MUST hit P_0!
        CombatUnit pAegis = new CombatUnit("P_0", true, 0, aegis, 10, 1, false, actorStats);
        CombatUnit pBram = new CombatUnit("P_2", true, 2, bram, 10, 1, false, actorStats);
        CombatUnit eAegis = new CombatUnit("E_2", false, 2, aegis, 10, 1, false, foeStats);
        CombatUnit eMid = new CombatUnit("E_4", false, 4, kira, 10, 1, false, foeStats);
        CombatUnit eBack = new CombatUnit("E_7", false, 7, kira, 10, 1, false, foeStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Taunt & FrontAndMid", "academy_courtyard",
                List.of(pAegis, pBram), List.of(eAegis, eMid, eBack), none, none, 88L
        );

        var r1EnemySkill1Target = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.ACTIVE_SKILL && "E_2".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .findFirst()
                .orElseThrow();
        assertEquals("P_0", r1EnemySkill1Target, "TAUNT on P_0 must redirect FRONT_SINGLE attack from lane 2 P_2 to P_0");

        // At R2, P_2 (Bram) casts Skill 3 (FRONT_AND_MID) -> must hit E_2 (col 0) and E_4 (col 1), NOT E_7 (col 2)!
        var r2BramTargets = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_2".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_2", "E_4"), r2BramTargets, "FRONT_AND_MID must hit Front + Mid columns and skip Back column");
    }

    @Test
    void silenceForcesBasicAttackAndFreezeSkipsTurnWithExtraDamage() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto fastStats = new HeroStatsDto(120_000, 500, 200, 220, 0.0, 3000);
        HeroStatsDto slowStats = new HeroStatsDto(120_000, 400, 200, 100, 0.0, 3000);

        CombatUnit pKael = new CombatUnit("P_0", true, 0, kael, 20, 2, false, fastStats);
        pKael.applyStatus(StatusEffectType.SILENCE, 2, 0.0);

        CombatUnit eBram = new CombatUnit("E_0", false, 0, bram, 20, 2, false, slowStats);
        eBram.applyStatus(StatusEffectType.FREEZE, 2, 0.0);
        assertEquals(1.0, eBram.getDamageTakenMultiplier(), 1e-6, "TAB_EffectShow[5]: Giam cầm chỉ làm mất lượt, không tăng sát thương");

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Silence & Freeze", "academy_courtyard",
                List.of(pKael), List.of(eBram), none, none, 77L
        );

        var pKaelR1Events = report.events().stream()
                .filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()))
                .map(BattleEventDto::type)
                .toList();
        assertTrue(pKaelR1Events.contains(BattleEventType.BASIC_ATTACK), "SILENCE must force BASIC_ATTACK even when Skill 1 is ready");
        assertFalse(pKaelR1Events.contains(BattleEventType.ACTIVE_SKILL), "SILENCE must block Skill 1 cast");

        var freezeEvent = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.STUNNED && "E_0".equals(e.actorUnitId()))
                .findFirst()
                .orElseThrow();
        assertEquals(StatusEffectType.FREEZE, freezeEvent.appliedStatus(), "FREEZE must skip turn as STUNNED(FREEZE)");

        boolean bramCounteredWhileFrozen = report.events().stream()
                .anyMatch(e -> e.round() == 1 && e.type() == BattleEventType.PASSIVE_TRIGGER && "E_0".equals(e.actorUnitId()));
        assertFalse(bramCounteredWhileFrozen, "FREEZE must prevent counter-attacks");
    }

    @Test
    void healBlockPreventsHealingAndCleanseRemovesDebuffs() {
        HeroTemplate nova = catalog.getHero("SCI_NOVA");
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");

        HeroStatsDto supportStats = new HeroStatsDto(120_000, 1200, 200, 250, 0.0, 4000);
        HeroStatsDto tankStats = new HeroStatsDto(120_000, 200, 300, 80, 0.0, 3000);

        CombatUnit pNova = new CombatUnit("P_6", true, 6, nova, 20, 2, false, supportStats);
        CombatUnit pTank = new CombatUnit("P_0", true, 0, aegis, 20, 2, false, tankStats);
        pTank.applyDamage(50_000);
        pTank.applyStatus(StatusEffectType.HEAL_BLOCK, 3, 0.0);

        assertEquals(0L, pTank.heal(10_000), "HEAL_BLOCK must block direct healing");

        CombatUnit eDummy = new CombatUnit("E_0", false, 0, aegis, 20, 1, false,
                new HeroStatsDto(500_000, 50, 200, 50, 0.0, 2000));

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "HealBlock & Cleanse", "academy_courtyard",
                List.of(pNova, pTank), List.of(eDummy), none, none, 33L
        );

        BattleEventDto r1Heal = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.HEAL
                        && "P_6".equals(e.actorUnitId()) && "P_0".equals(e.targetUnitId()))
                .findFirst()
                .orElseThrow();
        assertTrue(r1Heal.amount() > 0, "Nova Skill 1 must cleanse HEAL_BLOCK first so the heal succeeds");
        assertTrue(r1Heal.targetStatuses().contains(StatusEffectType.SPD_UP), "Nova Skill 1 must also grant SPD_UP");
        assertFalse(r1Heal.targetStatuses().contains(StatusEffectType.HEAL_BLOCK), "HEAL_BLOCK must be removed after cleanse");
    }

    @Test
    void immunityBlocksDebuffsAndDispelStripsEnemyBuffs() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroStatsDto stats = new HeroStatsDto(100_000, 500, 200, 120, 0.0, 3000);

        CombatUnit unit = new CombatUnit("U_0", true, 0, kael, 20, 2, false, stats);
        assertTrue(unit.applyStatus(StatusEffectType.IMMUNITY, 2, 0.0));
        assertFalse(unit.applyStatus(StatusEffectType.POISON, 2, 300.0), "IMMUNITY must block DoT debuffs");
        assertFalse(unit.applyStatus(StatusEffectType.SILENCE, 2, 0.0), "IMMUNITY must block CC debuffs");
        assertFalse(unit.hasStatus(StatusEffectType.POISON));
        assertFalse(unit.hasStatus(StatusEffectType.SILENCE));

        CombatUnit buffedEnemy = new CombatUnit("E_1", false, 1, aegis, 20, 2, false, stats);
        buffedEnemy.applyStatus(StatusEffectType.SHIELD, 2, 8000.0);
        assertEquals(8000L, buffedEnemy.getShield());
        List<StatusEffectType> dispelled = buffedEnemy.dispelBuffs(1);
        assertEquals(List.of(StatusEffectType.SHIELD), dispelled, "Dispel must remove enemy buff");
        assertEquals(0L, buffedEnemy.getShield(), "Dispel of SHIELD must reset shield amount to 0");
    }

    @Test
    void bleedAndPoisonStackAndDealDotDamage() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroStatsDto stats = new HeroStatsDto(200_000, 100, 100, 150, 0.0, 2000);

        CombatUnit pDummy = new CombatUnit("P_0", true, 0, aegis, 10, 1, false,
                new HeroStatsDto(200_000, 10, 500, 50, 0.0, 1000));
        CombatUnit eTarget = new CombatUnit("E_0", false, 0, aegis, 10, 1, false, stats);

        eTarget.applyStatus(StatusEffectType.BLEED, 2, 300.0);
        eTarget.applyStatus(StatusEffectType.BLEED, 2, 300.0); // 2 stacks -> 600 dmg
        eTarget.applyStatus(StatusEffectType.POISON, 2, 200.0);
        eTarget.applyStatus(StatusEffectType.POISON, 2, 200.0);
        eTarget.applyStatus(StatusEffectType.POISON, 2, 200.0);
        eTarget.applyStatus(StatusEffectType.POISON, 2, 200.0); // 4 thể riêng, không có trần (CoexistType 2)

        assertEquals(2, eTarget.getStatus(StatusEffectType.BLEED).getStacks());
        assertEquals(4, eTarget.getStatus(StatusEffectType.POISON).getStacks());

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Stacked DoTs", "academy_courtyard",
                List.of(pDummy), List.of(eTarget), none, none, 99L
        );

        long bleedR1 = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.DOT_TICK
                        && "E_0".equals(e.actorUnitId()) && e.appliedStatus() == StatusEffectType.BLEED)
                .mapToLong(BattleEventDto::amount)
                .sum();
        long poisonR1 = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.DOT_TICK
                        && "E_0".equals(e.actorUnitId()) && e.appliedStatus() == StatusEffectType.POISON)
                .mapToLong(BattleEventDto::amount)
                .sum();

        assertEquals(600L, bleedR1, "2-stack BLEED (300 each) must deal 600 DoT");
        assertEquals(800L, poisonR1, "4 tầng Trúng Độc, mỗi tầng 200");
    }

    @Test
    void aoeSkillEmitsAllPrimaryHitsBeforeCounterAttack() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL"); // Skill 1 = LANE_PIERCE (AoE lane 0)
        HeroTemplate bram = catalog.getHero("CMB_BRAM"); // Passive 2 = COUNTER_ATTACK (50%)

        HeroStatsDto kaelStats = new HeroStatsDto(200_000, 500, 300, 250, 0.0, 4000);
        HeroStatsDto bramStats = new HeroStatsDto(200_000, 250, 200, 80, 0.0, 3000);
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        boolean sawCounter = false;
        for (long seed = 1L; seed <= 20L; seed++) {
            CombatUnit pKael = new CombatUnit("P_0", true, 0, kael, 20, 2, false, kaelStats);
            CombatUnit eBram0 = new CombatUnit("E_0", false, 0, bram, 20, 2, false, bramStats);
            CombatUnit eBram3 = new CombatUnit("E_3", false, 3, bram, 20, 2, false, bramStats);
            CombatUnit eBram6 = new CombatUnit("E_6", false, 6, bram, 20, 2, false, bramStats);

            BattleReportDto report = combatEngine.simulate(
                    1, "3x3", "AoE Counter Order", "academy_courtyard",
                    List.of(pKael), List.of(eBram0, eBram3, eBram6), none, none, seed
            );

            int maxSkillHitIdx = -1;
            int minCounterIdx = Integer.MAX_VALUE;
            for (int i = 0; i < report.events().size(); i++) {
                BattleEventDto ev = report.events().get(i);
                if (ev.round() != 1) continue;
                if (ev.type() == BattleEventType.ACTIVE_SKILL && "P_0".equals(ev.actorUnitId())) {
                    maxSkillHitIdx = Math.max(maxSkillHitIdx, i);
                } else if (ev.type() == BattleEventType.PASSIVE_TRIGGER && "P_0".equals(ev.targetUnitId())) {
                    minCounterIdx = Math.min(minCounterIdx, i);
                    sawCounter = true;
                }
            }
            if (minCounterIdx != Integer.MAX_VALUE) {
                assertTrue(maxSkillHitIdx < minCounterIdx,
                        "All AoE primary hits must emit before counter-attack passive triggers (seed=" + seed + ")");
            }
        }
        assertTrue(sawCounter, "At least one counter-attack must trigger across seeds to verify ordering");
    }

    @Test
    void artifactSkillRespectsImmunityAndFreezeExtraDamage() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        var sunBlade = catalog.getArtifact("ART_SUN_BLADE");
        var spec = new CombatEngineService.ArtifactCombatSpec(
                sunBlade.code(), sunBlade.name(), sunBlade.colorHex(), 1, sunBlade
        );

        HeroStatsDto playerStats = new HeroStatsDto(500_000, 1000, 300, 50, 0.0, 2000);
        HeroStatsDto enemyStats = new HeroStatsDto(500_000, 50, 200, 50, 0.0, 2000);
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        boolean sawImmunityMessage = false;
        for (long seed = 1L; seed <= 15L; seed++) {
            CombatUnit pUnit = new CombatUnit("P_0", true, 0, aegis, 5, 1, false, playerStats);
            CombatUnit eImmune = new CombatUnit("E_0", false, 0, aegis, 5, 1, false, enemyStats);
            CombatUnit eFrozen = new CombatUnit("E_3", false, 3, aegis, 5, 1, false, enemyStats);
            CombatUnit eNormal = new CombatUnit("E_6", false, 6, aegis, 5, 1, false, enemyStats);

            eImmune.applyStatus(StatusEffectType.IMMUNITY, 5, 0.0);
            eFrozen.applyStatus(StatusEffectType.FREEZE, 5, 0.0);

            BattleReportDto report = combatEngine.simulate(
                    1, "3x3", "Artifact Checks", "academy_courtyard",
                    List.of(pUnit), List.of(eImmune, eFrozen, eNormal), none, none, seed, spec
            );

            BattleEventDto immuneHit = report.events().stream()
                    .filter(e -> e.round() == 3 && e.type() == BattleEventType.ARTIFACT_SKILL && "E_0".equals(e.targetUnitId()))
                    .findFirst()
                    .orElseThrow();
            BattleEventDto frozenHit = report.events().stream()
                    .filter(e -> e.round() == 3 && e.type() == BattleEventType.ARTIFACT_SKILL && "E_3".equals(e.targetUnitId()))
                    .findFirst()
                    .orElseThrow();
            BattleEventDto normalHit = report.events().stream()
                    .filter(e -> e.round() == 3 && e.type() == BattleEventType.ARTIFACT_SKILL && "E_6".equals(e.targetUnitId()))
                    .findFirst()
                    .orElseThrow();

            assertNull(immuneHit.appliedStatus(), "IMMUNITY must block Artifact debuff");
            assertFalse(immuneHit.targetStatuses().contains(StatusEffectType.BURN), "Immune unit must not gain BURN from Artifact in Round 3");
            if (immuneHit.message().contains("[Miễn Nhiễm!]")) {
                sawImmunityMessage = true;
            }
            assertEquals(normalHit.amount(), frozenHit.amount(), "Giam cầm không làm tăng sát thương phải chịu");
        }
        assertTrue(sawImmunityMessage, "Artifact must emit [Miễn Nhiễm!] when IMMUNITY blocks BURN");
    }

    @Test
    void tohkaSkill1HitsAllEnemiesAndBuffsTeamCritWhileUltPiercesFrontLane() {
        HeroTemplate tohka = catalog.getHero("DIV_TOHKA");
        HeroTemplate sylvie = catalog.getHero("MAG_SYLVIE");
        HeroTemplate nyx = catalog.getHero("DEM_NYX");
        HeroTemplate kira = catalog.getHero("CMB_KIRA");

        HeroStatsDto tohkaStats = new HeroStatsDto(200_000, 300, 200, 250, 0.22, 4000);
        HeroStatsDto allyStats = new HeroStatsDto(200_000, 10, 200, 40, 0.0, 2000);
        HeroStatsDto enemyStats = new HeroStatsDto(500_000, 10, 200, 40, 0.0, 2000);

        CombatUnit pTohka = new CombatUnit("P_0", true, 0, tohka, 20, 2, false, tohkaStats);
        CombatUnit pAlly = new CombatUnit("P_3", true, 3, sylvie, 20, 1, false, allyStats);

        CombatUnit eFront0 = new CombatUnit("E_0", false, 0, nyx, 20, 1, false, enemyStats);
        eFront0.applyStatus(StatusEffectType.SHIELD, 4, 80_000.0);
        CombatUnit eFront1 = new CombatUnit("E_1", false, 1, kira, 20, 1, false, enemyStats);
        CombatUnit eBack6 = new CombatUnit("E_6", false, 6, kira, 20, 1, false, enemyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "3x3", "Tohka Skill Showcase", "celestial_ruins",
                List.of(pTohka, pAlly), List.of(eFront0, eFront1, eBack6), none, none, 101L
        );

        List<BattleEventDto> r1Hits = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.ACTIVE_SKILL && "P_0".equals(e.actorUnitId()))
                .toList();
        Set<String> r1HitTargets = r1Hits.stream().map(BattleEventDto::targetUnitId).collect(Collectors.toSet());
        assertEquals(Set.of("E_0", "E_1", "E_6"), r1HitTargets,
                "Tohka Skill 1 must hit ALL enemies");
        for (BattleEventDto hitEv : r1Hits) {
            assertEquals(5, hitEv.hitDamages().size(), "Tohka Skill 1 must split damage into 5 hits");
            assertEquals(hitEv.amount(), hitEv.hitDamages().stream().mapToLong(Long::longValue).sum(),
                    "Tohka Skill 1 hitDamages sum must equal total amount");
            assertTrue(hitEv.hitDamages().stream().allMatch(h -> h > 0), "All multi-hit parts must be > 0");
        }

        Set<String> r1CritBuffAllies = report.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.BUFF
                        && "P_0".equals(e.actorUnitId()) && e.appliedStatus() == StatusEffectType.CRIT_UP)
                .map(BattleEventDto::targetUnitId)
                .collect(Collectors.toSet());
        assertEquals(Set.of("P_0", "P_3"), r1CritBuffAllies,
                "Tohka Skill 1 must buff CRIT_UP to ALL allies");

        BattleEventDto r2UltOnFront0 = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE
                        && "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()))
                .findFirst()
                .orElseThrow();
        List<BattleEventDto> r2UltEvents = report.events().stream()
                .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_0".equals(e.actorUnitId()))
                .toList();
        List<String> r2UltTargets = r2UltEvents.stream()
                .map(BattleEventDto::targetUnitId)
                .toList();
        assertEquals(List.of("E_0", "E_6"), r2UltTargets,
                "Tohka Ultimate must pierce Tohka's lane Front->Back (E_0, E_6) and skip middle-lane E_1");
        for (BattleEventDto ultEv : r2UltEvents) {
            assertEquals(3, ultEv.hitDamages().size(), "Tohka Ultimate must split damage into 3 hits");
            assertEquals(ultEv.amount(), ultEv.hitDamages().stream().mapToLong(Long::longValue).sum(),
                    "Tohka Ultimate hitDamages sum must equal total amount");
            assertTrue(ultEv.hitDamages().stream().allMatch(h -> h > 0), "All Ultimate multi-hit parts must be > 0");
        }
        assertEquals(0L, r2UltOnFront0.shieldAfter(),
                "Tohka Ultimate dispel must strip SHIELD from front-lane target E_0");
    }

    @Test
    void selfAppliedBuffsKeepFullDurationAndBossSelfPassiveIsNotCountedAsPlayerDamage() {
        // 1. TAB_Buffer.LastTime tính cả hiệp được gắn: buff 1 lượt hết ngay cuối hiệp đó, 2 lượt còn trọn hiệp sau
        HeroTemplate tohka = catalog.getHero("DIV_TOHKA");
        HeroStatsDto stats = new HeroStatsDto(100_000, 500, 200, 180, 0.20, 5000);
        CombatUnit unit = new CombatUnit("P_0", true, 0, tohka, 20, 2, false, stats);

        unit.applyStatus(StatusEffectType.TAUNT, 1, 0.0);
        unit.applyStatus(StatusEffectType.CRIT_UP, 2, 0.1);
        unit.tickStatusesEndOfRound();
        assertFalse(unit.hasStatus(StatusEffectType.TAUNT));
        assertTrue(unit.hasStatus(StatusEffectType.CRIT_UP));
        unit.tickStatusesEndOfRound();
        assertFalse(unit.hasStatus(StatusEffectType.CRIT_UP));

        // 2. Full combat check: Tohka casts Skill 1 (2-turn CRIT_UP) in Round 1 -> must still have CRIT_UP after Round 2 ends!
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        CombatUnit pTohka = new CombatUnit("P_0", true, 0, tohka, 20, 1, false, new HeroStatsDto(300_000, 400, 200, 220, 0.20, 5000));
        CombatUnit eDummy = new CombatUnit("E_0", false, 0, aegis, 20, 1, false, new HeroStatsDto(500_000, 50, 200, 80, 0.0, 3000));
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "SELF-BUFF", "Self Buff Duration Test", "academy_courtyard",
                List.of(pTohka), List.of(eDummy), none, none, 555L
        );

        BattleEventDto r2LastTohkaEv = report.events().stream()
                .filter(e -> e.round() == 2 && "P_0".equals(e.actorUnitId()))
                .reduce((first, second) -> second)
                .orElseThrow();
        assertTrue(r2LastTohkaEv.actorStatuses().contains(StatusEffectType.CRIT_UP),
                "Tohka's 2-turn CRIT_UP from Round 1 must still remain active after Round 2 (1 turn left for Round 3)");

        // 3. Boss damage filter: Boss self-heal/shield PASSIVE_TRIGGER (E_1 -> E_1) must NOT count as player damage
        BattleEventDto bossSelfHeal = new BattleEventDto(
                2, BattleEventType.PASSIVE_TRIGGER, "E_1", "E_1", "Thu Hoạch Linh Hồn",
                37_500L, 0, 100_000L, 0, 0, false, false, null, List.of(), List.of(), "Boss heal"
        );
        BattleEventDto playerCounter = new BattleEventDto(
                2, BattleEventType.PASSIVE_TRIGGER, "P_0", "E_1", "Phản Đòn Cương Thép",
                1_200L, 0, 98_800L, 0, 0, false, false, null, List.of(), List.of(), "Player counter"
        );
        BattleEventDto bossDot = new BattleEventDto(
                2, BattleEventType.DOT_TICK, "E_1", "E_1", "Thiêu Đốt",
                800L, 0, 98_000L, 0, 0, false, false, StatusEffectType.BURN, List.of(), List.of(), "Burn tick"
        );
        BattleEventDto artifactHit = new BattleEventDto(
                3, BattleEventType.ARTIFACT_SKILL, null, "E_1", "Thánh Kiếm Thái Dương",
                2_400L, 0, 95_600L, 0, 0, false, false, null, List.of(), List.of(), "Artifact hit"
        );
        assertFalse(CombatEngineService.isPlayerDamageAgainstEnemy(bossSelfHeal));
        assertTrue(CombatEngineService.isPlayerDamageAgainstEnemy(playerCounter));
        assertTrue(CombatEngineService.isPlayerDamageAgainstEnemy(bossDot));
        assertTrue(CombatEngineService.isPlayerDamageAgainstEnemy(artifactHit));
    }

    @Test
    void gilgameshDivineHeroSkillsAndPassivesWorkCorrectly() {
        HeroTemplate gil = catalog.getHero("DIV_GILGAMESH");
        assertNotNull(gil);
        assertEquals("Gilgamesh", gil.name());
        assertEquals(com.academy.arena.domain.enums.Faction.DIVINE, gil.faction());
        assertEquals(com.academy.arena.domain.enums.Rarity.SSR, gil.rarity());

        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroTemplate kira = catalog.getHero("CMB_KIRA");
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");
        CombatUnit pGil = new CombatUnit("P_0", true, 0, gil, 40, 2, false,
                new HeroStatsDto(80_000, 3_200, 1_100, 220, 0.24, 15_000));
        CombatUnit eTank = new CombatUnit("E_0", false, 0, aegis, 40, 1, false,
                new HeroStatsDto(200_000, 1_000, 1_200, 90, 0.05, 8_000));
        CombatUnit eCarry1 = new CombatUnit("E_1", false, 1, kira, 40, 1, false,
                new HeroStatsDto(200_000, 4_200, 900, 110, 0.10, 12_000));
        CombatUnit eCarry2 = new CombatUnit("E_2", false, 2, lyra, 40, 1, false,
                new HeroStatsDto(200_000, 3_600, 850, 105, 0.10, 11_000));

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "GIL-TEST", "Gilgamesh Combat Test", "celestial_ruins",
                List.of(pGil), List.of(eTank, eCarry1, eCarry2), none, none, 777L
        );

        // Round 1: Thiên Tỏa Enkidu targets TOP 2 HIGHEST_ATK_ENEMIES (E_1 and E_2, skipping low-ATK E_0) with 3 hits each
        List<BattleEventDto> r1Skills = report.events().stream()
                .filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.ACTIVE_SKILL)
                .toList();
        assertEquals(2, r1Skills.size(), "Thiên Tỏa Enkidu must hit the top 2 highest-ATK enemies");
        assertTrue(r1Skills.stream().allMatch(e -> "Thiên Tỏa Enkidu".equals(e.skillName()) && e.hitDamages().size() == 3));
        Set<String> r1Targets = r1Skills.stream().map(BattleEventDto::targetUnitId).collect(java.util.stream.Collectors.toSet());
        assertEquals(Set.of("E_1", "E_2"), r1Targets, "Must target E_1 (4200 ATK) and E_2 (3600 ATK), skipping E_0 (1000 ATK)");

        // Round 2: Vương Chi Bảo Khố • Ea hits ALL 3 enemies with 5 hits and grants self SHIELD
        List<BattleEventDto> r2Ults = report.events().stream()
                .filter(e -> e.round() == 2 && "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.ULTIMATE)
                .toList();
        assertEquals(3, r2Ults.size(), "Vương Chi Bảo Khố • Ea must hit all 3 enemies");
        assertTrue(r2Ults.stream().allMatch(e -> "Vương Chi Bảo Khố • Ea".equals(e.skillName()) && e.hitDamages().size() == 5));
        boolean grantedSelfShield = report.events().stream()
                .anyMatch(e -> e.round() == 2 && "P_0".equals(e.actorUnitId()) && "P_0".equals(e.targetUnitId())
                        && e.type() == BattleEventType.BUFF && e.appliedStatus() == StatusEffectType.SHIELD
                        && e.shieldAfter() > 0);
        assertTrue(grantedSelfShield,
                "Vương Chi Bảo Khố • Ea must grant Golden Shield to Gilgamesh");
    }

    @Test
    void thorDivineHeroBoomerangKn1AndMaxHpHealShieldKn3WorkCorrectly() {
        HeroTemplate thor = catalog.getHero("DIV_THOR");
        assertNotNull(thor);
        assertEquals("Thor", thor.name());
        assertEquals(com.academy.arena.domain.enums.Faction.DIVINE, thor.faction());
        assertEquals(com.academy.arena.domain.enums.Rarity.SSR, thor.rarity());

        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroTemplate kira = catalog.getHero("CMB_KIRA");
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");

        CombatUnit pThor = new CombatUnit("P_0", true, 0, thor, 40, 2, false,
                new HeroStatsDto(100_000, 3_000, 1_500, 140, 0.16, 15_000));
        CombatUnit pAlly1 = new CombatUnit("P_1", true, 1, kira, 40, 1, false,
                new HeroStatsDto(60_000, 1_800, 800, 120, 0.10, 10_000));
        CombatUnit pAlly2 = new CombatUnit("P_2", true, 2, lyra, 40, 1, false,
                new HeroStatsDto(50_000, 1_800, 800, 115, 0.10, 10_000));
        // Pre-damage pAlly1 & pAlly2 below 40% HP so KN3 targets them cleanly
        pAlly1.applyDamage(42_000L);
        pAlly2.applyDamage(35_000L);

        CombatUnit e0 = new CombatUnit("E_0", false, 0, aegis, 40, 1, false,
                new HeroStatsDto(200_000, 1_200, 1_000, 90, 0.05, 8_000));
        CombatUnit e1 = new CombatUnit("E_1", false, 1, kira, 40, 1, false,
                new HeroStatsDto(200_000, 1_200, 900, 85, 0.05, 8_000));
        CombatUnit e2 = new CombatUnit("E_2", false, 2, lyra, 40, 1, false,
                new HeroStatsDto(200_000, 1_200, 850, 80, 0.05, 8_000));

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "THOR-TEST", "Thor Combat Test", "celestial_ruins",
                List.of(pThor, pAlly1, pAlly2), List.of(e0, e1, e2), none, none, 888L
        );

        // Round 1: KN1 Lôi Đình Phá Giáp hits ALL 3 enemies with a single slam hit each
        List<BattleEventDto> r1Skills = report.events().stream()
                .filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.ACTIVE_SKILL)
                .toList();
        assertEquals(3, r1Skills.size(), "Thor KN1 must hit all 3 enemies");
        assertTrue(r1Skills.stream().allMatch(e -> "Lôi Đình Phá Giáp".equals(e.skillName()) && e.hitDamages().size() <= 1));

        // Round 2: KN3 Lôi Quang Hộ Mệnh heals 50% target max HP + grants ATK-scaled virtual SHIELD to 2 lowest-HP allies
        List<BattleEventDto> r2Heals = report.events().stream()
                .filter(e -> e.round() == 2 && "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.HEAL
                        && "Lôi Quang Hộ Mệnh".equals(e.skillName()))
                .toList();
        assertEquals(2, r2Heals.size(), "Thor KN3 must target exactly 2 lowest-HP allies");
        for (BattleEventDto h : r2Heals) {
            long expectedMaxHp = "P_1".equals(h.targetUnitId()) ? 60_000L : ("P_2".equals(h.targetUnitId()) ? 50_000L : 100_000L);
            assertEquals(Math.round(expectedMaxHp * 0.50), h.amount(), "Thor KN3 must heal 50% of target max HP");
            assertEquals(StatusEffectType.SHIELD, h.appliedStatus(), "Thor KN3 must grant virtual SHIELD");
            assertTrue(h.shieldAfter() >= Math.round(3_000 * 1.65), "Thor KN3 shield must scale from Thor's ATK (165% ATK)");
        }
    }

    @Test
    void thorGuardInterceptsBeforeBelldandyDamageShareAndKeepsTotalDamageDistributed() {
        HeroTemplate ally = catalog.getHero("CMB_BRAM");
        HeroTemplate thorTemplate = catalog.getHero("DIV_THOR");
        HeroTemplate attackerTemplate = catalog.getHero("SCI_AEGIS");

        HeroStatsDto allyStats = new HeroStatsDto(500_000, 100, 100, 40, 0.0, 1_000);
        CombatUnit front = new CombatUnit("P_0", true, 0, ally, 20, 1, false, allyStats);
        CombatUnit back1 = new CombatUnit("P_6", true, 6, ally, 20, 1, false, allyStats);
        CombatUnit back2 = new CombatUnit("P_7", true, 7, ally, 20, 1, false, allyStats);
        CombatUnit thor = new CombatUnit("P_8", true, 8, thorTemplate, 20, 1, false, allyStats);
        for (CombatUnit unit : List.of(front, back1, back2, thor)) {
            unit.applyStatus(StatusEffectType.DAMAGE_SHARE, 2, 0.10);
        }
        back1.applyDamage(1_000L);
        back2.applyDamage(2_000L);
        thor.setThorAssistSpec(new CombatUnit.ThorAssistSpec(1, 0.10, 0.02));
        front.applyStatus(StatusEffectType.DAMAGE_GUARD, 1, 0.50, thor);

        CombatUnit attacker = new CombatUnit("E_0", false, 0, attackerTemplate, 20, 1, false,
                new HeroStatsDto(5_000_000, 8_000, 100, 500, 0.0, 1_000));
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        BattleReportDto report = combatEngine.simulate(
                1, "SHARE-GUARD", "Damage Share + Thor Guard", "academy_courtyard",
                List.of(front, back1, back2, thor), List.of(attacker), none, none, 20261220L
        );

        assertTrue(report.events().stream().anyMatch(e ->
                        e.appliedStatus() == StatusEffectType.DAMAGE_GUARD && "P_8".equals(e.targetUnitId())),
                "Thor must receive the 50% intercepted portion");
        assertTrue(report.events().stream().anyMatch(e ->
                        e.appliedStatus() == StatusEffectType.DAMAGE_GUARD && "P_7".equals(e.targetUnitId())
                                && "P_8".equals(e.actorUnitId())),
                "Thor must protect the lowest-current-HP back-row ally at round start");
        List<BattleEventDto> sharedEvents = report.events().stream()
                .filter(e -> e.type() == BattleEventType.DAMAGE_SHARED
                        && e.appliedStatus() == StatusEffectType.DAMAGE_SHARE)
                .toList();
        long sharedRecipients = sharedEvents.stream().map(BattleEventDto::targetUnitId).distinct().count();
        assertTrue(sharedRecipients >= 2,
                "The remaining active-attack damage must be split across living allies without re-splitting Thor's intercepted damage");
        assertTrue(sharedEvents.stream().allMatch(e -> e.actorUnitId() == null),
                "A shared recipient result must not identify Belldandy/the original attacker as attacking an ally");
    }
    @Test
    void belldandyBarrierSharesBurnTicksWithTheTeam() {
        HeroTemplate hero = catalog.getHero("SCI_AEGIS");
        HeroStatsDto playerStats = new HeroStatsDto(500_000, 10, 100, 40, 0.0, 1_000);
        HeroStatsDto enemyStats = new HeroStatsDto(500_000, 10, 100, 50, 0.0, 1_000);

        CombatUnit player = new CombatUnit("P_0", true, 0, hero, 20, 1, false, playerStats);
        CombatUnit burned = new CombatUnit("E_0", false, 0, hero, 20, 1, false, enemyStats);
        CombatUnit ally1 = new CombatUnit("E_1", false, 1, hero, 20, 1, false, enemyStats);
        CombatUnit ally2 = new CombatUnit("E_2", false, 2, hero, 20, 1, false, enemyStats);
        // report_1068, report_1061: rơi HP và Lời Nguyền được chia khi Kết Giới còn
        for (CombatUnit unit : List.of(burned, ally1, ally2)) {
            unit.applyStatus(StatusEffectType.DAMAGE_SHARE, 2, 0.10);
        }
        burned.applyStatus(StatusEffectType.BURN, 2, 300.0);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "DOT-NO-SHARE", "DoT Damage Is Not Shared", "academy_courtyard",
                List.of(player), List.of(burned, ally1, ally2), none, none, 20261220L
        );

        int dotTickIndex = -1;
        for (int i = 0; i < report.events().size(); i++) {
            BattleEventDto event = report.events().get(i);
            if (event.round() == 1 && event.type() == BattleEventType.DOT_TICK
                    && "E_0".equals(event.targetUnitId()) && event.appliedStatus() == StatusEffectType.BURN) {
                dotTickIndex = i;
                break;
            }
        }
        assertTrue(dotTickIndex >= 0);
        assertEquals(List.of(100L, 100L), report.events().subList(dotTickIndex + 1, report.events().size()).stream()
                .takeWhile(e -> e.type() == BattleEventType.DAMAGE_SHARED && "Kết Giới Linh Hồn".equals(e.skillName()))
                .map(BattleEventDto::amount).toList(), "Phần chia ghi ngay sau đòn gốc");
        assertEquals(100L, report.events().get(dotTickIndex).amount());
        assertTrue(report.events().subList(dotTickIndex, report.events().size()).stream()
                .takeWhile(e -> e.round() == 1).noneMatch(e -> e.type() == BattleEventType.BASIC_ATTACK || e.type() == BattleEventType.ACTIVE_SKILL),
                "Rơi HP xảy ra ở cuối hiệp, sau mọi hành động");
    }


    @Test
    void curseLayersBurstTogetherAtTheEndOfTheSecondRoundAfterTheBarrierFades() {
        HeroTemplate hero = catalog.getHero("SCI_AEGIS");
        HeroStatsDto playerStats = new HeroStatsDto(500_000, 10, 100, 40, 0.0, 1_000);
        HeroStatsDto enemyStats = new HeroStatsDto(500_000, 10, 100, 50, 0.0, 1_000);

        CombatUnit player = new CombatUnit("P_0", true, 0, hero, 20, 1, false, playerStats);
        CombatUnit cursed = new CombatUnit("E_0", false, 0, hero, 20, 1, false, enemyStats);
        CombatUnit ally1 = new CombatUnit("E_1", false, 1, hero, 20, 1, false, enemyStats);
        CombatUnit ally2 = new CombatUnit("E_2", false, 2, hero, 20, 1, false, enemyStats);
        for (CombatUnit unit : List.of(cursed, ally1, ally2)) {
            unit.applyStatus(StatusEffectType.DAMAGE_SHARE, 2, 0.10);
        }
        cursed.applyStatus(StatusEffectType.CURSE, 2, 300.0);
        cursed.applyStatus(StatusEffectType.CURSE, 2, 300.0);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "CURSE-DOT", "Curse DoT Regression", "academy_courtyard",
                List.of(player), List.of(cursed, ally1, ally2), none, none, 20261221L
        );

        BattleEventDto curseTick = report.events().stream()
                .filter(e -> e.type() == BattleEventType.DOT_TICK
                        && "E_0".equals(e.targetUnitId()) && e.appliedStatus() == StatusEffectType.CURSE)
                .findFirst().orElse(null);
        assertNotNull(curseTick, "CURSE must emit its own burst event");
        assertEquals(2, curseTick.round(), "Curse bursts at the end of the second turn, not every turn");
        assertEquals(600L, curseTick.amount(), "Two curse applications must stack independently");
        int curseTickIndex = report.events().indexOf(curseTick);
        assertTrue(report.events().subList(curseTickIndex - 1, curseTickIndex).stream().noneMatch(e ->
                        e.type() == BattleEventType.DAMAGE_SHARED),
                "Kết Giới tan cùng hiệp thì tan trước, Lời Nguyền không còn được chia");
    }

    @Test
    void aoeSharedDamageNeverResolvesTheSameDefeatTwice() {
        // Chiêu AoE trúng E_0 trước (còn sống), rồi phần ST chia sẻ từ đòn vào E_1/E_6 hạ E_0:
        // E_0 chỉ được phát DEATH / xử lý hạ gục đúng 1 lần.
        HeroTemplate tohka = catalog.getHero("DIV_TOHKA");
        HeroTemplate kira = catalog.getHero("CMB_KIRA");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        int scenariosWithDeaths = 0;
        for (int atk = 200; atk <= 4000; atk += 100) {
            for (int hp : new int[]{3000, 6000, 12000}) {
                CombatUnit p = new CombatUnit("P_0", true, 0, tohka, 20, 2, false,
                        new HeroStatsDto(900_000, atk, 200, 250, 0.0, 4000));
                List<CombatUnit> enemies = new ArrayList<>();
                for (int slot : new int[]{0, 1, 6}) {
                    CombatUnit e = new CombatUnit("E_" + slot, false, slot, kira, 20, 1, false,
                            new HeroStatsDto(hp, 10, 50, 40, 0.0, 2000));
                    e.applyStatus(StatusEffectType.DAMAGE_SHARE, 2, 0.10);
                    enemies.add(e);
                }
                BattleReportDto report = combatEngine.simulate(1, "3x3", "AoE share defeat", "academy_courtyard",
                        List.of(p), enemies, none, none, 7L);
                Map<String, Long> deaths = report.events().stream()
                        .filter(e -> e.type() == BattleEventType.DEATH)
                        .collect(Collectors.groupingBy(BattleEventDto::targetUnitId, Collectors.counting()));
                if (!deaths.isEmpty()) scenariosWithDeaths++;
                int finalAtk = atk, finalHp = hp;
                deaths.forEach((unitId, count) -> assertEquals(1L, count,
                        unitId + " must die exactly once (atk=" + finalAtk + ", hp=" + finalHp + ")"));
            }
        }
        assertTrue(scenariosWithDeaths > 30, "The sweep must actually exercise defeats");
    }

    @Test
    void belldandyTeamHealsOnceWhenSoulBarrierFades() {
        HeroTemplate hero = catalog.getHero("SCI_AEGIS");
        HeroStatsDto stats = new HeroStatsDto(500_000, 1_000, 100, 40, 0.0, 1_000);
        CombatUnit bell = new CombatUnit("P_0", true, 0, hero, 20, 1, false, stats);
        CombatUnit a1 = new CombatUnit("P_1", true, 1, hero, 20, 1, false, stats);
        CombatUnit a2 = new CombatUnit("P_6", true, 6, hero, 20, 1, false, stats);
        bell.setSoulBarrierExpireHealPct(1.18);
        for (CombatUnit u : List.of(bell, a1, a2)) {
            u.applyStatus(StatusEffectType.DAMAGE_SHARE, 1, 0.10);
            u.applyDamage(50_000L);
        }
        CombatUnit enemy = new CombatUnit("E_0", false, 0, hero, 20, 1, false,
                new HeroStatsDto(5_000_000, 1, 100, 10, 0.0, 1_000));
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(1, "3x3", "Belldandy barrier heal", "academy_courtyard",
                List.of(bell, a1, a2), List.of(enemy), none, none, 20261221L);

        List<BattleEventDto> heals = report.events().stream()
                .filter(e -> e.type() == BattleEventType.HEAL && "Kết Giới Linh Hồn".equals(e.skillName()))
                .toList();
        assertEquals(3, heals.size(), "Every living ally heals exactly once when the barrier fades");
        assertEquals(Set.of("P_0", "P_1", "P_6"), heals.stream().map(BattleEventDto::targetUnitId).collect(Collectors.toSet()));
        long expected = Math.round(bell.getEffectiveAtk() * 1.18);
        assertTrue(heals.stream().allMatch(h -> h.amount() == expected && "P_0".equals(h.actorUnitId())),
                "Heal = 118% of Belldandy ATK (" + expected + ")");
        int healIdx = report.events().indexOf(heals.get(0));
        assertTrue(report.events().subList(healIdx, report.events().size()).stream()
                        .noneMatch(e -> e.type() == BattleEventType.DAMAGE_SHARED),
                "Damage is no longer shared after the barrier faded");
    }
}
