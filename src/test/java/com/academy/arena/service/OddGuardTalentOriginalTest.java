package com.academy.arena.service;

import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

@SpringBootTest
@Transactional
class OddGuardTalentOriginalTest {
    @Autowired private PlayerBootstrapService bootstrap;
    @Autowired private OriginalHeroInstanceRepository heroes;
    @Autowired private OriginalHeroExpansionStateRepository expansions;
    @Autowired private TalentItemRepository chips;
    @Autowired private SigilRepository sigils;
    @Autowired private CombatTeamBuilderService teams;
    @Autowired private CombatEngineService engine;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrap.getOrCreateDefaultPlayer();
    }

    private OriginalHeroInstance hero(long originalId, int stars) {
        var hero = new OriginalHeroInstance();
        hero.setPlayerId(player.getId());
        hero.setOriginalHeroId(originalId);
        hero.setStars(stars);
        hero.setLevel(200);
        return heroes.saveAndFlush(hero);
    }

    private CombatUnit build(OriginalHeroInstance hero) {
        return teams.buildOriginalTeamForSlotIds(player, List.of(hero.getId())).units().getFirst();
    }

    private void equipChip(OriginalHeroInstance hero, int grade) {
        var chip = new TalentItemInstance();
        chip.setPlayerId(player.getId());
        chip.setTalentCode(TalentCode.ODD_GUARD);
        chip.setGrade(grade);
        chip.setEquippedOriginalHeroInstanceId(hero.getId());
        chip.setEquippedSlotIndex(0);
        chips.saveAndFlush(chip);
    }

    @Test
    void chipIVSurvivesDefenseCopy() {
        var hero = hero(11512L, 13);
        equipChip(hero, 4);
        var unit = build(hero);
        assertEquals(800, unit.getAbnormalGuard());
        assertEquals(1500.0 / 2300, unit.getAbnormalTakenMultiplier(), 1e-9);
        assertEquals(800, unit.asEnemyCopy().getAbnormalGuard());
    }

    @ParameterizedTest
    @CsvSource({"0, 2, 400", "1, 3, 600"})
    void highestGradeWins(int chipGrade, int sigilGrade, int expected) {
        var hero = hero(11512L, 13);
        if (chipGrade > 0) equipChip(hero, chipGrade);
        var sigil = new SigilInstance();
        sigil.setPlayerId(player.getId());
        sigil.setSigilType(SigilType.ATTACK);
        sigil.setGrade(SigilGrade.GOLD);
        sigil.setSkill1Code(TalentCode.ODD_GUARD);
        sigil.setSkill1Grade(sigilGrade);
        sigil.setEquippedOriginalHeroInstanceId(hero.getId());
        sigil.setEquippedSlotIndex(0);
        sigils.saveAndFlush(sigil);
        assertEquals(expected, build(hero).getAbnormalGuard());
    }

    @ParameterizedTest
    // Thể Hoàn Hảo isolates the aid bonus. Vạn Giải adds another 200 at 23 stars.
    @CsvSource({"5, 1, 30332, 200", "19, 2, 30332, 280", "19, 2, 30112, 480"})
    void fallenAngelCountsOnce(int node, int level, int shape, int expected) {
        var hero = hero(61503L, 23);
        hero.setSelectedLiberationShapeId(shape);
        var state = new OriginalHeroExpansionState(player.getId(), hero.getId());
        state.setAidStarId(node);
        state.setAidSkillsJson("{\"" + node + "\":1}");
        expansions.saveAndFlush(state);
        var unit = build(hero);
        assertEquals(level, unit.aidLevel(1418));
        assertEquals(expected, unit.getInitialStats().extra().abnormalGuard());
        assertEquals(expected, unit.getAbnormalGuard());
    }

    @ParameterizedTest
    @CsvSource({"18, 30111, 100", "23, 30112, 200"})
    void liberationShapeAddsGuardToStatsAndCombat(int stars, int shape, int expected) {
        var hero = hero(11512L, stars);
        hero.setSelectedLiberationShapeId(shape);
        var unit = build(hero);
        assertEquals(expected, unit.getInitialStats().extra().abnormalGuard());
        assertEquals(expected, unit.getAbnormalGuard());
    }

    @Test
    void chipReducesTicksAndDetonationButLeavesNormalDamageUnchanged() {
        var hero = hero(11512L, 13);
        var plain = build(hero);
        equipChip(hero, 4);
        var guarded = build(hero);
        var attacker = plain.asEnemyCopy();
        long normal = engine.computeDamage(attacker, plain, 1.0, false, new Random(42)).damage();
        assertTrue(normal > 0);
        assertEquals(normal, engine.computeDamage(attacker, guarded, 1.0, false, new Random(42)).damage());

        for (var type : List.of(StatusEffectType.POISON, StatusEffectType.BLEED,
                StatusEffectType.INNER_BLEED, StatusEffectType.CURSE)) {
            long baseline = abnormalDamage(plain, type, attacker);
            assertTrue(baseline > 0, type.name());
            assertEquals(Math.round(baseline * 1500.0 / 2300), abnormalDamage(guarded, type, attacker), type.name());
        }
    }

    private long abnormalDamage(CombatUnit target, StatusEffectType type, CombatUnit attacker) {
        long before = target.getCurrentHp();
        var rng = new Random(42);
        if (type == StatusEffectType.CURSE) {
            var curse = new CombatUnit.CurseStack(2300, 2, attacker);
            engine.burstCurses(1, target, List.of(curse), true, rng, new ArrayList<>());
        } else {
            target.applyStatus(type, 2, 2300);
            ReflectionTestUtils.invokeMethod(engine, "tickDamageOverTime", 1, target, type, rng, new ArrayList<>());
        }
        return before - target.getCurrentHp();
    }

    @Test
    void monsterSkillsMapToAllFourGrades() {
        for (int grade = 1; grade <= 4; grade++) {
            int id = 6109490 + grade;
            var code = TalentCode.ofMonsterSkill(id, false);
            assertEquals(TalentCode.ODD_GUARD, code);
            assertEquals(200 * grade, code.getPrimaryValue(id % 10));
        }
    }
}
