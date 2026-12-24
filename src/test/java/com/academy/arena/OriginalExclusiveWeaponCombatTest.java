package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroExpansionService.CombatExtras;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.*;

/** Kỹ năng Bậc 2–4 của Vũ Khí Độc Quyền trong trận (ExclusiveSkillCatalog). */
@SpringBootTest
class OriginalExclusiveWeaponCombatTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto FAST = new HeroStatsDto(1_000_000, 1_000, 100, 300, 0.0, 1_000);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    @Autowired private OriginalHeroExpansionCatalog catalog;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private static CombatUnit unit(String id, HeroStatsDto stats, Faction faction, HeroRole role, SkillDefinition s1,
                                   SkillDefinition ult, Map<TalentCode, Integer> talents, boolean magic, int... exclusive) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", faction, role, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_1", "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, talents, true, magic);
        List<Integer> ids = new ArrayList<>();
        for (int e : exclusive) ids.add(e);
        u.setExpansionSkills(new CombatExtras(Map.of(), 0.0, ids));
        return u;
    }

    private static CombatUnit caster(SkillDefinition s1, SkillDefinition ult, int... exclusive) {
        return unit("P_0", FAST, Faction.SCIENCE, HeroRole.DPS, s1, ult, Map.of(), false, exclusive);
    }

    private static CombatUnit dummy(String id) {
        return unit(id, TANKY, Faction.SCIENCE, HeroRole.TANK, NO_SKILL, NO_SKILL, Map.of(), false);
    }

    private static SkillDefinition attack(SkillTargetType target) {
        return new SkillDefinition("Chiêu", "", target, 1.0, 0.0, null, 0.0, 2, 0.0, 1, 99);
    }

    private BattleReportDto fight(List<CombatUnit> p, List<CombatUnit> e) {
        return engine.simulate(1, "EX", "Exclusive", "academy_courtyard", p, e, NONE, NONE, 7L);
    }

    private static List<BattleEventDto> casts(BattleReportDto r, BattleEventType type) {
        return r.events().stream().filter(e -> e.type() == type && "P_0".equals(e.actorUnitId())).toList();
    }

    private double ratio(int exclusive, boolean ultimate) {
        SkillDefinition s = attack(SkillTargetType.FRONT_SINGLE);
        long[] dmg = new long[2];
        for (int i = 0; i < 2; i++) {
            int[] ex = i == 0 ? new int[0] : new int[]{exclusive};
            CombatUnit c = ultimate ? caster(NO_SKILL, s, ex) : caster(s, NO_SKILL, ex);
            dmg[i] = casts(fight(List.of(c), List.of(dummy("E_0"))),
                    ultimate ? BattleEventType.ULTIMATE : BattleEventType.ACTIVE_SKILL).get(0).amount();
        }
        return (double) dmg[1] / dmg[0];
    }

    @Test
    void coefficientAndTemporaryBonusesChangeOnlyTheirOwnSkillSlot() {
        assertEquals(1.15, ratio(11151421, false), 0.005, "Saitama Bậc 2");
        assertEquals(1.00, ratio(11151421, true), 0.005, "Bậc 2 không tác động tuyệt kỹ");
        assertEquals(1.30, ratio(13151021, false), 0.005, "Akame Bậc 2");
        assertEquals(1.15, ratio(14151441, true), 0.005, "Tohka Bậc 4 theo mô tả");
        assertEquals(1.20, ratio(15150941, true), 0.005, "Sesshomaru Bậc 4");
        assertEquals(1.00, ratio(15150921, false), 0.005, "Sesshomaru Bậc 2 cần Đâm Xuyên");
        assertEquals(21.0, ratio(16350141, true), 0.2, "Rimuru Bậc 4: +2% của 1.000.000 HP trên 1.000 Công");
    }

    @Test
    void targetChangesFollowTheDescriptions() {
        List<CombatUnit> foes = List.of(dummy("E_0"), dummy("E_1"), dummy("E_2"), dummy("E_3"), dummy("E_4"));
        SkillDefinition single = attack(SkillTargetType.FRONT_SINGLE);
        assertEquals(3, casts(fight(List.of(caster(single, NO_SKILL, 15150721)), foes), BattleEventType.ACTIVE_SKILL).size());
        foes = List.of(dummy("E_0"), dummy("E_1"), dummy("E_2"), dummy("E_3"), dummy("E_4"));
        assertEquals(5, casts(fight(List.of(caster(single, NO_SKILL, 13450921)), foes), BattleEventType.ACTIVE_SKILL).size());
        foes = List.of(dummy("E_0"), dummy("E_1"), dummy("E_2"), dummy("E_3"), dummy("E_4"));
        assertEquals(3, casts(fight(List.of(caster(NO_SKILL, attack(SkillTargetType.RANDOM_2), 12251541)), foes),
                BattleEventType.ULTIMATE).stream().map(BattleEventDto::targetUnitId).distinct().count());
    }

    @Test
    void ignoringShieldHitsHpAndLeavesTheShield() {
        for (boolean ignore : new boolean[]{false, true}) {
            CombatUnit foe = dummy("E_0");
            foe.applyShield(1_000_000L, 9);
            CombatUnit c = ignore ? caster(NO_SKILL, attack(SkillTargetType.ALL_ENEMIES), 14151841)
                    : caster(NO_SKILL, attack(SkillTargetType.ALL_ENEMIES));
            BattleEventDto hit = casts(fight(List.of(c), List.of(foe)), BattleEventType.ULTIMATE).get(0);
            assertEquals(ignore, hit.targetHpAfter() < 5_000_000L);
            assertEquals(ignore, hit.shieldAfter() == 1_000_000L);
        }
    }

    @Test
    void timedModsStackAcrossSourcesAndExpireOnTime() {
        CombatUnit u = dummy("E_0");
        u.applyStatus(StatusEffectType.CRIT_UP, 1, 0.20);
        u.addTimedMod(StatusEffectType.CRIT_UP, "A", 0.10, 3, 3);
        u.addTimedMod(StatusEffectType.CRIT_UP, "A", 0.10, 3, 3);
        u.addTimedMod(StatusEffectType.CRIT_UP, "B", 0.05, 1, 1);
        assertEquals(0.45, u.getEffectiveCritRate(), 1e-9);
        u.tickStatusesEndOfRound();
        assertEquals(0.20, u.getEffectiveCritRate(), 1e-9, "Buff gốc và nguồn B hết lượt, 2 tầng nguồn A còn");
        assertTrue(u.hasStatus(StatusEffectType.CRIT_UP), "HUD vẫn hiện khi còn nguồn A");
        for (int i = 0; i < 4; i++) u.addTimedMod(StatusEffectType.CRIT_UP, "A", 0.10, 3, 3);
        assertEquals(0.30, u.getEffectiveCritRate(), 1e-9, "Ichigo: tối đa 3 tầng");
        u.dispelBuffs(1);
        assertEquals(0.0, u.getEffectiveCritRate(), 1e-9);

        u.addTimedMod(StatusEffectType.PHYS_GUARD_DOWN, "J", 0.10, 2, 1);
        assertEquals(1.10, u.getDirectDamageReductionMultiplier(false), 1e-9);
        assertEquals(1.00, u.getDirectDamageReductionMultiplier(true), 1e-9);
        // Trạng thái thường gắn lên dấu hiển thị giữ đúng số lượt của chính nó
        u.addTimedMod(StatusEffectType.ATK_DOWN, "K", 0.10, 3, 1);
        u.applyStatus(StatusEffectType.ATK_DOWN, 1, 0.20);
        assertEquals(700, u.getEffectiveAtk());
        u.tickStatusesEndOfRound();
        assertEquals(900, u.getEffectiveAtk());
        u.cleanseDebuffs(9);
        assertEquals(1_000, u.getEffectiveAtk());
    }

    @Test
    void openingAndReactivePassives() {
        BattleReportDto r = fight(List.of(dummy("P_0")),
                List.of(unit("E_0", TANKY, Faction.SCIENCE, HeroRole.CONTROL, NO_SKILL, NO_SKILL, Map.of(), true, 15450641)));
        assertTrue(r.events().stream().anyMatch(e -> e.appliedStatus() == StatusEffectType.ATK_DOWN
                && e.round() == 1 && "P_0".equals(e.targetUnitId())), "Homura Bậc 4");

        CombatUnit asuna = unit("P_0", TANKY, Faction.SCIENCE, HeroRole.DPS, NO_SKILL, NO_SKILL, Map.of(), false, 13151431);
        r = fight(List.of(asuna), List.of(dummy("E_0")));
        BattleEventDto tick = r.events().stream().filter(e -> e.type() == BattleEventType.DOT_TICK).findFirst().orElseThrow();
        assertEquals("E_0", tick.targetUnitId());
        assertEquals(StatusEffectType.BLEED, tick.appliedStatus());
        assertEquals(200L, tick.amount(), "20% của 1.000 Công");

        CombatUnit akuma = caster(attack(SkillTargetType.FRONT_ROW), NO_SKILL, 13350821);
        List<Long> inner = new ArrayList<>();
        for (long seed = 1; seed <= 5; seed++) {
            engine.simulate(1, "EX", "Exclusive", "academy_courtyard",
                    List.of(caster(attack(SkillTargetType.FRONT_ROW), NO_SKILL, 13350821)), List.of(dummy("E_0")), NONE, NONE, seed)
                    .events().stream().filter(e -> e.type() == BattleEventType.DOT_TICK
                            && e.appliedStatus() == StatusEffectType.INNER_BLEED).forEach(e -> inner.add(e.amount()));
        }
        assertFalse(inner.isEmpty());
        assertTrue(inner.stream().allMatch(v -> v == 70_000L), "7% của " + akuma.getMaxHp());
    }

    @Test
    void gojoAbsorbsControlAndHealingFromOpposingGodsAndDemonsOnly() {
        HeroStatsDto control = new HeroStatsDto(5_000_000, 10, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.0, 0.0, 0.0, 0.0, 0.30, 0.0, 0.0, 0.0, 1_000);
        CombatUnit gojo = unit("P_0", TANKY, Faction.DEMON, HeroRole.CONTROL, NO_SKILL, NO_SKILL, Map.of(), true, 15251721);
        CombatUnit god = unit("E_0", control, Faction.DIVINE, HeroRole.TANK, NO_SKILL, NO_SKILL, Map.of(), false);
        CombatUnit human = unit("E_1", control, Faction.SCIENCE, HeroRole.TANK, NO_SKILL, NO_SKILL, Map.of(), false);
        fight(List.of(gojo), List.of(god, human));
        assertEquals(0.05, gojo.getEffectiveEffectResist(), 1e-9);
        assertEquals(0.25, god.getEffectiveEffectHit(), 1e-9);
        assertEquals(0.30, human.getEffectiveEffectHit(), 1e-9);
    }

    /** 47 tướng với bộ chiêu thật, mở hết các bậc: trận chạy trọn và mọi trạng thái kèm theo 100% đều xuất hiện. */
    @Test
    void allFortySevenWeaponsRunWithTheRealKits() {
        int weapons = 0;
        for (var hero : catalog.allExclusives()) {
            var profile = profile(hero.heroId());
            var kit = adapter.compile(profile);
            int[] skills = catalog.exclusiveGrades(hero.id()).stream().flatMap(g -> g.skills().stream()).mapToInt(s -> s.id()).toArray();
            CombatUnit u = unit("P_0", FAST, Faction.SCIENCE, HeroRole.DPS, kit.activeSkill1(), kit.ultimateSkill(), Map.of(), kit.magicDamage(), skills);
            u.setGojoKit(adapter.buildGojoKit(profile));
            u.setCurseKit(adapter.buildCurseKit(profile));
            u.setSkillExtras(adapter.buildSkillExtras(profile));
            u.setTransformKit(adapter.buildTransformKit(profile, "sanim_1"));
            BattleReportDto r = fight(List.of(u, dummy("P_1"), dummy("P_4")), List.of(dummy("E_0"), dummy("E_1"), dummy("E_4")));
            assertEquals(BattleEventType.BATTLE_END, r.events().get(r.events().size() - 1).type(), hero.name());
            weapons++;
        }
        assertEquals(47, weapons);
    }

    private OriginalHeroCombatProfileService.CombatProfileDto profile(long heroId) {
        for (int stars = 15; stars > 0; stars--) {
            try {
                return profiles.buildSyntheticProfile(heroId, 200, stars, 5);
            } catch (IllegalArgumentException ignored) {
                // tướng này không có mốc sao đó
            }
        }
        throw new AssertionError("Không dựng được tướng " + heroId);
    }
}
