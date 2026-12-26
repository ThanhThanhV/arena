package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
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

/** Naruto (51518): kỹ năng chạy từ script gốc, hai nội tại gắn đầu hiệp. */
@SpringBootTest
class NarutoHeroTest {

    private static final long NARUTO = 51518L;
    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto TANKY = new HeroStatsDto(5_000_000, 1_000, 100, 50, 0.0, 1_000);
    private static final HeroStatsDto WEAK = new HeroStatsDto(100, 1, 1, 10, 0.0, 1);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    @Autowired private OriginalHeroCatalog heroes;
    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private HeroPassiveKit kit(int level) {
        return HeroPassiveKit.of(LongStream.of(515182, 515184).mapToObj(g -> source.getSkillLevel(NARUTO, g, level)).toList());
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, HeroPassiveKit kit) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_515181", "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, Map.of(), true, false);
        u.setPassiveKit(kit);
        return u;
    }

    private BattleReportDto fight(List<CombatUnit> mine, List<CombatUnit> foes) {
        return engine.simulate(1, "T", "T", "", mine, foes, NONE, NONE, 7L);
    }

    private static List<BattleEventDto> applied(BattleReportDto r, int round, StatusEffectType type) {
        return r.events().stream().filter(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && e.round() == round
                && e.appliedStatus() == type).toList();
    }

    @Test
    void catalogHasTheHeroWithEveryLevel() {
        assertTrue(heroes.contains(NARUTO));
        assertEquals("Uzumaki Naruto", heroes.getHero(NARUTO).path("name").asText());
        for (long g : new long[]{515181, 515182, 515183, 515184}) {
            for (int lv = 1; lv <= 8; lv++) assertNotNull(source.getSkillLevel(NARUTO, g, lv), g + " Lv." + lv);
        }
        assertTrue(profiles.getAll().stream().anyMatch(p -> p.originalHeroId() == NARUTO));
    }

    @Test
    void sageModeOpensOnceForTheTeamAndBurnsEveryFoeFromLevelTwo() {
        BattleReportDto r = fight(List.of(unit("P_1", TANKY, NO_SKILL, NO_SKILL, kit(3)), unit("P_2", TANKY, NO_SKILL, NO_SKILL, null)),
                List.of(unit("E_1", TANKY, NO_SKILL, NO_SKILL, null), unit("E_2", TANKY, NO_SKILL, NO_SKILL, null)));
        assertEquals(2, applied(r, 1, StatusEffectType.SAGE_MODE).size());
        assertEquals(2, applied(r, 1, StatusEffectType.BURN).size());
        assertEquals(0, applied(r, 2, StatusEffectType.SAGE_MODE).size());

        BattleReportDto low = fight(List.of(unit("P_1", TANKY, NO_SKILL, NO_SKILL, kit(1))), List.of(unit("E_1", TANKY, NO_SKILL, NO_SKILL, null)));
        assertEquals(1, applied(low, 1, StatusEffectType.SAGE_MODE).size());
        assertEquals(0, applied(low, 1, StatusEffectType.BURN).size());
    }

    @Test
    void tailedCloakStacksEachRoundFromLevelThree() {
        BattleReportDto r = fight(List.of(unit("P_1", TANKY, NO_SKILL, NO_SKILL, kit(3))), List.of(unit("E_1", TANKY, NO_SKILL, NO_SKILL, null)));
        for (int round = 1; round <= 5; round++) assertEquals(1, applied(r, round, StatusEffectType.TAILED_CLOAK).size());
        // Đủ 5 tầng: +10% công (cộng với 20% của Tiên Nhân) và +10% ST vật lý, so với bản chỉ có Tiên Nhân
        HeroPassiveKit sageOnly = HeroPassiveKit.of(List.of(source.getSkillLevel(NARUTO, 515184, 3)));
        BattleReportDto plain = fight(List.of(unit("P_1", TANKY, NO_SKILL, NO_SKILL, sageOnly)), List.of(unit("E_1", TANKY, NO_SKILL, NO_SKILL, null)));
        assertEquals(1.30 / 1.20 * 1.10, lateBasic(r) / lateBasic(plain), 0.05);

        BattleReportDto low = fight(List.of(unit("P_1", TANKY, NO_SKILL, NO_SKILL, kit(2))), List.of(unit("E_1", TANKY, NO_SKILL, NO_SKILL, null)));
        assertEquals(0, applied(low, 1, StatusEffectType.TAILED_CLOAK).size());
    }

    /** Trung bình đánh thường từ hiệp 5, để dao động ±5% mỗi đòn không làm lệch. */
    private static double lateBasic(BattleReportDto r) {
        return r.events().stream().filter(e -> e.round() >= 5 && e.type() == BattleEventType.BASIC_ATTACK && "P_1".equals(e.actorUnitId()))
                .mapToLong(BattleEventDto::amount).average().orElseThrow();
    }

    @Test
    void rasenganChasesAnotherFoeAfterAKill() {
        var row = source.getSkillLevel(NARUTO, 515181, 3);
        assertNotNull(row);
        SkillDefinition rasengan = adapter.compileActiveSkill(row);
        BattleReportDto r = fight(List.of(unit("P_1", TANKY, rasengan, NO_SKILL, null)),
                List.of(unit("E_1", WEAK, NO_SKILL, NO_SKILL, null), unit("E_2", TANKY, NO_SKILL, NO_SKILL, null)));
        assertTrue(r.events().stream().anyMatch(e -> e.type() == BattleEventType.ACTIVE_SKILL && "Rasengan".equals(e.skillName())));
        assertTrue(r.events().stream().anyMatch(e -> "E_2".equals(e.targetUnitId()) && String.valueOf(e.message()).contains("Truy")), "phải có truy kích");
    }
}
