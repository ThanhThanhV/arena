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

class TalentPhysicalMagicDefenseRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void ironWallReducesPhysicalDamage() {
        long baseline = firstIncomingDamage(false, Map.of(), 71L, 20_000, 1_000_000);
        long reduced = firstIncomingDamage(false, Map.of(TalentCode.IRON_WALL, 4), 71L, 20_000, 1_000_000);

        assertTrue(reduced < baseline * 0.85,
                "IRON_WALL Grade IV must reduce physical damage by approximately 20%");
    }

    @Test
    void magicWardReducesMagicDamage() {
        long baseline = firstIncomingDamage(true, Map.of(), 73L, 20_000, 1_000_000);
        long reduced = firstIncomingDamage(true, Map.of(TalentCode.MAGIC_WARD, 4), 73L, 20_000, 1_000_000);

        assertTrue(reduced < baseline * 0.85,
                "MAGIC_WARD Grade IV must reduce magic damage by approximately 20%");
    }

    @Test
    void divinePardonSometimesHalvesAnIncomingHitAboveFortyPercentMaxHp() {
        int reducedHits = 0;
        for (long seed = 1; seed <= 80; seed++) {
            long baseline = firstIncomingDamage(false, Map.of(), seed, 900_000, 2_000_000);
            long withPardon = firstIncomingDamage(
                    false, Map.of(TalentCode.DIVINE_PARDON, 4), seed, 900_000, 2_000_000
            );
            if (withPardon < baseline) {
                reducedHits++;
            }
        }

        assertTrue(reducedHits > 0,
                "DIVINE_PARDON Grade IV must reduce some incoming hits that exceed 40% of max HP");
    }

    private long firstIncomingDamage(boolean magicAttack,
                                     Map<TalentCode, Integer> defenderTalents,
                                     long seed,
                                     long attackerAtk,
                                     long defenderHp) {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                100_000, attackerAtk, 100, 300,
                0.0, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 100_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(
                defenderHp, 100, 100, 100,
                0.0, 0.0, 1.50, 1.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 100_000
        );

        CombatUnit attacker = new CombatUnit("E_0", false, 0, attackerTemplate, 60, 4, 4, true,
                attackerStats, Map.of(), false, magicAttack);
        CombatUnit defender = new CombatUnit("P_0", true, 0, defenderTemplate, 60, 4, 4, true,
                defenderStats, defenderTalents, false, false);

        BattleReportDto report = combat.simulate(1, "TALENT-DEFENSE", "Talent defense regression",
                "academy_courtyard", List.of(defender), List.of(attacker), NO_AURA, NO_AURA, seed);

        return report.events().stream()
                .filter(event -> "E_0".equals(event.actorUnitId())
                        && "P_0".equals(event.targetUnitId())
                        && event.amount() > 0
                        && (event.type() == BattleEventType.BASIC_ATTACK
                        || event.type() == BattleEventType.ACTIVE_SKILL
                        || event.type() == BattleEventType.ULTIMATE))
                .mapToLong(event -> event.amount())
                .findFirst()
                .orElseThrow(() -> new AssertionError("No incoming damage event found for seed " + seed));
    }
}
