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

class TalentPursuitAndHealingRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void comboStrikeAndCritPursuitTriggerAndRespectTwoPursuitsPerTurn() {
        HeroTemplate attackerTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                500_000, 20_000, 100, 300,
                0.95, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 50_000
        );
        HeroStatsDto lowHpStats = new HeroStatsDto(1_000, 100, 100, 100, 0.0, 10_000);
        HeroStatsDto normalStats = new HeroStatsDto(500_000, 100, 100, 100, 0.0, 20_000);

        int comboEvents = 0;
        int critPursuitEvents = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, 4, true,
                    attackerStats, Map.of(
                            TalentCode.COMBO_STRIKE, 4,
                            TalentCode.CRIT_PURSUIT, 4
                    ), false, false);
            CombatUnit lowHpEnemy = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, true,
                    lowHpStats, Map.of());
            CombatUnit normalEnemy = new CombatUnit("E_1", false, 1, defenderTemplate, 60, 4, true,
                    normalStats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-PURSUIT", "Pursuit regression",
                    "academy_courtyard", List.of(attacker), List.of(lowHpEnemy, normalEnemy),
                    NO_AURA, NO_AURA, seed);

            comboEvents += (int) report.events().stream()
                    .filter(event -> TalentCode.COMBO_STRIKE.getDisplayName().equals(event.skillName()))
                    .count();
            critPursuitEvents += (int) report.events().stream()
                    .filter(event -> TalentCode.CRIT_PURSUIT.getDisplayName().equals(event.skillName()))
                    .count();

            Map<Integer, Long> perRound = report.events().stream()
                    .filter(event -> event.type() == BattleEventType.PASSIVE_TRIGGER
                            && ("Truy Kích".equals(event.skillName()) || "Bạo Truy".equals(event.skillName())))
                    .collect(java.util.stream.Collectors.groupingBy(
                            event -> event.round(), java.util.stream.Collectors.counting()));
            assertTrue(perRound.values().stream().allMatch(count -> count <= 2),
                    "Pursuit talents must not exceed two extra attacks in one turn/round");
        }

        assertTrue(comboEvents > 0, "COMBO_STRIKE must trigger after a physical kill");
        assertTrue(critPursuitEvents > 0, "CRIT_PURSUIT must trigger after a physical critical hit");
    }

    @Test
    void shockwaveGradeFourIncreasesMagicDamageByTenPercent() {
        long baseline = firstMagicDamage(Map.of(), 83L);
        long withShockwave = firstMagicDamage(Map.of(TalentCode.SHOCKWAVE, 4), 83L);

        assertTrue(withShockwave > baseline * 1.08,
                "SHOCKWAVE Grade IV must apply its 110% magic damage multiplier");
    }

    @Test
    void sacredMendImprovesHealingReceivedAndHealingBonus() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroStatsDto stats = new HeroStatsDto(100_000, 1_000, 100, 200, 0.0, 20_000);
        CombatUnit bearer = new CombatUnit("P_0", true, 0, hero, 60, 4, true, stats,
                Map.of(TalentCode.SACRED_MEND, 4));

        assertEquals(0.20, bearer.getEffectiveHealBonus(), 0.000001);
        bearer.applyDamage(10_000L);
        assertEquals(1_200L, bearer.heal(1_000L),
                "SACRED_MEND Grade IV must increase healing received by 20%");
    }

    private long firstMagicDamage(Map<TalentCode, Integer> talents, long seed) {
        HeroTemplate attackerTemplate = catalog.getHero("MAG_LYRA");
        HeroTemplate defenderTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto attackerStats = new HeroStatsDto(
                100_000, 10_000, 100, 300,
                0.0, 0.0, 1.50, 2.00, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 30_000
        );
        HeroStatsDto defenderStats = new HeroStatsDto(500_000, 100, 100, 100, 0.0, 30_000);

        CombatUnit attacker = new CombatUnit("P_0", true, 0, attackerTemplate, 60, 4, 4, true,
                attackerStats, talents, false, true);
        CombatUnit defender = new CombatUnit("E_0", false, 0, defenderTemplate, 60, 4, 4, true,
                defenderStats, Map.of(), false, false);

        BattleReportDto report = combat.simulate(1, "TALENT-SHOCKWAVE", "Shockwave regression",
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
                .orElseThrow(() -> new AssertionError("No successful magic damage event found"));
    }
}
