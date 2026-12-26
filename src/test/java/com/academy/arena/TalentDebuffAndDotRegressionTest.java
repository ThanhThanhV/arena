package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

class TalentDebuffAndDotRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void battleWillDamageBonusScalesWithPercentageOfHpLost() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroStatsDto stats = new HeroStatsDto(100_000, 1_000, 100, 200, 0.0, 20_000);
        CombatUnit unit = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                Map.of(TalentCode.BATTLE_WILL, 4));

        assertEquals(0.0, unit.getEffectiveDamageBonus(), 0.000001,
                "BATTLE_WILL must add no damage while HP is full");
        unit.applyDamage(50_000L);
        assertEquals(0.175, unit.getEffectiveDamageBonus(), 0.000001,
                "At 50% HP lost, Grade IV BATTLE_WILL adds 17.5% damage");
    }

    @Test
    void tenacityAndOddGuardReduceTheActualDotTick() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroTemplate enemy = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(100_000, 100, 100, 220, 0.0, 20_000);

        CombatUnit bearer = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                Map.of(TalentCode.TENACITY, 4, TalentCode.ODD_GUARD, 4));
        bearer.applyStatus(StatusEffectType.BURN, 2, 10_000.0);
        CombatUnit foe = new CombatUnit("E_0", false, 0, enemy, 60, 4, true, stats, Map.of());

        BattleReportDto report = combat.simulate(1, "TALENT-DOT", "Talent DoT regression",
                "academy_courtyard", List.of(bearer), List.of(foe), NO_AURA, NO_AURA, 59L);

        long tickDamage = report.events().stream()
                .filter(event -> event.type() == BattleEventType.DOT_TICK
                        && "P_0".equals(event.targetUnitId())
                        && StatusEffectType.BURN.getDisplayName().equals(event.skillName()))
                .mapToLong(event -> event.amount())
                .findFirst()
                .orElseThrow(() -> new AssertionError("Expected a BURN DOT_TICK for P_0"));

        assertEquals(5_217L, tickDamage,
                "10,000 BURN × (1 - 20% TENACITY) × 1500/2300 ODD_GUARD must equal 5,217");
    }

    @Test
    void onHitDebuffTalentsCanApplyTheirExpectedEffects() {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                500_000, 300_000, 100, 300,
                0.0, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.95, 0.0, 0.0, 0.0, 100_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(
                1_000_000, 100, 100, 100,
                0.0, 0.0, 1.50, 1.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 100_000
        );
        Map<TalentCode, Integer> talents = Map.of(
                TalentCode.SHOCK_STUN, 4,
                TalentCode.PROVOKE, 4,
                TalentCode.SLOW_STRIKE, 4,
                TalentCode.HEAL_CURSE, 4,
                TalentCode.DISPEL_STRIKE, 4
        );

        Set<String> observed = new java.util.HashSet<>();
        for (long seed = 1; seed <= 60; seed++) {
            CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, true,
                    attackerStats, talents);
            CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true,
                    defenderStats, Map.of());
            defender.applyStatus(StatusEffectType.ATK_UP, 3, 0.30);

            BattleReportDto report = combat.simulate(1, "TALENT-ON-HIT", "On-hit talent regression",
                    "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, seed);
            observed.addAll(report.events().stream()
                    .map(event -> event.skillName())
                    .filter(name -> name != null)
                    .collect(Collectors.toSet()));
        }

        assertTrue(observed.contains(TalentCode.SHOCK_STUN.getDisplayName()),
                "SHOCK_STUN must trigger when damage exceeds its target-HP threshold");
        assertTrue(observed.contains(TalentCode.PROVOKE.getDisplayName()),
                "PROVOKE must apply its forced-target debuff");
        assertTrue(observed.contains(TalentCode.SLOW_STRIKE.getDisplayName()),
                "SLOW_STRIKE must apply SPD_DOWN");
        assertTrue(observed.contains(TalentCode.HEAL_CURSE.getDisplayName()),
                "HEAL_CURSE must apply HEAL_REDUCE");
        assertTrue(observed.contains(TalentCode.DISPEL_STRIKE.getDisplayName()),
                "DISPEL_STRIKE must remove a target buff");
    }
}
