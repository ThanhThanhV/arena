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

class TalentMagicAndUltimateRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void greedRestoresHpForMagicDamageBearer() {
        HeroTemplate attackerTemplate = catalog.getHero("MAG_LYRA");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                100_000, 5_000, 100, 300,
                0.0, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 30_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(500_000, 100, 100, 100, 0.0, 30_000);

        CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, 4, true,
                attackerStats, Map.of(TalentCode.GREED, 4), false, true);
        attacker.applyDamage(50_000L);
        CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, 4, true,
                defenderStats, Map.of(), false, false);

        BattleReportDto report = combat.simulate(1, "TALENT-GREED", "Greed regression",
                "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, 79L);

        assertTrue(report.events().stream().anyMatch(event ->
                        event.type() == BattleEventType.HEAL
                                && TalentCode.GREED.getDisplayName().equals(event.skillName())
                                && event.amount() > 0),
                "GREED must lifesteal from direct magic damage and heal the magic bearer");
    }

    @Test
    void ultimateRecastCanRepeatAnUltimateAtReducedEffect() {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto stats = new HeroStatsDto(500_000, 1_000, 100, 300, 0.0, 30_000);

        int recasts = 0;
        for (long seed = 1; seed <= 30; seed++) {
            CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, true, stats,
                    Map.of(TalentCode.ULT_RECAST, 4));
            CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true, stats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-ULT-RECAST", "Ultimate recast regression",
                    "academy_courtyard", List.of(attacker), List.of(defender), NO_AURA, NO_AURA, seed);

            recasts += (int) report.events().stream()
                    .filter(event -> event.type() == BattleEventType.PASSIVE_TRIGGER
                            && TalentCode.ULT_RECAST.getDisplayName().equals(event.skillName()))
                    .count();
        }

        assertTrue(recasts > 0,
                "ULT_RECAST Grade IV must trigger after an ultimate in a deterministic seed sweep");
    }
}
