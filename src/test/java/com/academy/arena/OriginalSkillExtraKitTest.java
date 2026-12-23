package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.CombatPassiveType;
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
import com.academy.arena.service.SkillExtraKit;
import com.academy.arena.service.SkillExtraKit.HitEffect;
import com.academy.arena.service.SkillExtraKit.Slot;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.List;
import java.util.Map;
import java.util.stream.LongStream;

import static org.junit.jupiter.api.Assertions.*;

/** Hiệu ứng nền của Saber, Esdese, Mikoto, Ishtar, Yhwach, DIO (SkillExtraKit). */
@SpringBootTest
class OriginalSkillExtraKitTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto FAST = new HeroStatsDto(1_000_000, 1_000, 100, 300, 0.0, 1_000);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();
    private static final Slot EMPTY = slot();

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private SkillExtraKit kit(long hero, int level, long... groups) {
        List<OriginalHeroSkillLevel> rows = LongStream.of(groups).mapToObj(g -> source.getSkillLevel(hero, g, level)).toList();
        return adapter.buildSkillExtras(rows);
    }

    private static Slot slot(HitEffect... effects) {
        return new Slot(List.of(effects), 0, null, null, 0, false, false);
    }

    private static HitEffect sure(StatusEffectType t, double value, int turns) {
        return new HitEffect(t, 1.0, value, turns, null, 0, false);
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, SkillExtraKit kit, int... exclusive) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.SCIENCE, HeroRole.DPS, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_1", "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, Map.of(), true, false);
        u.setSkillExtras(kit);
        u.setExpansionSkills(new CombatExtras(Map.of(), 0.0, java.util.Arrays.stream(exclusive).boxed().toList()));
        return u;
    }

    private static CombatUnit dummy(String id) {
        return unit(id, TANKY, NO_SKILL, NO_SKILL, null);
    }

    private static SkillDefinition attack(SkillTargetType target, int cooldown) {
        return new SkillDefinition("Chiêu", "", target, 1.0, 0.0, null, 0.0, 2, 0.0, 1, cooldown);
    }

    private BattleReportDto fight(List<CombatUnit> p, List<CombatUnit> e, long seed) {
        return engine.simulate(1, "SK", "Skill", "academy_courtyard", p, e, NONE, NONE, seed);
    }

    @Test
    void numbersComeFromTheDescriptionsAtAllEightLevels() {
        double[] freeze = {.28, .33, .40, .42, .43, .45, .46, .48};
        double[] shock = {.30, .40, .50, .52, .54, .56, .58, .60};
        double[] stunShocked = {.30, .35, .45, .468, .486, .504, .522, .54};
        double[] stunPlain = {0, 0, .25, .26, .27, .28, .29, .30};
        double[] physDown = {.10, .15, .20, .208, .216, .224, .232, .24};
        double[] drain = {.01, .02, .04, .042, .044, .046, .048, .05};
        double[] mark = {.20, .25, .30, .31, .32, .33, .34, .36};
        double[] provoke = {.10, .20, .30, .31, .32, .33, .34, .36};
        double[] stop = {.15, .25, .35, .36, .37, .38, .39, .40};
        double[] air = {.40, .50, .60, .62, .65, .67, .69, .72};
        double[] airMult = {.80, 1.0, 1.2, 1.25, 1.3, 1.35, 1.39, 1.44};
        double[] excalibur = {.15, .20, .25, .26, .27, .28, .29, .30};
        double[] frozen = {.20, .30, .40, .416, .432, .448, .464, .48};
        for (int i = 0; i < 8; i++) {
            int lv = i + 1;
            SkillExtraKit k = kit(22516, lv, 225161, 225163, 225164);
            assertEquals(i == 0 ? .40 : i == 1 ? .50 : .60, k.skill1().effects().get(0).chance(), 1e-9);
            assertEquals(.15, k.skill1().effects().get(0).value(), 1e-9);
            assertEquals(lv >= 3 ? 2 : 1, k.skill1().effects().size(), "Giảm tấn công từ Lv.3");
            assertEquals(freeze[i], k.ultimate().effects().get(0).chance(), 1e-9);
            assertEquals(freeze[i] + (lv >= 2 ? .20 : 0), k.ultimate().effects().get(0).conditionChance(), 1e-9);
            assertEquals(frozen[i], k.frozenDamageBonus(), 1e-9);
            assertTrue(k.openingSlow() >= .08 && k.openingSlow() <= .10);

            k = kit(42510, lv, 425101, 425103, 425104);
            assertEquals(shock[i], k.skill1().effects().get(0).chance(), 1e-9);
            assertEquals(stunPlain[i], k.ultimate().effects().get(0).chance(), 1e-9);
            assertEquals(stunShocked[i], k.ultimate().effects().get(0).conditionChance(), 1e-9);
            assertEquals(StatusEffectType.SEAL, k.ultimate().effects().get(1).type());
            assertEquals(shock[i], k.ultimate().effects().get(1).chance(), 1e-9);

            k = kit(41512, lv, 415121, 415123);
            assertEquals(shock[i], k.skill1().effects().get(0).chance(), 1e-9);
            assertEquals(physDown[i], k.skill1().effects().get(0).value(), 1e-9);
            assertEquals(.50, k.ultimate().effects().get(0).chance(), 1e-9);
            assertEquals(drain[i], k.ultimate().effects().get(0).value(), 1e-9);

            k = kit(61503, lv, 615031, 615033);
            assertEquals(mark[i], k.skill1().effects().get(0).chance(), 1e-9);
            assertEquals(.10, k.skill1().effects().get(0).value(), 1e-9);
            assertEquals(.50, k.ultimate().pierce(), 1e-9);
            assertEquals(lv >= 3, k.ultimate().banRevive());

            k = kit(62504, lv, 625041, 625043);
            assertEquals(provoke[i], k.skill1().effects().get(0).chance(), 1e-9);
            assertEquals(stop[i], k.ultimate().effects().get(0).chance(), 1e-9);
            assertEquals(lv >= 3 ? .02 : 0, k.provokedCounterPct(), 1e-9);

            k = kit(43503, lv, 435031, 435033);
            assertEquals(air[i], k.extraAttackChance(), 1e-9);
            assertEquals(airMult[i], k.extraAttackMult(), 1e-9);
            assertEquals(lv == 1 ? .30 : .40, k.skill1().pierce(), 1e-9);
            assertEquals(excalibur[i], k.skill1().bonusDamage(), 1e-9);
        }
        assertNull(adapter.buildSkillExtras(profiles.buildSyntheticProfile(11514L, 100, 10, 5)));
    }

    @Test
    void saberCountersWithManaBurstInsteadOfTheAvalonFlavourText() {
        var k = adapter.compile(profiles.buildSyntheticProfile(43503L, 100, 10, 5));
        assertEquals(CombatPassiveType.COUNTER_ATTACK, k.combatPassiveType());
        assertTrue(k.passiveCounterChance() >= 0.60);
        for (int lv = 1; lv <= 8; lv++) {
            assertNull(adapter.compileActiveSkill(source.getSkillLevel(43503, 435031, lv)).effectType(),
                    "Excalibur chỉ mạnh hơn lên mục tiêu Cảm Điện, không tự tăng Công");
        }
    }

    @Test
    void shockedTargetTakesExtraDamageOnEveryLaterAttack() {
        CombatUnit mikoto = unit("P_0", FAST, attack(SkillTargetType.ALL_ENEMIES, 99), NO_SKILL,
                new SkillExtraKit(slot(sure(StatusEffectType.SHOCK, .15, 3)), EMPTY, 0, 0, 0, 0, 0));
        BattleReportDto r = fight(List.of(mikoto, unit("P_1", new HeroStatsDto(1_000_000, 1_000, 100, 200, 0, 1_000), NO_SKILL, NO_SKILL, null)),
                List.of(dummy("E_0")), 3);
        List<BattleEventDto> shocks = r.events().stream().filter(e -> "Cảm Điện".equals(e.skillName())).toList();
        assertFalse(shocks.isEmpty());
        assertEquals("P_0", shocks.get(0).actorUnitId());
        assertTrue(shocks.get(0).amount() > 100 && shocks.get(0).amount() < 160, "≈15% của 1.000 Công, qua phòng ngự");
        assertEquals(5, shocks.stream().filter(e -> e.round() <= 3).count(), "Đòn gắn Cảm Điện không tự kích; sau đó mỗi đòn một lần");
        assertEquals(0, shocks.stream().filter(e -> e.round() > 3).count(), "Hết 3 lượt");
    }

    @Test
    void timeStopSkipsTurnsCannotBeCleansedAndSealStopsCrits() {
        CombatUnit u = dummy("E_0");
        u.applyStatus(StatusEffectType.TIME_STOP, 1, 0);
        u.applyStatus(StatusEffectType.STUN, 1, 0);
        u.cleanseDebuffs(9);
        assertEquals(StatusEffectType.TIME_STOP, u.actionBlocker());

        CombatUnit dio = unit("P_0", FAST, NO_SKILL, attack(SkillTargetType.ALL_ENEMIES, 99),
                new SkillExtraKit(EMPTY, slot(sure(StatusEffectType.TIME_STOP, 0, 1)), 0, 0, 0, 0, 0));
        BattleReportDto r = fight(List.of(dio), List.of(dummy("E_0")), 1);
        List<BattleEventDto> skipped = r.events().stream().filter(e -> e.type() == BattleEventType.STUNNED).toList();
        assertEquals(1, skipped.size());
        assertEquals(StatusEffectType.TIME_STOP, skipped.get(0).appliedStatus());

        CombatUnit critter = unit("P_0", new HeroStatsDto(1_000_000, 1_000, 100, 300, 0.80, 1_000), NO_SKILL, NO_SKILL, null);
        critter.applyStatus(StatusEffectType.SEAL, 99, 0);
        r = fight(List.of(critter), List.of(dummy("E_0")), 1);
        assertTrue(r.events().stream().noneMatch(e -> e.crit() && "P_0".equals(e.actorUnitId())));
    }

    @Test
    void yhwachHuntsMarkedTargetsAndRecastsAtHalfCoefficientOtherwise() {
        SkillExtraKit k = new SkillExtraKit(EMPTY, new Slot(List.of(), .50, StatusEffectType.REISHI_MARK, null, 0, true, true), 0, 0, 0, 0, 0);
        SkillDefinition ult = attack(SkillTargetType.FRONT_SINGLE, 99);
        List<BattleEventDto> plain = fight(List.of(unit("P_0", FAST, NO_SKILL, ult, k)), List.of(dummy("E_0"), dummy("E_7")), 2)
                .events().stream().filter(e -> e.type() == BattleEventType.ULTIMATE).toList();
        assertEquals(2, plain.size());
        assertEquals(0.5, (double) plain.get(1).amount() / plain.get(0).amount(), 0.06);

        CombatUnit yhwach = unit("P_0", FAST, NO_SKILL, ult, k);
        CombatUnit marked = dummy("E_7");
        marked.applyStatus(StatusEffectType.REISHI_MARK, 9, .10, false, yhwach);
        assertEquals(900, marked.getEffectiveAtk());
        List<BattleEventDto> hunted = fight(List.of(yhwach), List.of(dummy("E_0"), marked), 2)
                .events().stream().filter(e -> e.type() == BattleEventType.ULTIMATE).toList();
        assertEquals(1, hunted.size());
        assertEquals("E_7", hunted.get(0).targetUnitId());
    }

    @Test
    void critResistDrainStacksToFiveAndIsReturnedOnDeath() {
        CombatUnit ishtar = unit("P_0", FAST, NO_SKILL, NO_SKILL, null);
        CombatUnit foe = unit("E_0", new HeroStatsDto(1_000, 10, 0, 10, 0, .50, 1.5, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1), NO_SKILL, NO_SKILL, null);
        ishtar.setOpponents(List.of(foe));
        for (int i = 0; i < 7; i++) foe.applyStatus(StatusEffectType.CRIT_RES_DRAIN, 99, .04, false, ishtar);
        assertEquals(.20, ishtar.getEffectiveCritRate(), 1e-9);
        assertEquals(.30, foe.getEffectiveCritResist(), 1e-9);
        foe.applyDamage(10_000);
        assertEquals(0, ishtar.getEffectiveCritRate(), 1e-9);
    }

    @Test
    void provokedTargetIsCounteredByDio() {
        CombatUnit dio = unit("P_0", FAST, attack(SkillTargetType.ALL_ENEMIES, 99), NO_SKILL,
                new SkillExtraKit(slot(sure(StatusEffectType.PROVOKED, 0, 1)), EMPTY, 0, 0, 0, 0, .02));
        BattleReportDto r = fight(List.of(dio), List.of(dummy("E_0")), 1);
        List<BattleEventDto> hits = r.events().stream().filter(e -> "Quỷ Hút HP".equals(e.skillName())).toList();
        assertEquals(1, hits.size());
        assertEquals(20_000L, hits.get(0).amount(), "2% của 1.000.000 HP");
    }

    @Test
    void esdeseFreezesSlowedTargetsMoreAndHitsThemHarder() {
        HitEffect freeze = new HitEffect(StatusEffectType.FREEZE, 0.0001, 0, 2, StatusEffectType.SPD_DOWN, 1.0, false);
        SkillExtraKit k = new SkillExtraKit(EMPTY, slot(freeze), 0, 0, .40, .08, 0);
        CombatUnit foe = dummy("E_0");
        foe.applyStatus(StatusEffectType.SPD_DOWN, 9, .15);
        BattleReportDto r = fight(List.of(unit("P_0", FAST, NO_SKILL, attack(SkillTargetType.ALL_ENEMIES, 99), k)), List.of(foe), 1);
        assertTrue(r.events().stream().anyMatch(e -> e.appliedStatus() == StatusEffectType.FREEZE));
        assertTrue(r.events().stream().anyMatch(e -> e.appliedStatus() == StatusEffectType.ICE_FIELD && e.round() == 1));
        r = fight(List.of(unit("P_0", FAST, NO_SKILL, attack(SkillTargetType.ALL_ENEMIES, 99), k)), List.of(dummy("E_0")), 1);
        assertTrue(r.events().stream().noneMatch(e -> e.appliedStatus() == StatusEffectType.FREEZE), "Kết Giới Hàn Băng không tính là Giảm tốc");
    }

    /** Vũ khí độc quyền giờ có hiệu ứng để cộng: 0% nền không được cộng, 90% + 10% = chắc chắn. */
    @Test
    void exclusiveWeaponRaisesTheBaseChances() {
        for (int exclusive : new int[]{16150321, 14151221, 14251021, 16250421}) {
            for (long seed = 1; seed <= 12; seed++) {
                HitEffect e = new HitEffect(StatusEffectType.REISHI_MARK, .90, .10, 2, null, 0, false);
                CombatUnit u = unit("P_0", FAST, attack(SkillTargetType.ALL_ENEMIES, 99), NO_SKILL,
                        new SkillExtraKit(slot(e), EMPTY, 0, 0, 0, 0, 0), exclusive);
                assertTrue(fight(List.of(u), List.of(dummy("E_0")), seed).events().stream()
                        .anyMatch(x -> x.appliedStatus() == StatusEffectType.REISHI_MARK && x.round() == 1), exclusive + "/" + seed);
            }
        }
        for (long seed = 1; seed <= 12; seed++) {
            CombatUnit saber = unit("P_0", FAST, NO_SKILL, NO_SKILL, new SkillExtraKit(EMPTY, EMPTY, .90, 1.2, 0, 0, 0), 14350341);
            BattleReportDto r = fight(List.of(saber), List.of(dummy("E_0")), seed);
            long basics = r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.actorUnitId())).count();
            assertEquals(basics, r.events().stream().filter(e -> "Invisible Air".equals(e.skillName())).count());
        }
    }
}
