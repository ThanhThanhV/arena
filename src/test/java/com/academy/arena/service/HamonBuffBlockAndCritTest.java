package com.academy.arena.service;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.HeroStatsDto;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.Stream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Thẻ Hamon {Triệt tiêu} ở mọi cấp, trần bạo kích áp sau kháng bạo (Q83), Vũ Khí Độc Quyền Orihime Bậc 2. */
class HamonBuffBlockAndCritTest {

    private static final long DISK_ATK = 10_000L;

    private final CombatEngineService engine = new CombatEngineService();
    private final SkillScriptRunner runner = new SkillScriptRunner(engine);

    /** Thẻ 3910–3950 = sao 1–5, 3951–3955 = tiến hóa 1–5. pct: % công Duel Disk; layers: số buff bị nuốt; targets: số mục tiêu. */
    @ParameterizedTest(name = "thẻ {0}: {1}% ST, tỉ lệ {2}%, {3} tầng, {4} mục tiêu")
    @CsvSource({
            "3910, 190,  60, 1, 1, false", "3920, 243,  70, 1, 1, false", "3930, 312,  80, 1, 1, false",
            "3940, 399,  90, 1, 1, false", "3950, 510, 100, 2, 1, false",
            "3951, 110, 100, 2, 1, true", "3952, 118, 100, 2, 1, true", "3953, 126, 100, 2, 1, true",
            "3954, 134, 100, 2, 2, true", "3955, 142, 100, 2, 2, true"})
    void everyHamonLevelFollowsItsTableRow(int card, int pct, int chance, int layers, int targets, boolean trueDamage) {
        int casts = 2_000;
        int landed = 0;
        for (int seed = 0; seed < casts; seed++) {
            List<CombatUnit> foes = team("E_", 1_000);
            List<BattleEventDto> events = castHamon(card, foes, seed);
            List<BattleEventDto> hits = events.stream().filter(e -> e.type() == BattleEventType.ACTIVE_SKILL).toList();
            assertEquals(4, hits.size(), "Đánh toàn thể địch");
            long raw = DISK_ATK * pct / 100;
            for (BattleEventDto h : hits) assertEquals(trueDamage ? raw : raw / 2, h.amount(), 1.0, "ST thực bỏ qua 1.000 thủ");

            List<CombatUnit> marked = foes.stream().filter(f -> f.hasStatus(StatusEffectType.BUFF_BLOCK)).toList();
            if (marked.isEmpty()) continue;
            landed++;
            assertEquals(foes.subList(0, targets), marked, "Chỉ gắn lên mục tiêu công cao nhất");
            for (CombatUnit f : marked) {
                long atk = f.getEffectiveAtk();
                for (int i = 1; i <= layers; i++) {
                    assertFalse(f.applyStatus(StatusEffectType.ATK_UP, 2, 0.30), "Buff thứ " + i + " bị nuốt");
                    assertEquals(atk, f.getEffectiveAtk());
                }
                assertFalse(f.hasStatus(StatusEffectType.BUFF_BLOCK), "Hết tầng thì mất dấu");
                assertTrue(f.applyStatus(StatusEffectType.ATK_UP, 2, 0.30));
                assertEquals(Math.round(atk * 1.3), f.getEffectiveAtk());
            }
        }
        assertEquals(chance / 100.0, (double) landed / casts, chance == 100 ? 0.0 : 0.035);
    }

    @Test
    void blockCoversEveryWayABuffIsAppliedButNotOtherEffects() {
        CombatUnit u = blocked(3950);
        assertTrue(u.applyStatus(StatusEffectType.ATK_DOWN, 2, 0.10), "Debuff không bị nuốt");
        assertTrue(u.applyStatus(StatusEffectType.ACC_UP, 2, 0.10), "Loại buff ngoài danh sách của bảng gốc vẫn vào");
        assertTrue(u.hasStatus(StatusEffectType.BUFF_BLOCK));
        assertFalse(u.addTimedMod(StatusEffectType.CRIT_UP, "EX", 0.10, 2, 1));
        assertFalse(u.applyShield(500L, 2));
        assertEquals(0L, u.getShield());
        assertFalse(u.hasStatus(StatusEffectType.BUFF_BLOCK));

        u = blocked(3950);
        assertFalse(u.putAura("A", StatusEffectType.ATK_UP, 1, Map.of(CombatUnit.Stat.ATK, 0.08), 5));
        assertFalse(u.hasAura("A"));
        assertTrue(u.putAura("B", null, 1, Map.of(CombatUnit.Stat.DMG, 0.10), 1), "Phần cộng ẩn không tính là buff");
    }

