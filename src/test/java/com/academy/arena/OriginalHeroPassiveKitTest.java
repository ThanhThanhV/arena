package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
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
import com.academy.arena.service.HeroPassiveKit;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.util.List;
import java.util.Map;
import java.util.stream.LongStream;

import static org.junit.jupiter.api.Assertions.*;

/** Nội tại dạng buff riêng của tướng (HeroPassiveKit): Sasuke, Gilgamesh, Tohka, Yhwach... */
@SpringBootTest
class OriginalHeroPassiveKitTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto STRONG = new HeroStatsDto(5_000_000, 3_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto FAST = new HeroStatsDto(5_000_000, 1_000, 100, 300, 0.0, 1_000);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private HeroPassiveKit kit(int level, long... groups) {
        List<OriginalHeroSkillLevel> rows = LongStream.of(groups)
                .mapToObj(g -> source.getSkillLevel(g / 10, g, level)).toList();
        return HeroPassiveKit.of(rows);
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, HeroPassiveKit kit,
                                   Faction faction, HeroRole role, boolean magic, String model) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", faction, role, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, model, "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, Map.of(), true, magic);
        u.setPassiveKit(kit);
        return u;
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, HeroPassiveKit kit) {
        return unit(id, stats, NO_SKILL, NO_SKILL, kit, Faction.SCIENCE, HeroRole.DPS, false, "sanim_1");
    }

    private static SkillDefinition attack(int cooldown) {
        return new SkillDefinition("Chiêu", "", SkillTargetType.FRONT_SINGLE, 1.0, 0.0, null, 0.0, 2, 0.0,
                false, 0.0, 0.0, 1, cooldown, false, false, false, 1);
    }

    private BattleReportDto fight(List<CombatUnit> mine, List<CombatUnit> foes) {
        return engine.simulate(1, "T", "T", "", mine, foes, NONE, NONE, 7L);
    }

    private static List<BattleEventDto> applied(BattleReportDto r, int round, StatusEffectType type) {
        return r.events().stream().filter(e -> e.round() == round && e.appliedStatus() == type).toList();
    }

    private static double avgBasic(BattleReportDto r, String target) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && target.equals(e.targetUnitId()))
                .mapToLong(BattleEventDto::amount).average().orElseThrow();
    }

    @Test
    void everyNumberIsReadAtEveryLevelWhereTheOriginalTextHasIt() {
        // group, số lượng con số phải có ở cấp 1 và ở cấp 3 trở lên
        int[][] expected = {
                {135094, 1, 2}, {225134, 1, 1}, {225154, 2, 2}, {245114, 1, 1}, {335083, 2, 2}, {415124, 3, 3},
                {415142, 2, 2}, {415144, 11, 11}, {415182, 0, 1}, {415184, 2, 2}, {425024, 3, 3}, {435174, 1, 1},
                {445164, 1, 1}, {515152, 1, 1}, {535164, 2, 2}, {544013, 2, 2}, {545064, 1, 1}, {545142, 0, 1},
                {545184, 3, 3}, {615032, 0, 1}, {615034, 3, 3}, {625044, 5, 7}, {635014, 1, 1}, {645022, 0, 1},
                {115134, 1, 1}, {115144, 3, 4}, {125154, 1, 2}, {315104, 3, 3}, {315174, 2, 2}, {325164, 2, 2}, {335084, 2, 2},
                {425094, 2, 2}, {425154, 2, 3}, {435032, 0, 1}, {445064, 1, 1}, {445074, 2, 2}, {445084, 1, 1},
                {515074, 3, 3}, {515094, 1, 2}, {515124, 1, 1}, {515154, 4, 4}, {524033, 1, 1}, {645024, 1, 2},
                {115124, 1, 1}, {145114, 2, 3}, {215124, 1, 1}, {224073, 1, 1}, {225144, 1, 1}, {315114, 1, 1}, {315144, 1, 2},
                {325154, 1, 2}, {345094, 1, 1}, {435013, 1, 1}, {515084, 2, 2}};
        for (int[] e : expected) {
            long hero = e[0] / 10;
            for (OriginalHeroSkillLevel row : source.getSkillLevels(hero, e[0])) {
                if (row.level() == 2) continue;
                HeroPassiveKit k = HeroPassiveKit.of(List.of(row));
                long got = k == null ? 0 : k.get(e[0]).v().stream().filter(v -> v > 0).count();
                assertEquals(row.level() == 1 ? e[1] : e[2], got,
                        e[0] + " cấp " + row.level() + " " + (k == null ? "null" : k.get(e[0]).v()) + " :: " + row.description());
            }
        }
        assertEquals(List.of(0.25, 0.25), kit(8, 535164).get(535164).v());
        assertEquals(List.of(0.24, 0.24, 0.12), kit(8, 425024).get(425024).v());
        assertEquals(List.of(0.25, 0.15, 0.08, 0.08, 0.07, 0.10, 0.10, 0.10, 0.10, 0.10, 0.25), kit(3, 415144).get(415144).v());
        assertEquals(List.of(0.05, 0.10, 0.08), kit(8, 415124).get(415124).v());
        assertEquals(List.of(0.20, 0.02, 0.01, 0.70, 0.10, 0.08, 0.10), kit(3, 625044).get(625044).v());
        assertEquals(3, kit(3, 635014).get(635014).level());
        assertEquals(List.of(0.10, 0.10, 0.10), kit(3, 615034).get(615034).v());
        assertEquals(List.of(0.25, 0.15, 1.0, 0.80), kit(3, 115144).get(115144).v());
        assertEquals(List.of(0.30, 0.40, 0.20), kit(3, 515074).get(515074).v());
        assertEquals(List.of(0.20, 0.30, 0.30, 1.93), kit(3, 515154).get(515154).v());
        assertEquals(List.of(0.40, 0.15, 0.50), kit(3, 425154).get(425154).v());
        assertEquals(List.of(2.0, 0.60), kit(3, 425094).get(425094).v());
        assertEquals(List.of(0.60, 3.0), kit(3, 445074).get(445074).v());
        assertEquals(List.of(0.20, 0.20, 0.50), kit(3, 315104).get(315104).v());
        assertEquals(List.of(0.20, 0.40), kit(3, 325164).get(325164).v());
        assertEquals(List.of(1.0, 0.07), kit(3, 335084).get(335084).v());
        assertEquals(List.of(0.20, 0.15), kit(3, 315174).get(315174).v());
    }

    @Test
    void ownedProfileCarriesTheKit() {
        var profile = profiles.buildSyntheticProfile(53516L, 200, 10, 0);
        HeroPassiveKit k = adapter.buildPassiveKit(profile);
        assertNotNull(k, "Sasuke 10 sao phải mở nội tại Uy Trang");
        assertNotNull(k.get(535164));
    }

    @Test
    void sasukeShieldsHimselfAndTheStrongestAllyForTheWholeRound() {
        HeroPassiveKit k = kit(8, 535164);
        // Sasuke nhanh nhất: nếu buff trừ lượt khi anh ra tay xong thì địch đánh sau sẽ không bị giảm ST
        BattleReportDto with = fight(List.of(unit("P_0", FAST, k), unit("P_4", STRONG, null), unit("P_7", TANKY, null)),
                List.of(unit("E_0", TANKY, null)));
        BattleReportDto without = fight(List.of(unit("P_0", FAST, null), unit("P_4", STRONG, null), unit("P_7", TANKY, null)),
                List.of(unit("E_0", TANKY, null)));
        for (int round = 1; round <= 3; round++) {
            assertEquals(List.of("P_0", "P_4"), applied(with, round, StatusEffectType.GUARD_ARMOR).stream()
                    .map(BattleEventDto::targetUnitId).toList());
        }
        assertEquals(0.75, avgBasic(with, "P_0") / avgBasic(without, "P_0"), 0.03);
        assertTrue(with.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.targetUnitId()))
                .allMatch(e -> e.targetStatuses().contains(StatusEffectType.GUARD_ARMOR)));
        assertTrue(applied(with, 1, StatusEffectType.GUARD_ARMOR).stream().allMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER));
    }

    @Test
    void sasukeBuffAlsoRaisesControlResistAndCannotBeDispelled() {
        CombatUnit sasuke = unit("P_0", FAST, kit(3, 535164));
        BattleReportDto r = fight(List.of(sasuke), List.of(unit("E_0", TANKY, null)));
        assertTrue(r.events().size() > 10);
        assertEquals(0.20, sasuke.getEffectiveEffectResist(), 1e-6);
        sasuke.dispelBuffs(9);
        assertTrue(sasuke.activeStatusList().contains(StatusEffectType.GUARD_ARMOR));
    }

    @Test
    void openingBuffsReachTheRightTargets() {
        CombatUnit gil = unit("P_0", TANKY, kit(3, 425024));
        CombatUnit divine = unit("P_4", TANKY, NO_SKILL, NO_SKILL, null, Faction.DIVINE, HeroRole.TANK, false, "sanim_1");
        CombatUnit other = unit("P_7", TANKY, null);
        CombatUnit foe = unit("E_0", TANKY, kit(3, 545064));
        BattleReportDto r = fight(List.of(gil, divine, other), List.of(foe));
        assertEquals(1_200L, gil.getEffectiveAtk());
        assertEquals(1_100L, divine.getEffectiveAtk());
        assertEquals(1_000L, other.getEffectiveAtk());
        assertEquals(1.70, gil.getEffectiveCritDamage(), 1e-6);
        assertEquals(3, applied(r, 1, StatusEffectType.ATK_DOWN).size());
        double early = r.events().stream().filter(e -> e.round() <= 2 && e.type() == BattleEventType.BASIC_ATTACK
                && "P_7".equals(e.actorUnitId())).mapToLong(BattleEventDto::amount).average().orElseThrow();
        double late = r.events().stream().filter(e -> e.round() >= 3 && e.type() == BattleEventType.BASIC_ATTACK
                && "P_7".equals(e.actorUnitId())).mapToLong(BattleEventDto::amount).average().orElseThrow();
        assertEquals(0.80, early / late, 0.05);
    }

    @Test
    void luffyBecomesPirateKingOnlyWithIshtarOrTohka() {
        CombatUnit alone = unit("P_0", TANKY, kit(3, 415184, 415182));
        fight(List.of(alone), List.of(unit("E_0", TANKY, null)));
        assertEquals(0.15, alone.getEffectiveDamageBonus(), 1e-6);
        CombatUnit king = unit("P_0", TANKY, kit(3, 415184));
        CombatUnit tohka = unit("P_4", TANKY, NO_SKILL, NO_SKILL, null, Faction.DIVINE, HeroRole.DPS, false, "sanim_415141");
        BattleReportDto r = fight(List.of(king, tohka), List.of(unit("E_0", TANKY, null)));
        assertEquals(0.23, king.getEffectiveDamageBonus(), 1e-6);
        assertEquals(1, applied(r, 1, StatusEffectType.PIRATE_KING).size());
    }

    @Test
    void tohkaReleasesPowerWhenSheIsNotTheFastest() {
        CombatUnit slow = unit("P_0", TANKY, kit(3, 415144));
        fight(List.of(slow, unit("P_4", FAST, null)), List.of(unit("E_0", TANKY, null)));
        assertTrue(slow.activeStatusList().contains(StatusEffectType.DIVINE_RELEASE));
        assertEquals(0.25, slow.getEffectiveLifeSteal(), 1e-6);
        CombatUnit fast = unit("P_0", FAST, kit(3, 415144));
        fight(List.of(fast), List.of(unit("E_0", TANKY, null)));
        assertFalse(fast.activeStatusList().contains(StatusEffectType.DIVINE_RELEASE));
        assertEquals(0.0, fast.getEffectiveDamageBonus(), 1e-6, "phần cộng chỉ áp cho đòn vừa đánh");
    }

    @Test
    void yhwachSealsAlliesThenTakesTheirSouls() {
        CombatUnit y = unit("P_0", TANKY, NO_SKILL, attack(20), kit(3, 615034), Faction.CHAOS, HeroRole.CONTROL, true, "sanim_1");
        CombatUnit ally = unit("P_4", TANKY, null);
        BattleReportDto r = fight(List.of(y, ally), List.of(unit("E_0", TANKY, null)));
        assertEquals(List.of("P_4"), applied(r, 1, StatusEffectType.HOLY_SEAL).stream().map(BattleEventDto::targetUnitId).toList());
        assertTrue(ally.activeStatusList().contains(StatusEffectType.SOUL_TAKEN));
        assertFalse(ally.activeStatusList().contains(StatusEffectType.HOLY_SEAL));
        assertEquals(1_100L, y.getEffectiveAtk());
        assertEquals(950L, ally.getEffectiveAtk());
    }

    @Test
    void lowHpAndReviveBuffsTrigger() {
        HeroStatsDto weak = new HeroStatsDto(3_000, 1_000, 100, 50, 0.0, 1_000);
        BattleReportDto kaneki = fight(List.of(unit("P_0", weak, kit(1, 544013))), List.of(unit("E_0", TANKY, null)));
        assertEquals(1, kaneki.events().stream().filter(e -> e.appliedStatus() == StatusEffectType.LIFE_STEAL_UP).count());
        BattleReportDto akuma = fight(List.of(unit("P_0", weak, kit(3, 335083))), List.of(unit("E_0", TANKY, null)));
        List<BattleEventDto> revive = akuma.events().stream().filter(e -> e.type() == BattleEventType.HEAL).toList();
        assertEquals(1, revive.size());
        assertEquals(1_650L, revive.get(0).amount());
    }

    @Test
    void ishtarStacksTeamAttackAndDioSharesLifeSteal() {
        CombatUnit ishtar = unit("P_0", FAST, kit(3, 415124));
        CombatUnit ally = unit("P_4", TANKY, null);
        BattleReportDto r = fight(List.of(ishtar, ally), List.of(unit("E_0", TANKY, null)));
        assertEquals(1.60, ally.getEffectiveCritDamage(), 1e-6);
        assertEquals(1_120L, ally.getEffectiveAtk(), "2 lần tấn công trong hiệp cuối = 2 tầng 6%");
        assertTrue(r.events().stream().anyMatch(e -> e.appliedStatus() == StatusEffectType.CROWN));
        CombatUnit dio = unit("P_0", TANKY, kit(3, 625044));
        CombatUnit mate = unit("P_4", TANKY, null);
        fight(List.of(dio, mate), List.of(unit("E_0", TANKY, null)));
        assertEquals(0.20, mate.getEffectiveLifeSteal(), 1e-6);
        assertTrue(dio.activeStatusList().stream().filter(s -> s == StatusEffectType.HIGH).count() == 10);
        assertEquals(55, dio.getEffectiveSpd());
    }

    // ---------------- Rimuru: đối chiếu report_63501 và report_2075 trong APK ----------------

    private CombatUnit reserveRimuru(String side) {
        HeroStatsDto st = new HeroStatsDto(5_000_000, 3_000, 400, 50, 0.0, 1_000);
        CombatUnit u = unit(side + "_0", st, NO_SKILL, NO_SKILL, kit(3, 635014), Faction.CHAOS, HeroRole.TANK, false, "sanim_1");
        CombatUnit relief = new CombatUnit(side + "_RELIEF", side.equals("P"), -1, u.getTemplate(), 60, 1, 1, false, st, Map.of(), true, false);
        relief.setPassiveKit(kit(3, 635014));
        relief.setReinforcement(true);
        return relief;
    }

    private BattleReportDto fightWithReserve(List<CombatUnit> team, CombatUnit relief, List<CombatUnit> foes) {
        return engine.simulate(1, "T", "T", "bg", team, foes, NONE, NONE, 7L, null, null, null, null, relief);
    }

    private static List<Integer> rounds(BattleReportDto r, String actor, String target, StatusEffectType applied) {
        return r.events().stream().filter(e -> actor.equals(e.actorUnitId()) && target.equals(e.targetUnitId())
                && "Raphael".equals(e.skillName()) && e.appliedStatus() == applied).map(BattleEventDto::round).toList();
    }

    @Test
    void rimuruOnTheFieldOnlyGuardsTheTeamForTheFirstTwoRounds() {
        CombatUnit rimuru = unit("P_0", STRONG, NO_SKILL, NO_SKILL, kit(3, 635014), Faction.CHAOS, HeroRole.TANK, false, "sanim_1");
        BattleReportDto r = fight(List.of(rimuru, unit("P_4", TANKY, null)), List.of(unit("E_0", TANKY, null)));
        assertEquals(List.of(1), rounds(r, "P_0", "P_4", StatusEffectType.DAMAGE_REDUCTION));
        assertTrue(r.events().stream().noneMatch(e -> "P_0".equals(e.actorUnitId()) && e.type() == BattleEventType.HEAL), "Ở trong sân thì không hồi HP / hồi sinh");
        List<Long> taken = r.events().stream().filter(e -> "E_0".equals(e.actorUnitId()) && e.type() == BattleEventType.BASIC_ATTACK && !e.crit())
                .map(BattleEventDto::amount).toList();
        assertEquals(0.80, (double) taken.get(0) / taken.get(3), 0.06);
        assertEquals(0.80, (double) taken.get(1) / taken.get(3), 0.06);
        assertEquals(1.0, (double) taken.get(2) / taken.get(3), 0.06);
    }

    @Test
    void rimuruInReserveHealsAndBuffsEveryOtherRound() {
        CombatUnit dps = role("P_4", TANKY, HeroRole.DPS);
        CombatUnit tank = role("P_0", TANKY, HeroRole.TANK);
        BattleReportDto r = fightWithReserve(List.of(tank, dps), reserveRimuru("P"), List.of(unit("E_0", STRONG, null)));
        List<Integer> odd = List.of(1, 3, 5, 7, 9, 11, 13, 15);
        assertEquals(odd, rounds(r, "P_RELIEF", "P_4", StatusEffectType.ATK_UP));
        assertEquals(odd, rounds(r, "P_RELIEF", "P_0", StatusEffectType.DEF_UP));
        assertTrue(r.events().stream().noneMatch(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER));
        // 30% công 3.000 của Rimuru cộng thẳng; 30% thủ 400 của Rimuru cộng thẳng
        assertEquals(1_900L, dps.getEffectiveAtk());
        assertEquals(220L, tank.getEffectiveDef());
        // Hồi 3% HP tối đa
        assertTrue(r.events().stream().filter(e -> "P_RELIEF".equals(e.actorUnitId()) && "P_0".equals(e.targetUnitId()))
                .allMatch(e -> e.type() == BattleEventType.HEAL && e.amount() <= 150_000L));
    }

    @Test
    void rimuruRevivesFromReserveThenEntersOnTheNextDeath() {
        // Hiệp 2 gục → Rimuru hồi sinh, không vào sân; gục lần nữa → mới vào sân và cho cả đội Miễn S.Thương
        CombatUnit weak = role("P_0", new HeroStatsDto(1_500, 1_000, 100, 40, 0.0, 1_000), HeroRole.DPS);
        CombatUnit mate = role("P_4", TANKY, HeroRole.DPS);
        BattleReportDto r = fightWithReserve(List.of(weak, mate), reserveRimuru("P"), List.of(unit("E_0", TANKY, null)));
        List<Integer> deaths = r.events().stream().filter(e -> e.type() == BattleEventType.DEATH && "P_0".equals(e.targetUnitId()))
                .map(BattleEventDto::round).toList();
        List<BattleEventDto> revived = r.events().stream().filter(e -> e.type() == BattleEventType.HEAL && e.message().contains("hồi sinh")).toList();
        List<BattleEventDto> entered = r.events().stream().filter(e -> e.type() == BattleEventType.REINFORCEMENT_ENTER).toList();
        assertEquals(2, deaths.size(), deaths.toString());
        assertEquals(1, revived.size());
        assertEquals(1, entered.size());
        assertEquals(deaths.get(0) + 1, revived.get(0).round());
        assertEquals(1_500L, revived.get(0).targetHpAfter(), "158% công, không quá HP tối đa");
        assertEquals(deaths.get(1) + 1, entered.get(0).round());
        assertEquals(List.of(entered.get(0).round()), rounds(r, "P_RELIEF", "P_4", StatusEffectType.DAMAGE_REDUCTION));
        assertTrue(rounds(r, "P_RELIEF", "P_4", StatusEffectType.ATK_UP).stream().allMatch(n -> n < entered.get(0).round()), "Vào sân rồi thì thôi hỗ trợ");
    }

    @Test
    void rimuruReviveRestoresAtLeastAQuarterOfTheTargetsHp() {
        CombatUnit big = role("P_0", new HeroStatsDto(100_000, 10, 100, 40, 0.0, 1_000), HeroRole.TANK);
        CombatUnit mate = role("P_4", TANKY, HeroRole.DPS);
        CombatUnit hitter = unit("E_0", new HeroStatsDto(5_000_000, 65_000, 100, 60, 0.0, 1_000), null);
        BattleReportDto r = fightWithReserve(List.of(big, mate), reserveRimuru("P"), List.of(hitter));
        BattleEventDto up = r.events().stream().filter(e -> e.message().contains("hồi sinh với")).findFirst().orElseThrow();
        assertEquals(25_000L, up.targetHpAfter());
    }

    @Test
    void enemyRimuruAlsoSupportsFromReserve() {
        BattleReportDto r = engine.simulateVersus(1, "T", "T", "bg", List.of(unit("P_0", TANKY, null)), List.of(role("E_4", TANKY, HeroRole.DPS)),
                NONE, NONE, 7L, new CombatEngineService.SideLoadout(null, null, null, null, null),
                new CombatEngineService.SideLoadout(null, null, null, null, reserveRimuru("E")));
        assertEquals(1, rounds(r, "E_RELIEF", "E_4", StatusEffectType.ATK_UP).get(0));
    }

    // ---------------- nội tại tăng ST / gây hiệu ứng / phản ứng ----------------

    private static CombatUnit role(String id, HeroStatsDto st, HeroRole r) {
        return unit(id, st, NO_SKILL, NO_SKILL, null, Faction.SCIENCE, r, false, "sanim_1");
    }

    private double ratio(HeroPassiveKit k, HeroRole targetRole, int maxRound) {
        double[] avg = new double[2];
        for (int i = 0; i < 2; i++) {
            BattleReportDto r = fight(List.of(unit("P_0", TANKY, i == 0 ? k : null)), List.of(role("E_0", TANKY, targetRole)));
            avg[i] = r.events().stream().filter(e -> e.round() <= maxRound && e.type() == BattleEventType.BASIC_ATTACK
                    && "P_0".equals(e.actorUnitId())).mapToLong(BattleEventDto::amount).average().orElseThrow();
        }
        return avg[0] / avg[1];
    }

    private static List<BattleEventDto> named(BattleReportDto r, String actor, String name) {
        return r.events().stream().filter(e -> actor.equals(e.actorUnitId()) && name.equals(e.skillName())).toList();
    }

    private String name(int group) { return source.getSkillLevel(group / 10, group, 3).name(); }

    @Test
    void conditionalDamageBonusesMatchTheTarget() {
        assertEquals(1.25, ratio(kit(3, 125154), HeroRole.DPS, 15), 0.03);
        assertEquals(1.15, ratio(kit(3, 425154), HeroRole.DPS, 15), 0.03);
        assertEquals(1.20, ratio(kit(3, 515074), HeroRole.TANK, 15), 0.03);
        assertEquals(1.00, ratio(kit(3, 515074), HeroRole.DPS, 15), 0.03);
        assertEquals(1.15, ratio(kit(3, 515124), HeroRole.SUPPORT, 15), 0.03);
        assertEquals(1.00, ratio(kit(3, 515124), HeroRole.TANK, 15), 0.03);
        assertEquals(1.20, ratio(kit(3, 515154), HeroRole.DPS, 15), 0.03);
    }

    @Test
    void saitamaIsStrongerFirstAndSplashesOtherwise() {
        String label = name(115144);
        CombatUnit first = unit("P_0", FAST, kit(3, 115144));
        BattleReportDto a = fight(List.of(first, unit("P_4", TANKY, null)), List.of(unit("E_0", TANKY, null), unit("E_4", TANKY, null)));
        assertTrue(named(a, "P_0", label).stream().allMatch(e -> e.amount() == 0));
        assertEquals(0.0, first.getEffectiveDamageBonus(), 1e-6);
        BattleReportDto b = fight(List.of(unit("P_0", TANKY, kit(3, 115144)), unit("P_4", FAST, null)),
                List.of(unit("E_0", TANKY, null), unit("E_4", TANKY, null)));
        List<BattleEventDto> splash = named(b, "P_0", label);
        assertEquals(15, splash.size());
        assertTrue(splash.stream().allMatch(e -> "E_4".equals(e.targetUnitId())));
        assertEquals(0.80, splash.stream().mapToLong(BattleEventDto::amount).average().orElseThrow() / avgOf(b, "P_0"), 0.01);
    }

    private static double avgOf(BattleReportDto r, String actor) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && actor.equals(e.actorUnitId()))
                .mapToLong(BattleEventDto::amount).average().orElseThrow();
    }

    @Test
    void kurumiSplashesOnlyWithZayin() {
        CombatUnit kurumi = unit("P_0", TANKY, attack(30), NO_SKILL, kit(3, 425094), Faction.DEMON, HeroRole.CONTROL, true, "sanim_1");
        BattleReportDto r = fight(List.of(kurumi), List.of(unit("E_0", TANKY, null), unit("E_4", TANKY, null), unit("E_7", TANKY, null)));
        assertEquals(List.of(1, 1), named(r, "P_0", name(425094)).stream().map(BattleEventDto::round).toList());
    }

    @Test
    void onHitEffectsAreAttached() {
        record Case(int group, StatusEffectType type) {}
        for (Case c : List.of(new Case(445074, StatusEffectType.DEF_DOWN), new Case(524033, StatusEffectType.POISON),
                new Case(515094, StatusEffectType.YOKAI_MARK))) {
            BattleReportDto r = fight(List.of(unit("P_0", TANKY, kit(c.group() == 524033 ? 1 : 3, c.group()))), List.of(unit("E_0", TANKY, null)));
            assertTrue(r.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && e.appliedStatus() == c.type()
                    && "E_0".equals(e.targetUnitId())), c.toString());
        }
        BattleReportDto akuma = fight(List.of(unit("P_0", TANKY, kit(3, 335084))), List.of(unit("E_0", FAST, null)));
        List<BattleEventDto> ticks = akuma.events().stream().filter(e -> e.type() == BattleEventType.DOT_TICK).toList();
        assertFalse(ticks.isEmpty());
        assertTrue(ticks.stream().allMatch(e -> "E_0".equals(e.targetUnitId()) && e.amount() == 350_000L));
    }

    @Test
    void bigHitsAreCapped() {
        HeroStatsDto monster = new HeroStatsDto(5_000_000, 900_000, 100, 300, 0.0, 1_000);
        HeroStatsDto small = new HeroStatsDto(100_000, 1_000, 100, 50, 0.0, 1_000);
        for (int[] c : new int[][]{{435032, 30_000}, {425154, 40_000}}) {
            BattleReportDto r = fight(List.of(unit("P_0", small, kit(3, c[0]))), List.of(unit("E_0", monster, null)));
            BattleEventDto hit = r.events().stream().filter(e -> "P_0".equals(e.targetUnitId()) && e.type() == BattleEventType.BASIC_ATTACK)
                    .findFirst().orElseThrow();
            assertEquals(c[1], hit.amount());
            assertEquals(100_000 - c[1], hit.targetHpAfter());
        }
    }

    @Test
    void madokaAndIoriActOnBasicAttacks() {
        CombatUnit hurt = unit("P_0", TANKY, null);
        BattleReportDto r = fight(List.of(hurt, unit("P_4", TANKY, kit(3, 445084))), List.of(unit("E_0", TANKY, null)));
        List<BattleEventDto> heals = named(r, "P_4", name(445084));
        assertTrue(heals.size() >= 14);
        assertTrue(heals.stream().allMatch(e -> "P_0".equals(e.targetUnitId()) && e.amount() == 500));
        BattleReportDto iori = fight(List.of(unit("P_0", TANKY, kit(3, 515154))), List.of(unit("E_0", TANKY, null)));
        assertFalse(named(iori, "P_0", name(515154)).isEmpty());
    }

    private SkillDefinition active(long group) {
        int level = source.getSkillLevels(group / 10, group).stream().mapToInt(OriginalHeroSkillLevel::level).filter(l -> l <= 3).max().orElse(1);
        return adapter.compileActiveSkill(source.getSkillLevel(group / 10, group, level));
    }

    @Test
    void deathReactions() {
        HeroStatsDto weak = new HeroStatsDto(1_500, 1_000, 100, 40, 0.0, 1_000);
        HeroStatsDto killer = new HeroStatsDto(5_000_000, 5_000, 100, 300, 0.0, 1_000);
        // Belldandy
        CombatUnit hurt = unit("P_4", TANKY, null);
        hurt.applyDamage(1_000_000);
        BattleReportDto bell = fight(List.of(unit("P_0", weak, kit(3, 445064)), hurt), List.of(unit("E_0", TANKY, null)));
        assertEquals(List.of(2_410L), named(bell, "P_0", name(445064)).stream().map(BattleEventDto::amount).toList());
        // Sesshomaru: KN1 gắn ấn, mục tiêu chết thì cả đội hồi HP
        CombatUnit sess = unit("P_0", TANKY, active(515091), NO_SKILL, kit(3, 515094), Faction.DEMON, HeroRole.DPS, false, "sanim_1");
        CombatUnit mate = unit("P_4", TANKY, null);
        mate.applyDamage(1_000_000);
        BattleReportDto s = fight(List.of(sess, mate), List.of(unit("E_0", weak, null), unit("E_4", TANKY, null)));
        assertTrue(named(s, "P_0", name(515094)).stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "P_4".equals(e.targetUnitId())
                && e.amount() == 1_200));
        // Lelouch: Geass → Freyja đánh cả hàng địch còn lại
        CombatUnit lelouch = unit("P_0", killer, active(425151), NO_SKILL, kit(3, 425154), Faction.DIVINE, HeroRole.CONTROL, true, "sanim_1");
        BattleReportDto l = fight(List.of(lelouch, unit("P_4", TANKY, null)),
                List.of(unit("E_0", new HeroStatsDto(8_000, 1_000, 100, 40, 0.0, 1_000), null), unit("E_4", TANKY, null)));
        List<BattleEventDto> freyja = named(l, "P_0", name(425154));
        assertEquals(1, freyja.size());
        assertEquals("E_4", freyja.get(0).targetUnitId());
        assertEquals(BattleEventType.ULTIMATE, freyja.get(0).type());
    }

    @Test
    void dioFinishesWoundedEnemiesAndStealsAttackWithSkills() {
        CombatUnit dio = unit("P_0", TANKY, kit(3, 625044));
        CombatUnit foe = unit("E_0", FAST, null);
        foe.applyDamage(4_700_000);
        BattleReportDto r = fight(List.of(dio), List.of(foe));
        assertTrue(r.victory());
        assertEquals(1, r.totalRounds());
        assertTrue(named(r, "P_0", name(625044)).stream().anyMatch(e -> e.amount() == 400_000L));
        CombatUnit caster = unit("P_0", TANKY, attack(1), NO_SKILL, kit(3, 625044), Faction.CHAOS, HeroRole.TANK, false, "sanim_1");
        BattleReportDto c = fight(List.of(caster), List.of(unit("E_0", TANKY, null)));
        assertTrue(c.events().stream().anyMatch(e -> e.targetStatuses().contains(StatusEffectType.INNER_BLEED)
                && e.targetStatuses().contains(StatusEffectType.ATK_STOLEN)));
    }

    @Test
    void kaguyaHealsTheTeamAndDelaysDeath() {
        CombatUnit kaguya = unit("P_0", FAST, NO_SKILL, attack(30), kit(3, 645024), Faction.CHAOS, HeroRole.SUPPORT, true, "sanim_1");
        CombatUnit mate = unit("P_4", new HeroStatsDto(5_000, 1_000, 100, 40, 0.0, 1_000), null);
        mate.applyDamage(4_900);
        CombatUnit far = unit("P_7", TANKY, null);
        // Địch đánh thẳng vào người HP thấp nhất bằng chiêu 1
        SkillDefinition snipe = new SkillDefinition("Bắn", "", SkillTargetType.LOWEST_HP_ENEMY, 5.0, 0.0, null, 0.0, 2, 0.0,
                false, 0.0, 0.0, 1, 30, false, false, false, 1);
        CombatUnit foe = unit("E_0", TANKY, snipe, NO_SKILL, null, Faction.SCIENCE, HeroRole.DPS, false, "sanim_1");
        BattleReportDto r = fight(List.of(kaguya, mate, far), List.of(foe));
        assertEquals(2, applied(r, 1, StatusEffectType.DEATH_DELAY).size());
        BattleEventDto hit = r.events().stream().filter(e -> "Bắn".equals(e.skillName())).findFirst().orElseThrow();
        assertEquals("P_4", hit.targetUnitId());
        assertEquals(1L, hit.targetHpAfter());
        BattleEventDto death = r.events().stream().filter(e -> e.type() == BattleEventType.DEATH).findFirst().orElseThrow();
        assertEquals("P_4", death.targetUnitId());
        assertEquals(2, death.round());
        assertFalse(named(r, "P_0", name(645024)).stream().filter(e -> e.type() == BattleEventType.HEAL).toList().isEmpty());
    }

    @Test
    void leviForbidsRevival() {
        CombatUnit levi = unit("P_0", new HeroStatsDto(5_000_000, 9_000, 100, 300, 0.0, 1_000), NO_SKILL, attack(30),
                kit(8, 115134), Faction.SCIENCE, HeroRole.DPS, false, "sanim_1");
        CombatUnit akuma = unit("E_0", new HeroStatsDto(3_000, 1_000, 100, 40, 0.0, 1_000), kit(3, 335083));
        BattleReportDto banned = fight(List.of(levi), List.of(akuma));
        assertTrue(banned.events().stream().noneMatch(e -> e.type() == BattleEventType.HEAL));
    }

    @Test
    void kiritoAndAkameWorkWithBleeding() {
        SkillDefinition bleed = new SkillDefinition("Chảy", "", SkillTargetType.FRONT_SINGLE, 1.0, 0.0, StatusEffectType.BLEED, 1.0, 2, 0.35,
                false, 0.0, 0.0, 1, 1, false, false, false, 1);
        double[] tick = new double[2];
        for (int i = 0; i < 2; i++) {
            CombatUnit k = unit("P_0", TANKY, bleed, NO_SKILL, i == 0 ? kit(3, 315174) : null, Faction.COMBAT, HeroRole.DPS, false, "sanim_1");
            tick[i] = fight(List.of(k), List.of(unit("E_0", TANKY, null))).events().stream()
                    .filter(e -> e.type() == BattleEventType.DOT_TICK).findFirst().orElseThrow().amount();
        }
        assertEquals(150.0, tick[0] - tick[1], 1.0);
        long[] crits = new long[2];
        for (int i = 0; i < 2; i++) {
            CombatUnit k = unit("P_0", TANKY, bleed, NO_SKILL, i == 0 ? kit(3, 325164) : null, Faction.COMBAT, HeroRole.DPS, false, "sanim_1");
            crits[i] = fight(List.of(k), List.of(unit("E_0", TANKY, null))).events().stream()
                    .filter(e -> e.type() == BattleEventType.ACTIVE_SKILL && e.crit()).count();
        }
        assertEquals(0, crits[1]);
        assertTrue(crits[0] > 0);
    }

    @Test
    void activeSkillsThatSayDamageReductionGiveDamageReductionNotDefence() {
        double[][] cases = {{135093, 0.12}, {234053, 0.20}, {235083, 0.25}, {235093, 0.30}, {334053, 0.20}, {535051, 0.20}};
        for (double[] c : cases) {
            long g = (long) c[0];
            SkillDefinition s = adapter.compileActiveSkill(source.getSkillLevel(g / 10, g, 3));
            assertEquals(StatusEffectType.DAMAGE_REDUCTION, s.effectType(), g + " " + s.description());
            assertEquals(c[1], s.effectPower(), 1e-6, g + " " + s.description());
        }
        CombatUnit valkyrie = unit("P_0", TANKY, active(435011), NO_SKILL, null, Faction.DIVINE, HeroRole.TANK, false, "sanim_1");
        BattleReportDto r = fight(List.of(valkyrie), List.of(unit("E_0", TANKY, null)));
        assertFalse(applied(r, 1, StatusEffectType.DAMAGE_REDUCTION).isEmpty());
    }

    // ---------------- 11 nội tại trước đây chỉ làm gần đúng ----------------

    @Test
    void approximatedNumbersNowComeFromTheOriginalText() {
        assertEquals(List.of(1.0, 0.03, 0.30), kit(3, 145114).get(145114).v());
        assertEquals(List.of(0.60, 0.02, 0.0), kit(1, 145114).get(145114).v());
        assertEquals(List.of(0.10, 0.15), kit(3, 515084).get(515084).v());
        assertEquals(List.of(2.04), kit(3, 435013).get(435013).v());
        assertEquals(List.of(0.055), kit(8, 115124).get(115124).v());
        // Nội tại đã làm riêng không được tính thêm lần nữa theo từ khóa
        for (long hero : new long[]{11512, 14511, 21512, 22514, 31511, 31514, 32515, 34509, 51508}) {
            assertNull(adapter.compile(profiles.buildSyntheticProfile(hero, 200, 10, 0)).combatPassiveType(), "hero " + hero);
        }
    }

    @Test
    void mikasaGrowsWhenAttackedUpToTenMarks() {
        CombatUnit mikasa = unit("P_0", TANKY, kit(3, 115124));
        fight(List.of(mikasa), List.of(unit("E_0", TANKY, null)));
        assertEquals(10, mikasa.activeStatusList().stream().filter(s -> s == StatusEffectType.MIKASA_MARK).count());
        assertEquals(1_300L, mikasa.getEffectiveAtk());
        CombatUnit safe = unit("P_4", TANKY, kit(3, 115124));
        fight(List.of(unit("P_0", TANKY, null), safe), List.of(unit("E_0", TANKY, null)));
        assertEquals(1_000L, safe.getEffectiveAtk(), "không bị đánh thì không có tầng nào");
    }

    @Test
    void reiMarksRaiseHerAttackAndMakeTheTargetFragile() {
        CombatUnit rei = unit("P_0", TANKY, kit(3, 145114));
        CombatUnit foe = unit("E_0", TANKY, null);
        BattleReportDto r = fight(List.of(rei, unit("P_4", TANKY, null)), List.of(foe));
        assertEquals(10, foe.activeStatusList().stream().filter(s -> s == StatusEffectType.GOD_SLAYER_MARK).count());
        assertEquals(1_300L, rei.getEffectiveAtk());
        double early = basics(r, "P_4", 1, 2), late = basics(r, "P_4", 5, 15);
        assertEquals(1.30, late / early, 0.06);
    }

    private static double basics(BattleReportDto r, String actor, int from, int to) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && actor.equals(e.actorUnitId())
                && e.round() >= from && e.round() <= to).mapToLong(BattleEventDto::amount).average().orElseThrow();
    }

    @Test
    void asunaHuntsBleedingTargetsOnly() {
        CombatUnit asuna = unit("P_0", TANKY, kit(3, 315144));
        CombatUnit front = unit("E_0", TANKY, null);
        CombatUnit bleeding = unit("E_4", TANKY, null);
        front.applyStatus(StatusEffectType.DEF_DOWN, 99, 0.0);
        bleeding.applyStatus(StatusEffectType.BLEED, 99, 10.0);
        BattleReportDto r = fight(List.of(asuna), List.of(front, bleeding));
        assertTrue(r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.actorUnitId()))
                .allMatch(e -> "E_4".equals(e.targetUnitId())));
        assertEquals(1.20, ratioWithStatus(kit(3, 315144), StatusEffectType.BLEED), 0.03);
        assertEquals(1.00, ratioWithStatus(kit(3, 315144), StatusEffectType.DEF_DOWN), 0.03);
        assertEquals(1.20, ratioWithStatus(kit(3, 325154), StatusEffectType.BURN), 0.03);
        assertEquals(1.20, ratioWithStatus(kit(3, 224073), StatusEffectType.STUN), 0.03);
        assertEquals(1.00, ratioWithStatus(kit(3, 224073), StatusEffectType.BLEED), 0.03);
    }

    private double ratioWithStatus(HeroPassiveKit k, StatusEffectType status) {
        double[] avg = new double[2];
        for (int i = 0; i < 2; i++) {
            CombatUnit foe = unit("E_0", TANKY, null);
            foe.applyStatus(status, 99, 1.0e-9);
            avg[i] = basics(fight(List.of(unit("P_0", TANKY, i == 0 ? k : null)), List.of(foe)), "P_0", 1, 15);
        }
        return avg[0] / avg[1];
    }

    @Test
    void ichigoStacksAfterSkillsForTwoTurns() {
        CombatUnit ichigo = unit("P_0", TANKY, attack(1), NO_SKILL, kit(3, 215124), Faction.SCIENCE, HeroRole.DPS, false, "sanim_1");
        fight(List.of(ichigo), List.of(unit("E_0", TANKY, null)));
        assertEquals(1_120L, ichigo.getEffectiveAtk(), "mỗi lượt một lớp 12%, lớp của hiệp trước đã hết cuối hiệp này");
        CombatUnit basicOnly = unit("P_0", TANKY, kit(3, 215124));
        fight(List.of(basicOnly), List.of(unit("E_0", TANKY, null)));
        assertEquals(1_000L, basicOnly.getEffectiveAtk());
    }

    @Test
    void kenshiroDrainsSupportsOnly() {
        for (HeroRole role : List.of(HeroRole.SUPPORT, HeroRole.DPS)) {
            CombatUnit ken = unit("P_0", TANKY, kit(3, 315114));
            ken.applyDamage(1_000_000);
            BattleReportDto r = fight(List.of(ken), List.of(role("E_0", TANKY, role)));
            List<BattleEventDto> heals = named(r, "P_0", name(315114));
            if (role != HeroRole.SUPPORT) {
                assertTrue(heals.isEmpty());
                continue;
            }
            assertEquals(15, heals.size());
            assertEquals(0.50, heals.stream().mapToLong(BattleEventDto::amount).average().orElseThrow() / avgOf(r, "P_0"), 0.01);
        }
    }

    @Test
    void beerusGrowsWithEveryKill() {
        HeroStatsDto weak = new HeroStatsDto(500, 1_000, 100, 40, 0.0, 1_000);
        CombatUnit beerus = unit("P_0", TANKY, kit(3, 515084));
        beerus.applyDamage(2_000_000);
        BattleReportDto r = fight(List.of(beerus), List.of(unit("E_0", weak, null), unit("E_4", weak, null), unit("E_7", TANKY, null)));
        assertEquals(1_300L, beerus.getEffectiveAtk());
        assertEquals(List.of(500_000L, 500_000L), named(r, "P_0", name(515084)).stream()
                .filter(e -> e.type() == BattleEventType.HEAL).map(BattleEventDto::amount).toList());
    }

    @Test
    void tsunadeTurnsTeamCritsIntoHealing() {
        HeroStatsDto crit = new HeroStatsDto(5_000_000, 1_000, 100, 60, 0.85, 1_000);
        CombatUnit tsunade = unit("P_4", TANKY, kit(3, 345094));
        tsunade.applyDamage(1_000_000);
        CombatUnit striker = unit("P_0", crit, null);
        striker.applyDamage(1_000_000);
        BattleReportDto r = fight(List.of(striker, tsunade), List.of(unit("E_0", TANKY, null)));
        long crits = r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && e.crit() && e.actorUnitId().startsWith("P")).count();
        List<BattleEventDto> heals = named(r, "P_4", name(345094));
        assertTrue(crits > 5);
        assertEquals(crits * 2, heals.size());
        long firstCrit = r.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK && e.crit()).findFirst().orElseThrow().amount();
        assertEquals(firstCrit * 0.16, heals.get(0).amount(), 1.0);
    }

    @Test
    void valkyrieShieldsTheWeakestAllyByHerAttack() {
        CombatUnit hurt = unit("P_4", TANKY, null);
        hurt.applyDamage(1_000_000);
        BattleReportDto r = fight(List.of(unit("P_0", STRONG, kit(3, 435013)), hurt, unit("P_7", TANKY, null)), List.of(unit("E_0", TANKY, null)));
        List<BattleEventDto> shields = named(r, "P_0", name(435013));
        assertEquals(15, shields.size());
        assertEquals("P_4", shields.get(0).targetUnitId());
        assertEquals(6_120L, shields.get(0).amount());
        assertTrue(shields.stream().noneMatch(e -> "P_0".equals(e.targetUnitId())));
    }

    @Test
    void marisaOnlyGetsTheDamageBonus() {
        CombatUnit healthy = unit("E_0", TANKY, null), hurt = unit("E_0", TANKY, null);
        hurt.applyDamage(3_000_000);
        double a = basics(fight(List.of(unit("P_0", TANKY, kit(3, 225144))), List.of(healthy)), "P_0", 1, 15);
        double b = basics(fight(List.of(unit("P_0", TANKY, kit(3, 225144))), List.of(hurt)), "P_0", 1, 15);
        assertEquals(1.20, b / a, 0.03);
    }

    @Test
    void remainingCountersAndAstaFollowTheOriginalText() {
        OriginalHeroCombatProfileService.CombatProfileDto titania = null;
        for (int star = 10; titania == null; star--) {
            try { titania = profiles.buildSyntheticProfile(23508L, 200, star, 0); } catch (IllegalArgumentException ignored) { }
        }
        assertEquals(0.70, adapter.compile(titania).passiveCounterChance(), 1e-6);
        assertNull(adapter.compile(profiles.buildSyntheticProfile(51519L, 200, 13, 0)).combatPassiveType());
        var jotaro = adapter.compile(profiles.buildSyntheticProfile(23509L, 200, 10, 0));
        HeroStatsDto dodgy = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 0.0, 1.5, 1.0, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1_000);
        for (HeroRole role : List.of(HeroRole.DPS, HeroRole.TANK)) {
            HeroTemplate t = new HeroTemplate("J", "J", "", Faction.SCIENCE, HeroRole.DPS, Rarity.SSR, 1, 1, 1, 1, 0.0, "Đánh thường",
                    NO_SKILL, NO_SKILL, "", "", 0, 0, 0, 0, 0, jotaro.combatPassiveType(), jotaro.passive2Name(), jotaro.passive2Desc(),
                    jotaro.passive2Value(), "sanim_1", "#fff", "#fff");
            CombatUnit j = new CombatUnit("P_0", true, 0, t, 60, 2, 1, false, TANKY, Map.of(), true, false);
            j.setPassiveCounterChance(jotaro.passiveCounterChance());
            BattleReportDto r = fight(List.of(j), List.of(role("E_0", dodgy, role)));
            List<BattleEventDto> counters = named(r, "P_0", jotaro.passive2Name());
            assertEquals(15, counters.size(), "phản kích bỏ qua né");
            assertTrue(counters.stream().allMatch(e -> e.crit() == (role == HeroRole.DPS)));
        }
    }

    @Test
    void dioBasicAttackHuntsTheWeakestEnemyAndDrainsIt() {
        HeroPassiveKit k = adapter.buildPassiveKit(profiles.buildSyntheticProfile(62504L, 200, 13, 0));
        assertNotNull(k.get(625040), "đánh thường của DIO phải nằm trong kit dựng từ hồ sơ thật");
        assertNull(HeroPassiveKit.of(List.of(source.getSkillLevel(53516L, 535160L, 1))), "tướng khác vẫn đánh hàng trước");
        CombatUnit dio = unit("P_0", TANKY, k);
        CombatUnit front = unit("E_0", TANKY, null), weakBack = unit("E_7", TANKY, null);
        weakBack.applyDamage(3_000_000);
        BattleReportDto r = fight(List.of(dio), List.of(front, weakBack));
        assertTrue(r.events().stream().filter(e -> e.round() <= 3 && e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.actorUnitId()))
                .allMatch(e -> "E_7".equals(e.targetUnitId())));
        assertFalse(applied(r, 1, StatusEffectType.INNER_BLEED).isEmpty()
                && applied(r, 2, StatusEffectType.INNER_BLEED).isEmpty() && applied(r, 3, StatusEffectType.INNER_BLEED).isEmpty());
        List<BattleEventDto> ticks = r.events().stream().filter(e -> e.type() == BattleEventType.DOT_TICK).toList();
        assertFalse(ticks.isEmpty());
        assertTrue(ticks.stream().allMatch(e -> e.amount() == 350_000L), "7% HP tối đa của DIO");
    }

    @Test
    void dioExecutionHealsHimByTheWholeBlow() {
        CombatUnit dio = unit("P_0", TANKY, kit(3, 625044));
        dio.applyDamage(1_000_000);
        CombatUnit foe = unit("E_0", FAST, null); // ra tay trước nên bị trảm sát trước khi dính Nội thương
        foe.applyDamage(4_700_000);
        BattleReportDto r = fight(List.of(dio), List.of(foe));
        assertTrue(r.events().stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "P_0".equals(e.targetUnitId()) && e.amount() == 80_000L));
    }
}
