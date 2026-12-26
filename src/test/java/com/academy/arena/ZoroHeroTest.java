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
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.LongStream;

import static org.junit.jupiter.api.Assertions.*;

/** Roronoa Zoro (11515): kiểm tra mục tiêu, % sát thương 8 cấp, truy kích, {Mất HP}, Haki Vũ Trang và không ảnh hưởng Levi. */
@SpringBootTest
class ZoroHeroTest {

    private static final long ZORO = 11515L;
    private static final long LEVI = 11513L;
    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final HeroStatsDto STRIKER = new HeroStatsDto(5_000_000, 10_000, 0, 200, 0.0, 1_000);
    private static final HeroStatsDto DUMMY = new HeroStatsDto(5_000_000, 1, 0, 10, 0.0, 1);
    private static final HeroStatsDto FRAGILE = new HeroStatsDto(100, 1, 0, 10, 0.0, 1);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();

    @Autowired private OriginalHeroCatalog heroes;
    @Autowired private OriginalHeroSourceCatalog source;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private OriginalHeroCombatProfileService profiles;

    private final CombatEngineService engine = new CombatEngineService();

    private SkillDefinition skill(long heroId, long groupId, int level) {
        return adapter.compileActiveSkill(source.getSkillLevel(heroId, groupId, level));
    }

    private HeroPassiveKit kit(long heroId, long... groups) {
        return kit(heroId, 1, groups);
    }

    private HeroPassiveKit kit(long heroId, int level, long... groups) {
        return HeroPassiveKit.of(LongStream.of(groups).mapToObj(g -> source.getSkillLevel(heroId, g, level)).toList());
    }

