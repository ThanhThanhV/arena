package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalC10Catalog.TreasureDef;
import com.academy.arena.domain.catalog.OriginalC10Catalog.TreasureProp;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;

/** Luật Bảo Khí gốc: chỉ số, 12 bộ, tẩy luyện và 8 kỹ năng bộ 4 món. */
class OriginalTreasureRulesTest {

    private final CombatEngineService engine = new CombatEngineService();
    private final GameCatalog heroes = new GameCatalog();
    private final OriginalC10Catalog catalog = new OriginalC10Catalog(new ObjectMapper());

    private RelicInstance relic(int configId) {
        RelicInstance r = new RelicInstance();
        r.setOriginalConfigId(configId);
        return r;
    }

    /** 4 món Hoàn Mỹ của một bộ. */
    private List<RelicInstance> suit(int type, int star) {
        List<RelicInstance> out = new ArrayList<>();
        for (int pos = 1; pos <= 4; pos++) out.add(relic((100 + type) * 1000 + 300 + star * 10 + pos));
        return out;
    }

    private TreasureSuitKit kit(int type, int star) {
        return TreasureSuitKit.of(catalog.treasureSkillIds(suit(type, star)), catalog);
    }

    @Test
    void suitUsesLowestStarAndAllTwelveSetsStaySeparate() {
        List<RelicInstance> mixed = suit(1, 4);
        mixed.set(3, relic(101314));
        assertThat(catalog.suitsOf(mixed)).singleElement().satisfies(s -> {
            assertThat(s.count()).isEqualTo(4);
            assertThat(s.star()).isEqualTo(1);
        });
        // Mộ Quang: 2 món +3% Thủ, 4 món thêm +3% ở 1 sao và +6% ở 4 sao
        assertThat(suitOnly(mixed).get(12)).isEqualTo(600L);
        assertThat(suitOnly(suit(1, 4)).get(12)).isEqualTo(900L);
        assertThat(catalog.suitsOf(List.of(relic(102311), relic(105312), relic(111313)))).hasSize(3);
        for (int type = 5; type <= 12; type++) {
            assertThat(catalog.treasureSkillIds(suit(type, 1))).containsExactly(12000 + type * 10 + 1);
            assertThat(catalog.treasureSkillIds(suit(type, 4)).size()).isEqualTo(type >= 9 ? 2 : 1);
        }
    }

    /** Bỏ phần cố định và ngẫu nhiên, chỉ còn hiệu quả bộ. */
    private Map<Integer, Long> suitOnly(List<RelicInstance> relics) {
        Map<Integer, Long> m = new java.util.HashMap<>(catalog.treasureAttrMap(relics));
        for (RelicInstance r : relics) {
            TreasureDef d = catalog.resolveTreasure(r);
            m.merge(d.baseAttType(), (long) -d.baseAttValue(), Long::sum);
            for (TreasureProp p : catalog.propsOf(r, d)) m.merge(catalog.getRandomAtt(p.id()).attType(), (long) -p.value(), Long::sum);
        }
        return m;
    }

    @Test
    void gradesHaveZeroOneTwoLinesAndLegacyRelicsKeepTheirLine() {
        Random rng = new Random(1);
        assertThat(catalog.rollTreasureProps(catalog.getTreasure(102111), rng)).isEmpty();
        assertThat(catalog.rollTreasureProps(catalog.getTreasure(102211), rng)).hasSize(1);
        List<TreasureProp> two = catalog.rollTreasureProps(catalog.getTreasure(102311), rng);
        assertThat(two).hasSize(2);
        assertThat(two.get(0).id()).isNotEqualTo(two.get(1).id());

        RelicInstance old = new RelicInstance();
        old.setSetType(RelicSetType.CRIMSON_FLAME);
        old.setSlotType(RelicSlotType.CHALICE);
        old.setGrade(RelicGrade.LEGENDARY);
        old.setStars(3);
        old.setSubStatType(11);
        old.setSubStatValue(catalog.getRandomAtt(204).attMax());
        TreasureDef def = catalog.resolveTreasure(old);
        List<TreasureProp> derived = catalog.propsOf(old, def);
        assertThat(derived).hasSize(2).isEqualTo(catalog.propsOf(old, def));
        assertThat(derived.get(0).id()).isEqualTo(204);
        assertThat(catalog.isMaxed(derived.get(0))).isTrue();
    }

