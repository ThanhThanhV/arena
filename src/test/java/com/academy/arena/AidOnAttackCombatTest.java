package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;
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

import static org.junit.jupiter.api.Assertions.*;

/** Kỹ năng Hoàn Thiện "Khi tấn công", {Bình tĩnh} của Mikasa, hào quang Kết Giới và giới hạn ST thực của Hiệp Trợ. */
@SpringBootTest
class AidOnAttackCombatTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto FAST = new HeroStatsDto(50_000_000, 1_000, 100, 300, 0.0, 1_000);
    private static final HeroStatsDto TANKY = new HeroStatsDto(50_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final SkillDefinition NO_SKILL = new SkillDefinition("Không", "", SkillTargetType.SELF,
            0, 0, null, 0, 0, 0, false, 0, 0, 99, 99, false, false);
    private static final int DEMON_RACE = 5;

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, boolean magic) {
        int slot = Integer.parseInt(id.substring(2));
        HeroTemplate t = new HeroTemplate(id, id, "", Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                (int) stats.hp(), (int) stats.atk(), (int) stats.def(), stats.spd(), stats.critRate(), "Đánh", s1, ult, "", "",
                0, 0, 0, 0, 0, null, "", "", 0, id, "", "");
        return new CombatUnit(id, id.startsWith("P_"), slot, t, 1, 1, 1, false, stats, Map.of(), true, magic);
    }

    private static CombatUnit dummy(String id) {
        return unit(id, TANKY, NO_SKILL, NO_SKILL, false);
    }

    private BattleReportDto fight(List<CombatUnit> mine, List<CombatUnit> foes, long seed) {
        return engine.simulate(1, "AID", "Aid", "academy_courtyard", mine, foes, NONE, NONE, seed);
    }

    private OriginalHeroCombatProfileService.CombatProfileDto profile(long heroId) {
        for (int stars = 18; stars > 0; stars--) {
            try {
                return profiles.buildSyntheticProfile(heroId, 200, stars, 5);
            } catch (IllegalArgumentException ignored) {
                // tướng này không có mốc sao đó
            }
        }
        return null;
    }

    private CombatUnit realHero(long heroId, String id) {
        var p = profile(heroId);
        if (p == null) return null;
        var kit = adapter.compile(p);
        CombatUnit u = unit(id, FAST, kit.activeSkill1(), kit.ultimateSkill(), kit.magicDamage());
        u.setPassiveCounterChance(kit.passiveCounterChance());
        u.setGojoKit(adapter.buildGojoKit(p));
        u.setCurseKit(adapter.buildCurseKit(p));
        u.setSkillExtras(adapter.buildSkillExtras(p));
        u.setPassiveKit(adapter.buildPassiveKit(p));
        u.setTransformKit(adapter.buildTransformKit(p, "sanim_1"));
        return u;
    }

    private static boolean isAttack(BattleEventDto e) {
        return "P_0".equals(e.actorUnitId()) && e.targetUnitId() != null && e.targetUnitId().startsWith("E_")
                && e.amount() > 0 && e.targetHpAfter() > 0
                && (e.type() == BattleEventType.BASIC_ATTACK || e.type() == BattleEventType.ACTIVE_SKILL
                || e.type() == BattleEventType.ULTIMATE);
    }

    @Test
    void cloudAngelCursesOnEveryAttackOfEveryDemonHero() {
        int heroes = 0;
        for (long id : source.getOriginalHeroIds()) {
            if (source.getBaseProfile(id).race() != DEMON_RACE) continue;
            CombatUnit u = realHero(id, "P_0");
            if (u == null) continue;
            u.setExpansionSkills(new CombatExtras(Map.of(1405, 1), 0.0));
            List<BattleEventDto> ev = fight(List.of(u, dummy("P_4")), List.of(dummy("E_0"), dummy("E_1"), dummy("E_4")), 3L).events();
            long attacks = ev.stream().filter(AidOnAttackCombatTest::isAttack).count();
            long curses = ev.stream().filter(e -> "Thiên Sứ Mây Màu".equals(e.skillName())
                    && e.appliedStatus() == StatusEffectType.CURSE).count();
            String name = source.getBaseProfile(id).name() + " (" + id + ")";
            assertTrue(attacks > 0, name + " phải có đòn tấn công");
            assertTrue(curses >= attacks, name + ": " + attacks + " đòn nhưng chỉ " + curses + " Lời Nguyền");
            assertTrue(ev.stream().anyMatch(e -> e.type() == BattleEventType.DOT_TICK
                    && e.appliedStatus() == StatusEffectType.CURSE), name + ": Lời Nguyền phải bộc phát");
            heroes++;
        }
        assertTrue(heroes >= 10, "Số tướng Ác Ma đã thử: " + heroes);
    }

    @Test
    void gojoRedCounterCarriesTheCurse() {
        CombatUnit gojo = realHero(52517L, "P_0");
        gojo.setExpansionSkills(new CombatExtras(Map.of(1405, 2), 0.0));
        List<BattleEventDto> ev = fight(List.of(gojo), List.of(dummy("E_0")), 1L).events();
        List<BattleEventDto> counters = ev.stream().filter(e -> "Thuật thức Phản Chuyển-Hách".equals(e.skillName())).toList();
        assertFalse(counters.isEmpty());
        for (BattleEventDto c : counters) {
            BattleEventDto next = ev.get(ev.indexOf(c) + 1);
            assertEquals("Thiên Sứ Mây Màu", next.skillName(), "Phản kích hiệp " + c.round());
            assertTrue(next.targetStatuses().contains(StatusEffectType.CURSE));
        }
    }

    @Test
    void mikasaCalmGivesCritGuardAndControlImmunityForTwoTurns() {
        double[] crit = {.20, .25};
        double[] guard = {.15, .20};
        for (int lv = 1; lv <= 8; lv++) {
            SkillDefinition calm = adapter.compileActiveSkill(source.getSkillLevel(11512L, 115121L, lv));
            assertEquals(StatusEffectType.CALM, calm.effectType(), "Lv." + lv);
            assertEquals(1.0, calm.effectChance(), 1e-9);
            assertEquals(2, calm.effectDuration());
            if (lv <= 2) assertEquals(guard[lv - 1], calm.effectPower(), 1e-9);
            if (lv == 8) assertEquals(.30, calm.effectPower(), 1e-9);

            CombatUnit mikasa = unit("P_0", FAST, calm, NO_SKILL, false);
            for (StatusEffectType d : List.of(StatusEffectType.ATK_DOWN, StatusEffectType.DEF_DOWN, StatusEffectType.SPD_DOWN)) {
                mikasa.applyStatus(d, 99, 0.10);
            }
            List<BattleEventDto> ev = fight(List.of(mikasa), List.of(dummy("E_0")), 1L).events();
            BattleEventDto cast = ev.stream().filter(e -> calm.name().equals(e.skillName())).findFirst().orElseThrow();
            assertEquals(StatusEffectType.CALM, cast.appliedStatus());
            assertEquals(List.of(StatusEffectType.CALM), cast.targetStatuses(), "Thanh tẩy tất cả debuff");
            assertTrue(ev.stream().anyMatch(e -> e.round() == cast.round() + 1 && "P_0".equals(e.targetUnitId())
                    && e.targetStatuses().contains(StatusEffectType.CALM)), "Còn ở hiệp sau");
        }
        CombatUnit u = dummy("P_0");
        double before = u.getEffectiveCritRate();
        u.applyStatus(StatusEffectType.CALM, 2, 0.15);
        assertFalse(u.applyStatus(StatusEffectType.STUN, 1, 0.0), "Miễn dịch khống chế");
        assertTrue(u.applyStatus(StatusEffectType.DEF_DOWN, 1, 0.1), "Chỉ miễn khống chế");
        assertEquals(0.85, u.getDirectDamageReductionMultiplier(false), 1e-9);
        assertEquals(before, u.getEffectiveCritRate(), 1e-9);
    }

    @Test
    void soulBarrierShowsOnTheWholeTeamWhileAnyoneCarriesIt() {
        CombatUnit a = dummy("P_0");
        CombatUnit b = dummy("P_1");
        a.setTeam(List.of(a, b));
        b.setTeam(List.of(a, b));
        assertFalse(b.activeStatusList().contains(StatusEffectType.DAMAGE_SHARE));
        a.applyStatus(StatusEffectType.DAMAGE_SHARE, 2, 0.10);
        assertTrue(b.activeStatusList().contains(StatusEffectType.DAMAGE_SHARE));
        assertEquals(1, a.activeStatusList().stream().filter(s -> s == StatusEffectType.DAMAGE_SHARE).count());
        a.removeStatus(StatusEffectType.DAMAGE_SHARE);
        assertFalse(b.activeStatusList().contains(StatusEffectType.DAMAGE_SHARE));
    }

    @Test
    void thorGuardIgnoresTrueDamageButHalvesNormalDamage() {
        SkillDefinition viem = adapter.compileActiveSkill(source.getSkillLevel(53516L, 535163L, 3));
        assertTrue(viem.selfMaxHpTrueDamagePct() > 0.0);
        SkillDefinition sweep = new SkillDefinition("Quét", "", SkillTargetType.ALL_ENEMIES,
                1.0, 0, null, 0, 0, 0, false, 0, 0, 1, 1, false, false);
        CombatUnit attacker = unit("P_0", FAST, sweep, viem, false);
        CombatUnit thor = dummy("E_0");
        thor.setThorAssistSpec(new CombatUnit.ThorAssistSpec(2, 0.0, 0.0));
        List<CombatUnit> foes = List.of(thor, dummy("E_6"), dummy("E_7"));
        List<BattleEventDto> ev = new ArrayList<>();
        for (long seed = 1; seed <= 6; seed++) ev.addAll(fight(List.of(attacker), foes, seed).events());
        List<BattleEventDto> trueHits = ev.stream().filter(e -> e.type() == BattleEventType.ULTIMATE
                && !"E_0".equals(e.targetUnitId())).toList();
        assertFalse(trueHits.isEmpty());
        long full = Math.round(attacker.getMaxHp() * viem.selfMaxHpTrueDamagePct());
        assertTrue(trueHits.stream().allMatch(e -> e.amount() == full), "ST thực không bị chuyển");
        assertTrue(ev.stream().anyMatch(e -> e.type() == BattleEventType.DAMAGE_SHARED), "Đòn thường vẫn bị Thor gánh 50%");
    }
}
