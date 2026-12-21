package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class TalentCriticalRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void furyCritIncreasesCriticalFrequency() {
        int baselineCrits = 0;
        int talentCrits = 0;
        for (long seed = 1; seed <= 40; seed++) {
            baselineCrits += criticalHitCount(Map.of(), Map.of(), seed, 0.20);
            talentCrits += criticalHitCount(Map.of(TalentCode.FURY_CRIT, 4), Map.of(), seed, 0.20);
        }

        assertTrue(talentCrits > baselineCrits,
                "FURY_CRIT Grade IV must increase critical-hit frequency");
    }

    @Test
    void brutalCritIncreasesDamageOfCriticalHits() {
        boolean verified = false;
        for (long seed = 1; seed <= 20 && !verified; seed++) {
            long baseline = firstCriticalDamage(Map.of(), seed, 0.95);
            long withBrutalCrit = firstCriticalDamage(Map.of(TalentCode.BRUTAL_CRIT, 4), seed, 0.95);
            if (baseline > 0 && withBrutalCrit > 0) {
                assertTrue(withBrutalCrit > baseline * 1.20,
                        "BRUTAL_CRIT Grade IV must increase critical damage from 150% to 190%");
                verified = true;
            }
        }
        assertTrue(verified, "Expected at least one critical hit in the deterministic seed sweep");
    }

    @Test
    void critWardReducesCriticalFrequencyReceived() {
        int baselineCrits = 0;
        int wardedCrits = 0;
        for (long seed = 1; seed <= 40; seed++) {
            baselineCrits += criticalHitCount(Map.of(), Map.of(), seed, 0.95);
            wardedCrits += criticalHitCount(Map.of(), Map.of(TalentCode.CRIT_WARD, 4), seed, 0.95);
        }

        assertTrue(wardedCrits < baselineCrits,
                "CRIT_WARD Grade IV must reduce critical-hit frequency received");
    }

    private int criticalHitCount(Map<TalentCode, Integer> attackerTalents,
                                 Map<TalentCode, Integer> defenderTalents,
                                 long seed,
                                 double attackerCritRate) {
        BattleReportDto report = simulate(attackerTalents, defenderTalents, seed, attackerCritRate);
        return (int) report.events().stream()
                .filter(event -> isAttackerDamage(event) && event.crit())
                .count();
    }

    private long firstCriticalDamage(Map<TalentCode, Integer> attackerTalents, long seed, double attackerCritRate) {
        BattleReportDto report = simulate(attackerTalents, Map.of(), seed, attackerCritRate);
        return report.events().stream()
                .filter(event -> isAttackerDamage(event) && event.crit() && event.amount() > 0)
                .mapToLong(event -> event.amount())
                .findFirst()
                .orElse(0L);
    }

    private BattleReportDto simulate(Map<TalentCode, Integer> attackerTalents,
                                     Map<TalentCode, Integer> defenderTalents,
                                     long seed,
                                     double attackerCritRate) {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                1_000_000, 1_000, 100, 300,
                attackerCritRate, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 50_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(
                1_000_000, 100, 100, 100,
                0.0, 0.0, 1.50, 1.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 50_000
        );

        CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, true,
                attackerStats, attackerTalents);
        CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true,
                defenderStats, defenderTalents);

        return combat.simulate(1, "TALENT-CRIT", "Critical talent regression",
                "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, seed);
    }

    private static boolean isAttackerDamage(com.academy.arena.dto.BattleEventDto event) {
        return "P_0".equals(event.actorUnitId())
                && "E_0".equals(event.targetUnitId())
                && event.amount() > 0
                && (event.type() == BattleEventType.BASIC_ATTACK
                || event.type() == BattleEventType.ACTIVE_SKILL
                || event.type() == BattleEventType.ULTIMATE);
    }
}