    @Test
    void lockedWashKeepsTypeNeverDropsAndReachesMax() {
        TreasureDef def = catalog.getTreasure(105321);
        Random rng = new Random(7);
        List<TreasureProp> props = catalog.rollTreasureProps(def, rng);
        List<Integer> ids = props.stream().map(TreasureProp::id).toList();
        int washes = 0;
        while (!props.stream().allMatch(catalog::isMaxed) && washes < 80) {
            List<TreasureProp> next = catalog.washTreasureProps(def, props, Set.of(0, 1), rng);
            for (int i = 0; i < 2; i++) assertThat(next.get(i).value()).isGreaterThanOrEqualTo(props.get(i).value());
            props = next;
            washes++;
        }
        assertThat(props.stream().map(TreasureProp::id).toList()).isEqualTo(ids);
        assertThat(washes).isBetween(15, 30);
        for (int i = 0; i < 300; i++) {
            props = catalog.washTreasureProps(def, props, i % 2 == 0 ? Set.of() : Set.of(1), rng);
            assertThat(props.get(0).id()).isNotEqualTo(props.get(1).id());
            assertThat(OriginalC10Catalog.parseProps(OriginalC10Catalog.formatProps(props))).isEqualTo(props);
        }
    }

    // ------------------------------------------------------------------ trong trận

    private CombatUnit unit(String id, boolean player, HeroRole role, boolean healer, HeroStatsDto stats, TreasureSuitKit kit) {
        HeroTemplate t = heroes.getAllHeroes().stream().filter(h -> h.role() == role
                && (!healer || h.activeSkill1().healMultiplier() > 0.0 || h.ultimateSkill().healMultiplier() > 0.0)).findFirst().orElseThrow();
        CombatUnit u = new CombatUnit(id, player, 0, t, 30, 1, false, stats, Map.of());
        u.setTreasureSuitKit(kit);
        return u;
    }

    private List<BattleEventDto> fight(HeroRole role, boolean healer, double crit, TreasureSuitKit mine, HeroRole foeRole, TreasureSuitKit theirs) {
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        BattleReportDto rep = engine.simulate(1, "T", "T", "academy_courtyard",
                List.of(unit("P_0", true, role, healer, new HeroStatsDto(400_000, 3_000, 200, 200, crit, 10_000), mine)),
                List.of(unit("E_0", false, foeRole, false, new HeroStatsDto(400_000, 3_000, 200, 100, 0.0, 10_000), theirs)),
                none, none, 42L);
        return rep.events();
    }

    private static long firstHit(List<BattleEventDto> ev) {
        return ev.stream().filter(e -> "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0)
                .findFirst().orElseThrow().amount();
    }

    private static List<BattleEventDto> named(List<BattleEventDto> ev, String name) {
        return ev.stream().filter(e -> name.equals(e.skillName())).toList();
    }

    @Test
    void roleSetsAddDamageOnlyAgainstTheirRole() {
        long plain = firstHit(fight(HeroRole.DPS, false, 0, null, HeroRole.TANK, null));
        long vsTank = firstHit(fight(HeroRole.DPS, false, 0, kit(5, 4), HeroRole.TANK, null));
        long vsMage = firstHit(fight(HeroRole.DPS, false, 0, kit(6, 4), HeroRole.TANK, null));
        assertThat(vsTank / (double) plain).isBetween(1.079, 1.081);
        assertThat(vsMage).isEqualTo(plain);
    }

    @Test
    void reflectHitsBackForMaxHpAndRampingStopsAtFiveStacks() {
        List<BattleEventDto> ev = fight(HeroRole.DPS, false, 0, null, HeroRole.TANK, kit(9, 4));
        List<BattleEventDto> reflect = named(ev, "Volumen hydrargyrum");
        assertThat(reflect).isNotEmpty();
        assertThat(reflect.get(0).amount()).isEqualTo(Math.round(400_000 * 0.028));
        assertThat(reflect.get(0).targetUnitId()).isEqualTo("P_0");

        assertThat(named(fight(HeroRole.DPS, false, 0, kit(10, 4), HeroRole.TANK, null), "Vô Hạn Kiếm Chế")).hasSize(5);
    }

    @Test
    void gemBurstNeedsCritAndRespectsAttackCap() {
        assertThat(named(fight(HeroRole.DPS, false, 0, kit(11, 4), HeroRole.TANK, null), "Bảo Thạch Ma Thuật")).isEmpty();
        List<BattleEventDto> burst = named(fight(HeroRole.DPS, false, 0.85, kit(11, 4), HeroRole.TANK, null), "Bảo Thạch Ma Thuật");
        assertThat(burst).isNotEmpty();
        assertThat(burst.get(0).amount()).isLessThanOrEqualTo(32_000L).isPositive();
    }

    @Test
    void healingGrantsShield() {
        List<BattleEventDto> ev = fight(HeroRole.SUPPORT, true, 0, kit(12, 4), HeroRole.TANK, null);
        assertThat(named(ev, "Heaven's Feel")).isNotEmpty().allMatch(e -> e.shieldAfter() > 0);
    }
}
