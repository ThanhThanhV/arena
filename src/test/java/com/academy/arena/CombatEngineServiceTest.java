package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class CombatEngineServiceTest {

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();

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
    void higherSpeedActsFirstAndTriggersUltimateAndTerminates() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");   // Science DPS
        HeroTemplate lyra = catalog.getHero("MAG_LYRA");   // Magic DPS (countered by Science)

        HeroStatsDto fastPlayerStats = new HeroStatsDto(4000, 600, 150, 200, 0.0, 2000);
        HeroStatsDto slowEnemyStats = new HeroStatsDto(1800, 250, 100, 80, 0.0, 1000);

        CombatUnit pUnit = new CombatUnit("P_0", true, 0, kael, 10, false, fastPlayerStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, lyra, 10, false, slowEnemyStats);

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 42L
        );

        assertTrue(report.victory());
        assertTrue(report.totalRounds() <= CombatEngineService.MAX_ROUNDS);

        // First combat action should be by faster unit P_0 and trigger faction counter
        var firstAttack = report.events().stream()
                .filter(e -> e.type() == BattleEventType.BASIC_ATTACK)
                .findFirst()
                .orElseThrow();
        assertEquals("P_0", firstAttack.actorUnitId());
        assertTrue(firstAttack.factionCounter());

        // Rage started at 50 -> +50 on first basic = 100 -> second turn must fire ULTIMATE
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.ULTIMATE && "P_0".equals(e.actorUnitId())));
    }

    @Test
    void stunnedUnitSkipsTurn() {
        HeroTemplate orion = catalog.getHero("MAG_ORION");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto statsA = new HeroStatsDto(5000, 300, 150, 150, 0.0, 1500);
        HeroStatsDto statsB = new HeroStatsDto(5000, 300, 150, 100, 0.0, 1500);

        CombatUnit pUnit = new CombatUnit("P_0", true, 0, orion, 10, false, statsA);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, bram, 10, false, statsB);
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
        assertFalse(stunnedEv.targetStatuses().contains(StatusEffectType.STUN));
        assertTrue(report.totalRounds() <= CombatEngineService.MAX_ROUNDS);
    }

    @Test
    void artifactSkillTriggersOnRoundThree() {
        HeroTemplate aegis = catalog.getHero("SCI_AEGIS");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");

        HeroStatsDto tankyStats = new HeroStatsDto(25000, 300, 300, 100, 0.0, 2000);
        CombatUnit pUnit = new CombatUnit("P_0", true, 0, aegis, 10, false, tankyStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, bram, 10, false, tankyStats);

        var sunBlade = catalog.getArtifact("ART_SUN_BLADE");
        var spec = new CombatEngineService.ArtifactCombatSpec(
                sunBlade.code(), sunBlade.name(), sunBlade.colorHex(), 2, sunBlade
        );

        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto report = combatEngine.simulate(
                1, "1-1", "Artifact Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 99L, spec
        );

        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.ARTIFACT_SKILL && e.round() == 3));
    }

    @Test
    void bramAndSeraphinaUltimatesGrantTeamShield() {
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        HeroTemplate seraphina = catalog.getHero("DIV_SERAPHINA");
        HeroTemplate enemy = catalog.getHero("SCI_AEGIS");

        HeroStatsDto allyStats = new HeroStatsDto(15000, 500, 200, 150, 0.0, 2000);
        HeroStatsDto enemyStats = new HeroStatsDto(25000, 200, 200, 90, 0.0, 2000);

        CombatUnit pBram = new CombatUnit("P_0", true, 0, bram, 10, false, allyStats);
        CombatUnit pSera = new CombatUnit("P_3", true, 3, seraphina, 10, false, allyStats);
        CombatUnit eUnit = new CombatUnit("E_0", false, 0, enemy, 10, false, enemyStats);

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
}
