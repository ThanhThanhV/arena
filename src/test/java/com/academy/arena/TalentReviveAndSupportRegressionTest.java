package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class TalentReviveAndSupportRegressionTest {

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combat = new CombatEngineService();

    @Test
    void guardianLifeRevivesAndAppliesEchoDodgeAndDescendAuras() {
        HeroTemplate bearerTemplate = catalog.getHero("CMB_BRAM");
        HeroTemplate allyTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate enemyTemplate = catalog.getHero("CMB_RENGO");
        HeroStatsDto bearerStats = new HeroStatsDto(10_000, 100, 100, 100, 0.0, 10_000);
        HeroStatsDto allyStats = new HeroStatsDto(100_000, 100, 100, 100, 0.0, 20_000);
        HeroStatsDto enemyStats = new HeroStatsDto(100_000, 60_000, 100, 300, 0.0, 30_000);

        int revived = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit bearer = new CombatUnit("P_0", true, 0, bearerTemplate, 60, 4, true, bearerStats,
                    Map.of(
                            TalentCode.GUARDIAN_LIFE, 4,
                            TalentCode.ECHO_DODGE, 4,
                            TalentCode.DESCEND, 4
                    ));
            bearer.applyDamage(9_000L);
            CombatUnit ally = new CombatUnit("P_1", true, 1, allyTemplate, 60, 4, true, allyStats, Map.of());
            CombatUnit enemy = new CombatUnit("E_0", false, 0, enemyTemplate, 60, 4, true, enemyStats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-GUARDIAN", "Guardian Life regression",
                    "academy_courtyard", List.of(bearer, ally), List.of(enemy), NO_AURA, NO_AURA, seed);

            boolean guardianRevive = report.events().stream().anyMatch(event ->
                    event.type() == BattleEventType.HEAL
                            && TalentCode.GUARDIAN_LIFE.getDisplayName().equals(event.skillName()));
            if (guardianRevive) {
                revived++;
                assertTrue(hasTalentEvent(report, TalentCode.ECHO_DODGE),
                        "ECHO_DODGE must activate after GUARDIAN_LIFE revives the bearer");
                assertTrue(hasTalentEvent(report, TalentCode.DESCEND),
                        "DESCEND must activate after GUARDIAN_LIFE revives the bearer");
            }
        }

        assertTrue(revived > 0, "GUARDIAN_LIFE Grade IV must revive in the deterministic seed sweep");
    }

    @Test
    void gloryDeathTriggerBuffsSurvivingAllies() {
        HeroTemplate bearerTemplate = catalog.getHero("CMB_BRAM");
        HeroTemplate allyTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate enemyTemplate = catalog.getHero("CMB_RENGO");
        HeroStatsDto bearerStats = new HeroStatsDto(10_000, 100, 100, 100, 0.0, 10_000);
        HeroStatsDto allyStats = new HeroStatsDto(100_000, 100, 100, 100, 0.0, 20_000);
        HeroStatsDto enemyStats = new HeroStatsDto(100_000, 60_000, 100, 300, 0.0, 30_000);

        int gloryBuffs = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit bearer = new CombatUnit("P_0", true, 0, bearerTemplate, 60, 4, true, bearerStats,
                    Map.of(TalentCode.GLORY, 4));
            bearer.applyDamage(9_000L);
            CombatUnit ally = new CombatUnit("P_1", true, 1, allyTemplate, 60, 4, true, allyStats, Map.of());
            CombatUnit enemy = new CombatUnit("E_0", false, 0, enemyTemplate, 60, 4, true, enemyStats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-GLORY", "Glory regression",
                    "academy_courtyard", List.of(bearer, ally), List.of(enemy), NO_AURA, NO_AURA, seed);

            if (report.events().stream().anyMatch(event ->
                    TalentCode.GLORY.getDisplayName().equals(event.skillName())
                            && "P_1".equals(event.targetUnitId())
                            && event.appliedStatus() == StatusEffectType.ATK_UP)) {
                gloryBuffs++;
            }
        }

        assertTrue(gloryBuffs > 0,
                "GLORY Grade IV must grant ATK_UP to a living teammate when its bearer dies");
    }

    @Test
    void clearHeartCleansesAnAllyAfterAnActiveHealingSkill() {
        HeroTemplate healerTemplate = catalog.getHero("SCI_NOVA");
        HeroTemplate allyTemplate = catalog.getHero("CMB_RENGO");
        HeroTemplate enemyTemplate = catalog.getHero("CMB_BRAM");
        HeroStatsDto healerStats = new HeroStatsDto(100_000, 1_000, 100, 300, 0.0, 30_000);
        HeroStatsDto allyStats = new HeroStatsDto(100_000, 100, 100, 100, 0.0, 20_000);
        HeroStatsDto enemyStats = new HeroStatsDto(100_000, 100, 100, 100, 0.0, 20_000);

        int cleansed = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit healer = new CombatUnit("P_0", true, 0, healerTemplate, 60, 4, true, healerStats,
                    Map.of(TalentCode.CLEAR_HEART, 4));
            CombatUnit injuredOne = new CombatUnit("P_1", true, 1, allyTemplate, 60, 4, true, allyStats, Map.of());
            injuredOne.applyDamage(20_000L);
            CombatUnit injuredTwo = new CombatUnit("P_2", true, 2, allyTemplate, 60, 4, true, allyStats, Map.of());
            injuredTwo.applyDamage(15_000L);
            CombatUnit debuffedAlly = new CombatUnit("P_3", true, 3, allyTemplate, 60, 4, true, allyStats, Map.of());
            debuffedAlly.applyStatus(StatusEffectType.ATK_DOWN, 3, 0.20);
            CombatUnit enemy = new CombatUnit("E_0", false, 0, enemyTemplate, 60, 4, true, enemyStats, Map.of());

            BattleReportDto report = combat.simulate(1, "TALENT-CLEAR-HEART", "Clear Heart regression",
                    "academy_courtyard", List.of(healer, injuredOne, injuredTwo, debuffedAlly),
                    List.of(enemy), NO_AURA, NO_AURA, seed);

            boolean cleared = report.events().stream().anyMatch(event ->
                    TalentCode.CLEAR_HEART.getDisplayName().equals(event.skillName())
                            && "P_3".equals(event.targetUnitId())
                            && (event.targetStatuses() == null || !event.targetStatuses().contains(StatusEffectType.ATK_DOWN)));
            if (cleared) cleansed++;
        }

        assertTrue(cleansed > 0,
                "CLEAR_HEART Grade IV must cleanse a debuffed teammate after an active healing skill");
    }

    private static boolean hasTalentEvent(BattleReportDto report, TalentCode code) {
        return report.events().stream().anyMatch(event -> code.getDisplayName().equals(event.skillName()));
    }
}