    @Test
    void blockCannotBeCleansedAndEndsWithTheRound() {
        CombatUnit u = blocked(3910);
        u.cleanseDebuffs(99);
        assertTrue(u.hasStatus(StatusEffectType.BUFF_BLOCK));
        u.tickStatusesEndOfRound();
        assertFalse(u.hasStatus(StatusEffectType.BUFF_BLOCK));
        assertTrue(u.applyStatus(StatusEffectType.ATK_UP, 2, 0.30));
    }

    /** Belldandy 445061 Lv.8: +30% công rồi +24% bạo cho Chiến Binh; thẻ sao thấp nuốt buff công, từ 5 sao nuốt cả hai. */
    @ParameterizedTest
    @CsvSource({"3910, 1000, 0.24", "3950, 1000, 0.0", "3955, 1000, 0.0"})
    void belldandyBuffsAreSwallowedInOrder(int card, long atk, double crit) {
        List<CombatUnit> allies = team("P_", 0);
        CombatUnit top = allies.get(0);
        marked(card, allies);
        List<BattleEventDto> events = castHero("$41#44506180&44506180", allies.get(3), allies, List.of());
        assertEquals(atk, top.getEffectiveAtk());
        assertEquals(crit, top.getEffectiveCritRate(), 1e-9);
        assertTrue(events.stream().filter(e -> top.getUnitId().equals(e.targetUnitId())).findFirst().orElseThrow()
                .message().contains("[Triệt Tiêu Buff!]"));
    }

    // ---------- Bạo kích ----------

    @Test
    void critResistIsSubtractedBeforeTheCap() {
        assertEquals(0.81, critFrequency(1.41, 0.60), 0.01, "141% − 60%, trước đây còn 35%");
        assertEquals(0.61, critFrequency(1.21, 0.60), 0.01);
        assertEquals(0.87, critFrequency(1.21, 0.34), 0.01);
        assertEquals(0.95, critFrequency(1.41, 0.34), 0.01, "Trần 95% áp sau cùng");
        assertEquals(0.95, critFrequency(1.00, 0.0), 0.01, "100% cũng không chắc chắn bạo");
        assertEquals(0.30, critFrequency(0.50, 0.20), 0.01, "Dưới trần thì như cũ");
    }

    /** Chỉ số ngoài trận cũng giữ phần vượt 95% để bù kháng bạo; lực chiến gần như không đổi (1% bạo = 5 điểm). */
    @Test
    void statsOutsideBattleKeepTheCritOverflow() {
        StatCalculatorService stats = new StatCalculatorService();
        HeroStatsDto base = new HeroStatsDto(1_000, 1_000, 0, 90, 0.90, 10_000);
        HeroStatsDto boosted = new OriginalHeroStatCalculatorService(null, null, stats).applyOriginalAttrMap(base, Map.of(102, 3_000L), false);
        assertEquals(1.20, boosted.critRate(), 1e-9);
        assertEquals(150L, boosted.combatPower() - base.combatPower());
    }

    private double critFrequency(double rate, double resist) {
        CombatUnit a = unit("P_0", HeroRole.DPS, 1_000, 0, rate, 0.0);
        CombatUnit t = unit("E_0", HeroRole.TANK, 1_000, 0, 0.0, resist);
        link(List.of(a), List.of(t));
        Random rng = new Random(5);
        int n = 40_000, crits = 0;
        for (int i = 0; i < n; i++) if (engine.computeDamage(a, t, 1.0, false, rng).crit()) crits++;
        return (double) crits / n;
    }

    // ---------- Orihime ----------