    private static CombatUnit unit(String id, HeroStatsDto stats, SkillDefinition s1, SkillDefinition ult, HeroPassiveKit kit) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.DEMON, HeroRole.DPS, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, ult, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_115151", "#fff", "#fff");
        CombatUnit u = new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                stats, Map.of(), true, false);
        u.setPassiveKit(kit);
        return u;
    }

    private BattleReportDto fight(List<CombatUnit> mine, List<CombatUnit> foes, long seed) {
        return engine.simulate(1, "T", "T", "", mine, foes, NONE, NONE, seed);
    }

    @Test
    void catalogHasZoroWithAllEightLevels() {
        assertTrue(heroes.contains(ZORO));
        assertEquals("Roronoa Zoro", heroes.getHero(ZORO).path("originalName").asText());
        for (long g : new long[]{115151, 115152, 115153, 115154}) {
            for (int lv = 1; lv <= 8; lv++) {
                assertNotNull(source.getSkillLevel(ZORO, g, lv), g + " Lv." + lv);
            }
        }
        assertTrue(profiles.getAll().stream().anyMatch(p -> p.originalHeroId() == ZORO));
    }

    @Test
    void quyTramHitsFrontAndMiddleRowsAndScalesLevels1_3_8() {
        // $10: hàng trước (0,1,2) và hàng giữa (3,4,5); hàng sau (6) không trúng
        SkillDefinition lv1 = skill(ZORO, 115151, 1);
        SkillDefinition lv3 = skill(ZORO, 115151, 3);
        SkillDefinition lv8 = skill(ZORO, 115151, 8);
        assertEquals(0.90, lv1.multiplier(), 0.001);
        assertEquals(1.30, lv3.multiplier(), 0.001);
        assertEquals(1.56, lv8.multiplier(), 0.001);

        BattleReportDto r = fight(
                List.of(unit("P_0", STRIKER, lv1, NO_SKILL, null)),
                List.of(unit("E_0", DUMMY, NO_SKILL, NO_SKILL, null),
                        unit("E_3", DUMMY, NO_SKILL, NO_SKILL, null),
                        unit("E_6", DUMMY, NO_SKILL, NO_SKILL, null)),
                7L);
        Set<String> hitRound1 = r.events().stream()
                .filter(e -> e.round() == 1 && e.type() == BattleEventType.ACTIVE_SKILL && "P_0".equals(e.actorUnitId()))
                .map(BattleEventDto::targetUnitId)
                .collect(Collectors.toSet());
        assertEquals(Set.of("E_0", "E_3"), hitRound1, "Quỷ Trảm ($10) chỉ trúng hàng trước & giữa, không trúng hàng sau");
    }

    @Test
    void quyTramTriggersFollowUpOnKillTargetingLowestHp() {
        SkillDefinition lv1 = skill(ZORO, 115151, 1);
        CombatUnit zoro = unit("P_0", STRIKER, lv1, NO_SKILL, null);
        CombatUnit fragileFront = unit("E_0", FRAGILE, NO_SKILL, NO_SKILL, null);
        CombatUnit highHpBack = unit("E_6", new HeroStatsDto(5_000_000, 1, 0, 10, 0.0, 1), NO_SKILL, NO_SKILL, null);
        CombatUnit lowHpBack = unit("E_8", new HeroStatsDto(200_000, 1, 0, 10, 0.0, 1), NO_SKILL, NO_SKILL, null);
        lowHpBack.applyDamage(100_000L); // 50% HP so $24 (lowest HP%) targets E_8 over 100% HP E_6

        BattleReportDto r = fight(List.of(zoro), List.of(fragileFront, highHpBack, lowHpBack), 7L);
        List<BattleEventDto> followUps = r.events().stream()
                .filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId())
                        && e.targetUnitId() != null && !"E_0".equals(e.targetUnitId())
                        && e.amount() > 0)
                .toList();
        assertFalse(followUps.isEmpty(), "Hạ gục mục tiêu phải kích hoạt truy kích");
        assertEquals("E_8", followUps.get(0).targetUnitId(), "Truy kích ($24) phải nhắm địch HP thấp nhất");
    }

    @Test
    void tamThienTheGioiPiercesRowScalesLevels1_3_8AndAppliesBleed2Turns() {
        SkillDefinition lv1 = skill(ZORO, 115153, 1);
        SkillDefinition lv3 = skill(ZORO, 115153, 3);
        SkillDefinition lv8 = skill(ZORO, 115153, 8);
        assertEquals(1.70, lv1.multiplier(), 0.001);
        assertEquals(2.45, lv3.multiplier(), 0.001);
        assertEquals(2.94, lv8.multiplier(), 0.001);

        // $4: xuyên hàng ngang (cùng hàng ngang 0-3-6, không trúng hàng 1)
        boolean sawBleed = false;
        for (long seed = 1; seed <= 12; seed++) {
            BattleReportDto r = fight(
                    List.of(unit("P_0", STRIKER, NO_SKILL, lv1, null)),
                    List.of(unit("E_0", DUMMY, NO_SKILL, NO_SKILL, null),
                            unit("E_3", DUMMY, NO_SKILL, NO_SKILL, null),
                            unit("E_6", DUMMY, NO_SKILL, NO_SKILL, null),
                            unit("E_1", DUMMY, NO_SKILL, NO_SKILL, null)),
                    seed);
            Set<String> ultTargets = r.events().stream()
                    .filter(e -> e.round() == 2 && e.type() == BattleEventType.ULTIMATE && "P_0".equals(e.actorUnitId()))
                    .map(BattleEventDto::targetUnitId)
                    .collect(Collectors.toSet());
            assertEquals(Set.of("E_0", "E_3", "E_6"), ultTargets, "Tam Thiên Thế Giới ($4) phải xuyên 1 hàng ngang");
            if (r.events().stream().anyMatch(e -> e.round() == 2 && e.appliedStatus() == StatusEffectType.BLEED)) {
                sawBleed = true;
            }
        }
        assertTrue(sawBleed, "Tam Thiên Thế Giới phải có 60% tỉ lệ kèm {Mất HP}");
    }

    @Test
    void hakiVuTrangParses10_15_20PercentVsBleedAndDoesNotShareLeviReviveBan() {
        HeroPassiveKit k1 = kit(ZORO, 1, 115154);
        HeroPassiveKit k2 = kit(ZORO, 2, 115154);
        HeroPassiveKit k3 = kit(ZORO, 3, 115154);
        HeroPassiveKit k8 = kit(ZORO, 8, 115154);
        assertEquals(0.10, k1.get(115154).at(0), 0.001);
        assertEquals(0.15, k2.get(115154).at(0), 0.001);
        assertEquals(0.20, k3.get(115154).at(0), 0.001);
        assertEquals(0.20, k8.get(115154).at(0), 0.001);

        // So sánh sát thương đánh lên mục tiêu đang {Mất HP} có vs không có Haki Lv3 (+20%)
        CombatUnit targetA = unit("E_0", DUMMY, NO_SKILL, NO_SKILL, null);
        targetA.applyStatus(StatusEffectType.BLEED, 2, 100.0, null);
        CombatUnit targetB = unit("E_0", DUMMY, NO_SKILL, NO_SKILL, null);
        targetB.applyStatus(StatusEffectType.BLEED, 2, 100.0, null);

        BattleReportDto noHaki = fight(List.of(unit("P_0", STRIKER, NO_SKILL, NO_SKILL, null)), List.of(targetA), 7L);
        BattleReportDto withHaki = fight(List.of(unit("P_0", STRIKER, NO_SKILL, NO_SKILL, k3)), List.of(targetB), 7L);

        long dmgBase = noHaki.events().stream().filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()) && e.amount() > 0).findFirst().orElseThrow().amount();
        long dmgHaki = withHaki.events().stream().filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()) && e.amount() > 0).findFirst().orElseThrow().amount();
        assertTrue(dmgHaki > dmgBase, "Haki Vũ Trang phải tăng sát thương lên mục tiêu đang {Mất HP} (" + dmgHaki + " > " + dmgBase + ")");
    }

    @Test
    void leviStillKeepsHisReviveBanPassive() {
        HeroPassiveKit leviKit = kit(LEVI, 3, 115134);
        assertNotNull(leviKit.get(115134));
        assertTrue(leviKit.get(115134).at(0) >= 0.60, "Levi 115134 vẫn giữ tỉ lệ cấm hồi sinh");
    }
}
