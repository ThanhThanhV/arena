package com.academy.arena;

import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.StatCalculatorService;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Test-only regression coverage for the 48 talent catalog and unconditional
 * talent/sigil stat integration. This class deliberately does not modify or
 * mock production behavior.
 */
class Talent48CatalogAndStatRegressionTest {

    private final StatCalculatorService calculator = new StatCalculatorService();

    @Test
    void catalogContainsExactly48UniqueChipsWithFourGradesAndDescriptions() {
        TalentCode[] codes = TalentCode.values();

        assertEquals(48, codes.length, "The merged catalog must contain exactly 48 talents");
        assertEquals(48, Arrays.stream(codes)
                .map(TalentCode::getOriginalChipId)
                .collect(Collectors.toSet()).size(), "Every talent must map to a unique original chip ID");

        for (TalentCode code : codes) {
            assertNotNull(code.getDisplayName(), code.name());
            assertFalse(code.getDisplayName().isBlank(), code.name());
            assertNotNull(code.getCategory(), code.name());
            assertNotNull(code.getSummary(), code.name());
            assertFalse(code.getSummary().isBlank(), code.name());
            assertEquals(4, code.getGradeDescriptions().size(), code.name());

            for (int grade = 1; grade <= TalentCode.MAX_GRADE; grade++) {
                assertNotNull(code.getDescription(grade), code.name() + " grade " + grade);
                assertFalse(code.getDescription(grade).isBlank(), code.name() + " grade " + grade);
                assertTrue(Double.isFinite(code.getPrimaryValue(grade)), code.name() + " primary grade " + grade);
                assertTrue(Double.isFinite(code.getSecondaryValue(grade)), code.name() + " secondary grade " + grade);
                assertTrue(Double.isFinite(code.getTertiaryValue(grade)), code.name() + " tertiary grade " + grade);
            }
        }
    }

    @Test
    void sigilPoolExcludesEveryExclusiveTalentAndContainsAllOtherTalents() {
        Set<TalentCode> pool = Set.of(TalentCode.sigilPool());

        assertEquals(TalentCode.values().length - 4, pool.size(),
                "The original catalog defines four exclusive talents");
        for (TalentCode code : TalentCode.values()) {
            assertEquals(!code.isExclusive(), pool.contains(code), code.name());
        }
    }

    @Test
    void gradeLookupClampsBelowOneAndAboveMaximum() {
        for (TalentCode code : TalentCode.values()) {
            assertEquals(code.getPrimaryValue(1), code.getPrimaryValue(0), code.name());
            assertEquals(code.getPrimaryValue(4), code.getPrimaryValue(5), code.name());
            assertEquals(code.getDescription(1), code.getDescription(-10), code.name());
            assertEquals(code.getDescription(4), code.getDescription(99), code.name());
        }
    }

    @Test
    void talentAndSigilSkillsMergeByHighestGradeAndApplyRefineBonusOnlyAtLevelThree() {
        TalentItemInstance talentGradeOne = talent(TalentCode.SWIFT_WIND, 1);
        TalentItemInstance talentGradeFour = talent(TalentCode.SWIFT_WIND, 4);
        TalentItemInstance invalidLowGrade = talent(TalentCode.TENACITY, 0);
        TalentItemInstance invalidHighGrade = talent(TalentCode.IRON_WILL, 99);

        SigilInstance refined = new SigilInstance();
        refined.setSkill1Code(TalentCode.SWIFT_WIND);
        refined.setSkill1Grade(2);
        refined.setSkill2Code(TalentCode.SLUGGISH);
        refined.setSkill2Grade(3);
        refined.setRefineLevel(3);

        SigilInstance unrefined = new SigilInstance();
        unrefined.setSkill1Code(TalentCode.SLUGGISH);
        unrefined.setSkill1Grade(4);
        unrefined.setRefineLevel(2);

        Map<TalentCode, Integer> merged = StatCalculatorService.mergeTalentAndSigilSkills(
                List.of(talentGradeOne, talentGradeFour, invalidLowGrade, invalidHighGrade),
                Arrays.asList(refined, unrefined, null)
        );

        assertEquals(4, merged.get(TalentCode.SWIFT_WIND),
                "Duplicate talent/sigil skills must keep the highest grade");
        assertEquals(4, merged.get(TalentCode.SLUGGISH),
                "Refine +1 must cap at grade IV and cannot be downgraded by another sigil");
        assertEquals(1, merged.get(TalentCode.TENACITY), "Grades below I must clamp to I");
        assertEquals(4, merged.get(TalentCode.IRON_WILL), "Grades above IV must clamp to IV");
    }

