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

/**
 * Regression checks for conditional damage multipliers of the talent system.
 */
class TalentConditionalDamageRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void suppressIncreasesDamageAgainstRegenerationOrHealingTalents() {
        long baseline = firstDamage(Map.of(), Map.of(), 41L);
        long withSuppress = firstDamage(
                Map.of(TalentCode.SUPPRESS, 4),
                Map.of(TalentCode.SACRED_MEND, 4),
                41L
        );

        assertTrue(withSuppress > baseline * 1.25,
                "SUPPRESS Grade IV should add its conditional 30% damage against SACRED_MEND");
    }

    @Test
    void eagleEyeIncreasesDamageAgainstDodgeTalents() {
        long baseline = firstDamage(Map.of(), Map.of(TalentCode.PHANTOM_STEP, 4), 43L);
        long withEagleEye = firstDamage(
                Map.of(TalentCode.EAGLE_EYE, 4),
                Map.of(TalentCode.PHANTOM_STEP, 4),
                43L
        );

        assertTrue(withEagleEye > baseline * 1.15,
                "EAGLE_EYE Grade IV should add its conditional 20% damage against PHANTOM_STEP");
    }

    @Test
    void divineBodyReducesDamageFromRecastOrCriticalTalentBearers() {
        long baseline = firstDamage(Map.of(TalentCode.ULT_RECAST, 4), Map.of(), 47L);
        long withDivineBody = firstDamage(
                Map.of(TalentCode.ULT_RECAST, 4),
                Map.of(TalentCode.DIVINE_BODY, 4),
                47L
        );

        assertTrue(withDivineBody < baseline * 0.85,
                "DIVINE_BODY Grade IV should reduce damage from a ULT_RECAST bearer");
    }

    @Test
    void phantomStepSecondaryValueReducesDamageFromPhysicalOrMagicAmpBearer() {
        long baseline = firstDamage(Map.of(TalentCode.DAMAGE_AMP, 4), Map.of(), 53L);
        long withPhantomStep = firstDamage(
                Map.of(TalentCode.DAMAGE_AMP, 4),
                Map.of(TalentCode.PHANTOM_STEP, 4),
                53L
        );

        assertTrue(withPhantomStep < baseline * 0.85,
                "PHANTOM_STEP Grade IV secondary value should reduce damage from DAMAGE_AMP bearer");
    }

    @Test
    void soulBanishIncreasesDamageAgainstHolySpiritTargets() {
        long baseline = firstDamage(Map.of(TalentCode.SOUL_BANISH, 4), Map.of(), 61L);
        long againstHolySpirit = firstDamage(
                Map.of(TalentCode.SOUL_BANISH, 4),
                Map.of(TalentCode.HOLY_SPIRIT, 4),
                61L
        );

        assertTrue(againstHolySpirit > baseline * 1.30,
                "SOUL_BANISH Grade IV should add its conditional 36% damage against HOLY_SPIRIT");
    }

    @Test
    void soulSeverIncreasesDamageAgainstResurrectionTargets() {
        long baseline = firstDamage(Map.of(TalentCode.SOUL_SEVER, 4), Map.of(), 67L);
        long againstResurrection = firstDamage(
                Map.of(TalentCode.SOUL_SEVER, 4),
                Map.of(TalentCode.RESURRECTION, 4),
                67L
        );

        assertTrue(againstResurrection > baseline * 1.15,
                "SOUL_SEVER Grade IV should add its conditional 21% damage against RESURRECTION");
    }

    private long firstDamage(Map<TalentCode, Integer> attackerTalents,
                             Map<TalentCode, Integer> defenderTalents,
                             long seed) {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                500_000, 20_000, 100, 300,
                0.0, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 100_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(
                1_000_000, 100, 100, 100,
                0.0, 0.0, 1.50, 1.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 100_000
        );

        CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, true,
                attackerStats, attackerTalents);
        CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true,
                defenderStats, defenderTalents);

        BattleReportDto report = combat.simulate(1, "TALENT-DAMAGE", "Talent damage regression",
                "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, seed);

        return report.events().stream()
                .filter(event -> "P_0".equals(event.actorUnitId())
                        && "E_0".equals(event.targetUnitId())
                        && event.amount() > 0
                        && (event.type() == BattleEventType.BASIC_ATTACK
                        || event.type() == BattleEventType.ACTIVE_SKILL
                        || event.type() == BattleEventType.ULTIMATE))
                .mapToLong(event -> event.amount())
                .findFirst()
                .orElseThrow(() -> new AssertionError("No successful attacker damage event found for seed " + seed));
    }
}
