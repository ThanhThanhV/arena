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

import static org.junit.jupiter.api.Assertions.*;

/**
 * Deterministic-seed integration regressions for conditional talent triggers.
 * Production combat code is exercised as-is; this class is test-only.
 */
class TalentConditionalCombatRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void battleStartTalentsCreateTeamShieldAndApplyCorrectDamageAura() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroTemplate enemy = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(100_000, 1_000, 200, 220, 0.0, 30_000);

        CombatUnit bearer = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                Map.of(
                        TalentCode.AEGIS_WARD, 4,
                        TalentCode.START_GUARD, 4,
                        TalentCode.VALOR, 4,
                        TalentCode.SOUL_FOCUS, 4
                ));
        CombatUnit foe = new CombatUnit("E_0", false, 0, enemy, 60, 4, true, stats, Map.of());

        BattleReportDto report = combat.simulate(1, "TALENT-START", "Talent start regression",
                "academy_courtyard", List.of(bearer), List.of(foe), NO_AURA, NO_AURA, 17L);

        assertTrue(hasTalentEvent(report, TalentCode.AEGIS_WARD),
                "AEGIS_WARD must create its team shield at battle start");
        assertTrue(hasTalentEvent(report, TalentCode.START_GUARD),
                "START_GUARD must activate its opening damage-reduction aura");
        TalentCode expectedDamageAura = bearer.isMagicDamage() ? TalentCode.SOUL_FOCUS : TalentCode.VALOR;
        assertTrue(hasTalentEvent(report, expectedDamageAura),
                "Only the matching physical/magic opening damage aura should activate");
    }

    @Test
    void regenerationHealsTheBearerAtTheStartOfItsTurn() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroTemplate enemy = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(100_000, 100, 100, 220, 0.0, 30_000);

        CombatUnit bearer = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                Map.of(TalentCode.REGENERATION, 4));
        bearer.applyDamage(5_000L);
        CombatUnit foe = new CombatUnit("E_0", false, 0, enemy, 60, 4, true, stats, Map.of());

        BattleReportDto report = combat.simulate(1, "TALENT-REGEN", "Regeneration regression",
                "academy_courtyard", List.of(bearer), List.of(foe), NO_AURA, NO_AURA, 23L);

        assertTrue(report.events().stream().anyMatch(event ->
                        event.type() == BattleEventType.HEAL
                                && TalentCode.REGENERATION.getDisplayName().equals(event.skillName())
                                && event.amount() > 0),
                "REGENERATION Grade IV must emit an actual healing event when the bearer is injured");
    }

    @Test
    void thornsReflectCanReturnDirectDamageToTheAttacker() {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(100_000, 800, 200, 180, 0.0, 30_000);

        int reflectedBattles = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, true, stats, Map.of());
            CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true, stats,
                    Map.of(TalentCode.THORNS_REFLECT, 4));

            BattleReportDto report = combat.simulate(1, "TALENT-THORNS", "Thorns regression",
                    "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, seed);

            if (report.events().stream().anyMatch(event ->
                    TalentCode.THORNS_REFLECT.getDisplayName().equals(event.skillName()))) {
                reflectedBattles++;
            }
        }

        assertTrue(reflectedBattles > 0,
                "THORNS_REFLECT Grade IV must trigger in a deterministic seed sweep");
    }

    @Test
    void purifyMindCanRemoveDebuffsAtTheStartOfTurn() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroTemplate enemy = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(100_000, 100, 100, 220, 0.0, 30_000);

        int purifiedBattles = 0;
        for (long seed = 1; seed <= 30; seed++) {
            CombatUnit bearer = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                    Map.of(TalentCode.PURIFY_MIND, 4));
            bearer.applyStatus(StatusEffectType.ATK_DOWN, 3, 0.20);
            CombatUnit foe = new CombatUnit("E_0", false, 0, enemy, 60, 4, true, stats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-PURIFY", "Purify regression",
                    "academy_courtyard", List.of(bearer), List.of(foe), NO_AURA, NO_AURA, seed);

            if (report.events().stream().anyMatch(event ->
                    TalentCode.PURIFY_MIND.getDisplayName().equals(event.skillName()))) {
                purifiedBattles++;
            }
        }

        assertTrue(purifiedBattles > 0,
                "PURIFY_MIND Grade IV must cleanse an existing debuff in a deterministic seed sweep");
    }

    private static boolean hasTalentEvent(BattleReportDto report, TalentCode code) {
        return report.events().stream().anyMatch(event -> code.getDisplayName().equals(event.skillName()));
    }
}