    @Test
    void everyUnconditionalStatTalentChangesItsExpectedStatAtGradeFour() {
        HeroStatsDto base = new HeroStatsDto(
                10_000, 1_000, 500, 200,
                0.10, 0.05, 1.50, 1.00, 0.10, 0.00,
                0.00, 0.00, 0.00, 0.05, 0.00, 0.00, 100_000
        );

        for (TalentCode code : List.of(
                TalentCode.SWIFT_WIND,
                TalentCode.SLUGGISH,
                TalentCode.TENACITY,
                TalentCode.FURY_CRIT,
                TalentCode.BRUTAL_CRIT,
                TalentCode.ARMOR_PIERCE,
                TalentCode.EAGLE_EYE,
                TalentCode.CRIT_WARD,
                TalentCode.PHANTOM_STEP,
                TalentCode.IRON_WILL,
                TalentCode.CONTROL_HIT,
                TalentCode.SACRED_MEND,
                TalentCode.DIVINE_PARDON,
                TalentCode.SOUL_BANISH,
                TalentCode.DAMAGE_AMP,
                TalentCode.ARCANE_POWER
        )) {
            HeroStatsDto actual = StatCalculatorService.applyInBattleTalents(
                    calculator.applyTalentsAndSigils(base, List.of(talent(code, 4)), List.of()), Map.of(code, 4), false);

            switch (code) {
                case SWIFT_WIND -> assertEquals(282, actual.spd(), code.name());
                case SLUGGISH -> {
                    assertEquals(11_500, actual.hp(), code.name());
                    assertEquals(180, actual.spd(), code.name());
                }
                case TENACITY -> assertEquals(10_800, actual.hp(), code.name());
                case FURY_CRIT -> assertEquals(0.33, actual.critRate(), 0.000001, code.name());
                case BRUTAL_CRIT -> assertEquals(1.90, actual.critDamage(), 0.000001, code.name());
                case ARMOR_PIERCE -> assertEquals(0.40, actual.armorPierce(), 0.000001, code.name());
                case EAGLE_EYE -> assertEquals(1.18, actual.accuracy(), 0.000001, code.name());
                case CRIT_WARD -> assertEquals(0.29, actual.critResist(), 0.000001, code.name());
                case PHANTOM_STEP -> assertEquals(0.28, actual.dodge(), 0.000001, code.name());
                case IRON_WILL -> assertEquals(0.33, actual.effectResist(), 0.000001, code.name());
                case CONTROL_HIT -> assertEquals(0.21, actual.effectHit(), 0.000001, code.name());
                case SACRED_MEND -> assertEquals(0.20, actual.healBonus(), 0.000001, code.name());
                case DIVINE_PARDON -> assertEquals(1_040, actual.atk(), code.name());
                case SOUL_BANISH -> assertEquals(1_060, actual.atk(), code.name());
                case DAMAGE_AMP, ARCANE_POWER -> assertEquals(1_420, actual.atk(), code.name());
                default -> fail("Unexpected stat talent in this regression matrix: " + code);
            }
        }
    }

