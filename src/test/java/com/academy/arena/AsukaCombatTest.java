package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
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
import com.academy.arena.service.OriginalHeroSkillAdapter;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/** Asuka Langley 43517: Bạo tẩu (435173), Sứ Đồ Hóa (435174) và {Ấn Ký Sứ Đồ} (TAB_Buffer Type 132). */
class AsukaCombatTest {

    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();
    private static final long ASUKA_HP = 10_000_000L;

    private final CombatEngineService engine = new CombatEngineService();

    private static CombatUnit unit(String id, long hp, int spd, double crit) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.SCIENCE, HeroRole.TANK, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", NO_SKILL, NO_SKILL, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_1", "#fff", "#fff");
        return new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false,
                new HeroStatsDto(hp, 1_000, 0, spd, crit, 0.0, 1.50, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1_000), Map.of(), false, false);
    }

    /** Asuka với tỉ lệ gắn ấn ký riêng cho đòn Bạo tẩu và cho nội tại 4. */
    private static CombatUnit asuka(double berserkChance, double counterChance) {
        CombatUnit u = unit("P_0", ASUKA_HP, 300, 0);
        u.setTransformKit(new CombatUnit.TransformKitSpec(CombatUnit.TransformKind.ASUKA_BERSERK, true, "Bạo tẩu", "sanim_435171",
                "sanim_435171", 1.0, 99, 0, 0, 0, 0, 0, 0, 0, false, 0, null, null, 1.0, berserkChance, 0.03, 0.05, true,
                new CombatUnit.TransformPassive(0, 0, 0, counterChance, 0.01, 0.02)));
        return u;
    }

    private BattleReportDto fight(CombatUnit asuka, CombatUnit... foes) {
        return engine.simulate(1, "T", "T", "", new ArrayList<>(List.of(asuka)), new ArrayList<>(List.of(foes)), NONE, NONE, 7L);
    }

    private static CombatUnit[] dummies(double crit) {
        return new CombatUnit[]{unit("E_0", 900_000_000L, 50, crit), unit("E_1", 900_000_000L, 49, crit), unit("E_2", 900_000_000L, 48, crit)};
    }

    private static long marks(List<StatusEffectType> s) { return Collections.frequency(s, StatusEffectType.APOSTLE_MARK); }

    @Test
    void berserkUsesItsOwnLevelNotPassiveFourAndMarksAreVisible() {
        BattleReportDto r = fight(asuka(1.0, 0.0), dummies(0));
        assertTrue(r.events().stream().noneMatch(e -> e.round() == 1 && "Bạo tẩu".equals(e.skillName())), "hiệp 1 vẫn đánh thường");
        List<BattleEventDto> hits = r.events().stream().filter(e -> e.round() == 2 && e.type() == BattleEventType.BASIC_ATTACK
                && "Bạo tẩu".equals(e.skillName())).toList();
        assertEquals(3, hits.size());
        List<BattleEventDto> marked = r.events().stream().filter(e -> e.round() == 2 && e.appliedStatus() == StatusEffectType.APOSTLE_MARK).toList();
        assertEquals(3, marked.size(), "nội tại 4 bằng 0% thì Bạo tẩu vẫn gắn đủ");
        for (BattleEventDto e : marked) assertEquals(1, marks(e.targetStatuses()));
    }

    @Test
    void eightStacksExplodeBeforeTheNextBerserkHitForFivePercentPerStack() {
        BattleReportDto r = fight(asuka(1.0, 0.0), dummies(0));
        // hiệp 2 → 9 đủ 8 tầng, hiệp 10 kích nổ trước đòn đánh rồi gắn lại 1 tầng
        assertTrue(r.events().stream().noneMatch(e -> e.round() < 10 && "Ấn Ký Sứ Đồ".equals(e.skillName()) && e.amount() > 0));
        List<BattleEventDto> r10 = r.events().stream().filter(e -> e.round() == 10 && "P_0".equals(e.actorUnitId())).toList();
        List<BattleEventDto> booms = r10.stream().filter(e -> "Ấn Ký Sứ Đồ".equals(e.skillName()) && e.amount() > 0).toList();
        assertEquals(3, booms.size());
        for (BattleEventDto e : booms) assertEquals(ASUKA_HP * 0.05 * 8, e.amount(), 1.0);
        int lastBoom = r10.indexOf(booms.get(2));
        int firstHit = r10.indexOf(r10.stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK).findFirst().orElseThrow());
        assertTrue(lastBoom < firstHit, "nổ trước khi đánh, không cắt ngang loạt đòn");
    }

    @Test
    void counterMarksStackToTenWithoutSelfDetonation() {
        CombatUnit a = asuka(0.0, 1.0);
        BattleReportDto r = fight(a, unit("E_0", 900_000_000L, 350, 0));
        List<BattleEventDto> marked = r.events().stream().filter(e -> e.appliedStatus() == StatusEffectType.APOSTLE_MARK).toList();
        assertFalse(marked.isEmpty());
        assertTrue(marks(marked.get(0).targetStatuses()) == 1 && "E_0".equals(marked.get(0).targetUnitId()));
        CombatUnit m = unit("E_5", 1_000, 1, 0);
        for (int i = 0; i < 15; i++) m.addApostleMark(a, 0.01, 0.02);
        assertEquals(10, m.getApostleMarkStacks());
    }

    @Test
    void criticalHitExplodesMarks() {
        CombatUnit a = asuka(0.0, 1.0);
        CombatUnit ally = unit("P_1", ASUKA_HP, 200, 1.0);
        CombatUnit foe = unit("E_0", 900_000_000L, 350, 0);
        foe.addApostleMark(a, 0.02, 0.05);
        BattleReportDto r = engine.simulate(1, "T", "T", "", new ArrayList<>(List.of(a, ally)), new ArrayList<>(List.of(foe)), NONE, NONE, 7L);
        assertTrue(r.events().stream().anyMatch(e -> e.round() == 1 && "P_1".equals(e.actorUnitId())
                && "Ấn Ký Sứ Đồ".equals(e.skillName()) && e.amount() >= ASUKA_HP * 0.05));
    }
}