    /** 445161 Lv.8: +24% bạo cho 1 đồng đội; Bậc 2 mở thành 3 đồng đội công cao nhất, mỗi người đúng một buff 24%. */
    @Test
    void orihimeWeaponWidensTheSameCritBuffToThreeAllies() {
        for (boolean weapon : new boolean[]{false, true}) {
            List<CombatUnit> allies = team("P_", 0);
            CombatUnit orihime = allies.get(3);
            if (weapon) orihime.setExpansionSkills(new OriginalHeroExpansionService.CombatExtras(Map.of(), 0.0, List.of(14451621)));
            castHero("($17#44516180&44516180)($44|#44516181)($38|?44516181)", orihime, allies, team("E_", 0));
            List<Double> crit = allies.stream().map(CombatUnit::getEffectiveCritRate).toList();
            assertEquals(weapon ? List.of(0.24, 0.24, 0.24, 0.0) : List.of(0.24, 0.0, 0.0, 0.0), crit);
        }
    }

    // ---------- Dựng trận ----------

    private List<BattleEventDto> castHero(String script, CombatUnit actor, List<CombatUnit> allies, List<CombatUnit> foes) {
        link(allies, foes);
        SkillDefinition skill = OriginalHeroSkillAdapter.unavailableSkill().withScript(script);
        List<BattleEventDto> events = new ArrayList<>();
        actor.setCastEffect(actor.exclusiveCastEffect(false));
        runner.castSkill(1, actor, skill, false, allies, foes, new Random(3), events, 1.0);
        actor.setCastEffect(null);
        return events;
    }

    private List<BattleEventDto> castHamon(int card, List<CombatUnit> foes, long seed) {
        List<CombatUnit> casters = team("P_", 0);
        link(casters, foes);
        CombatScript.Skill skill = CombatScript.cardSkill(card);
        List<BattleEventDto> events = new ArrayList<>();
        runner.castExternal(1, new ScriptBuffs.Source(null, DISK_ATK, 500_000, 1_000), skill.script(), casters, foes, new Random(seed * 7919L), events,
                (target, kind, amount, applied, crit, counter, msg, hits, out) -> out.add(new BattleEventDto(1, kind, "X", target.getUnitId(),
                        skill.name(), amount, target.getShield(), target.getCurrentHp(), 0, 0, crit, counter, applied, List.of(), List.of(), msg)));
        return events;
    }

    private void marked(int card, List<CombatUnit> team) {
        for (long seed = 1; !team.get(0).hasStatus(StatusEffectType.BUFF_BLOCK); seed++) castHamon(card, team, seed);
    }

    private CombatUnit blocked(int card) {
        List<CombatUnit> team = team("E_", 0);
        marked(card, team);
        return team.get(0);
    }

    private static void link(List<CombatUnit> allies, List<CombatUnit> foes) {
        Stream.of(allies, foes).forEach(side -> side.forEach(u -> {
            u.setTeam(side);
            u.setOpponents(side == allies ? foes : allies);
        }));
    }

    /** Công giảm dần 1.000 / 900 / 800 / 700; người đầu là Chiến Binh. */
    private static List<CombatUnit> team(String side, long def) {
        return List.of(unit(side + "0", HeroRole.DPS, 1_000, def, 0.0, 0.0), unit(side + "1", HeroRole.TANK, 900, def, 0.0, 0.0),
                unit(side + "4", HeroRole.CONTROL, 800, def, 0.0, 0.0), unit(side + "7", HeroRole.SUPPORT, 700, def, 0.0, 0.0));
    }

    private static CombatUnit unit(String id, HeroRole role, long atk, long def, double crit, double critResist) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.COMBAT, role, Rarity.SSR, 1, 1, 1, 1, 0.0, "Đánh thường",
                OriginalHeroSkillAdapter.unavailableSkill(), OriginalHeroSkillAdapter.unavailableSkill(), "", "", 0, 0, 0, 0, 0,
                null, "", "", 0, "sanim_1", "#fff", "#fff");
        HeroStatsDto stats = new HeroStatsDto(50_000_000, atk, def, 90, crit, critResist, 1.5, 1.0, 0, 0, 0, 0, 0, 0, 0, 0, 1_000);
        return new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false, stats, Map.of(), true, false);
    }
}