    @Test
    void allFourGradesApplyTheirExpectedUnconditionalStatModifiers() {
        HeroStatsDto base = new HeroStatsDto(
                10_000, 1_000, 500, 200,
                0.10, 0.05, 1.50, 1.00, 0.10, 0.00,
                0.00, 0.00, 0.00, 0.05, 0.00, 0.00, 100_000
        );

        for (int grade = 1; grade <= TalentCode.MAX_GRADE; grade++) {
            for (TalentCode code : List.of(
                    TalentCode.SWIFT_WIND, TalentCode.SLUGGISH, TalentCode.TENACITY,
                    TalentCode.FURY_CRIT, TalentCode.BRUTAL_CRIT, TalentCode.ARMOR_PIERCE,
                    TalentCode.EAGLE_EYE, TalentCode.CRIT_WARD, TalentCode.PHANTOM_STEP,
                    TalentCode.IRON_WILL, TalentCode.CONTROL_HIT, TalentCode.SACRED_MEND,
                    TalentCode.DIVINE_PARDON, TalentCode.SOUL_BANISH,
                    TalentCode.DAMAGE_AMP, TalentCode.ARCANE_POWER
            )) {
                HeroStatsDto actual = StatCalculatorService.applyInBattleTalents(
                    calculator.applyTalentsAndSigils(base, List.of(talent(code, grade)), List.of()), Map.of(code, grade), false);
                double primary = code.getPrimaryValue(grade);
                double secondary = code.getSecondaryValue(grade);

                switch (code) {
                    case SWIFT_WIND -> assertEquals(
                            Math.round(base.spd() * (1.0 + primary)) + Math.round(secondary),
                            actual.spd(), code + " grade " + grade);
                    case SLUGGISH -> {
                        assertEquals(Math.round(base.hp() * (1.0 + primary)), actual.hp(), code + " grade " + grade);
                        assertEquals(Math.round(base.spd() * (1.0 - secondary)), actual.spd(), code + " grade " + grade);
                    }
                    case TENACITY -> assertEquals(
                            Math.round(base.hp() * (1.0 + primary)), actual.hp(), code + " grade " + grade);
                    case FURY_CRIT -> assertEquals(
                            Math.min(0.95, base.critRate() + primary), actual.critRate(), 0.000001, code + " grade " + grade);
                    case BRUTAL_CRIT -> assertEquals(
                            Math.min(3.40, base.critDamage() + primary), actual.critDamage(), 0.000001, code + " grade " + grade);
                    case ARMOR_PIERCE -> assertEquals(
                            Math.min(0.75, base.armorPierce() + primary), actual.armorPierce(), 0.000001, code + " grade " + grade);
                    case EAGLE_EYE -> assertEquals(
                            Math.min(1.80, base.accuracy() + primary), actual.accuracy(), 0.000001, code + " grade " + grade);
                    case CRIT_WARD -> assertEquals(
                            Math.min(0.60, base.critResist() + primary), actual.critResist(), 0.000001, code + " grade " + grade);
                    case PHANTOM_STEP -> assertEquals(
                            Math.min(0.40, base.dodge() + primary), actual.dodge(), 0.000001, code + " grade " + grade);
                    case IRON_WILL -> assertEquals(
                            Math.min(0.85, base.effectResist() + primary), actual.effectResist(), 0.000001, code + " grade " + grade);
                    case CONTROL_HIT -> assertEquals(
                            Math.min(0.95, base.effectHit() + primary), actual.effectHit(), 0.000001, code + " grade " + grade);
                    case SACRED_MEND -> assertEquals(
                            Math.min(1.00, base.healBonus() + primary), actual.healBonus(), 0.000001, code + " grade " + grade);
                    case DIVINE_PARDON -> assertEquals(
                            Math.round(base.atk() * (1.0 + primary)), actual.atk(), code + " grade " + grade);
                    case SOUL_BANISH -> assertEquals(
                            Math.round(base.atk() * (1.0 + secondary)), actual.atk(), code + " grade " + grade);
                    case DAMAGE_AMP, ARCANE_POWER -> assertEquals(
                            base.atk() + Math.round(secondary), actual.atk(), code + " grade " + grade);
                    default -> fail("Unexpected stat talent: " + code);
                }
            }
        }
    }

    @Test
    void duplicateTalentAndSigilSkillIsAppliedOnlyOnceAtTheHighestGrade() {
        HeroStatsDto base = new HeroStatsDto(
                10_000, 1_000, 500, 200,
                0.10, 0.05, 1.50, 1.00, 0.10, 0.00,
                0.00, 0.00, 0.00, 0.05, 0.00, 0.00, 100_000
        );

        SigilInstance sigil = new SigilInstance();
        sigil.setSkill1Code(TalentCode.FURY_CRIT);
        sigil.setSkill1Grade(2);
        sigil.setSkill2Code(TalentCode.FURY_CRIT);
        sigil.setSkill2Grade(3);

        HeroStatsDto actual = calculator.applyTalentsAndSigils(
                base, List.of(talent(TalentCode.FURY_CRIT, 4)), List.of(sigil)
        );

        assertEquals(0.33, actual.critRate(), 0.000001,
                "FURY_CRIT Grade IV from talent and lower grades from sigil must not stack");
    }

    private static TalentItemInstance talent(TalentCode code, int grade) {
        TalentItemInstance item = new TalentItemInstance();
        item.setTalentCode(code);
        item.setGrade(grade);
        return item;
    }
}
