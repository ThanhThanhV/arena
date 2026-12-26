package com.academy.arena;

import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.*;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.StatCalculatorService;
import org.junit.jupiter.api.DynamicTest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestFactory;

import java.util.ArrayList;
import java.util.EnumMap;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.function.Consumer;
import java.util.function.IntConsumer;
import java.util.function.ToDoubleFunction;
import java.util.stream.Stream;

import static com.academy.arena.domain.enums.TalentCode.*;
import static org.junit.jupiter.api.Assertions.*;

/**
 * TALENT-48: đánh trận thật cho đủ 48 thiên phú × 4 cấp và đo đúng con số của TAB_Skill 6109CCG / TAB_Trigger 1405..1561.
 * Tỉ lệ đo trên {@link #N} trận với seed cố định nên kết quả luôn giống nhau.
 */
class Talent48CombatTriggerTest {

    private static final int N = 1500;
    /** Lệch cho phép khi đo tỉ lệ (khoảng 4 độ lệch chuẩn). */
    private static final double ODDS = 0.055;
    private static final FactionAuraDto NONE = new FactionAuraDto("None", "", 0, 0, 0);
    private static final SkillDefinition NO_SKILL = OriginalHeroSkillAdapter.unavailableSkill();
    private static final long BIG = 100_000_000L;

    private final CombatEngineService engine = new CombatEngineService();
    private final Map<TalentCode, IntConsumer> checks = new EnumMap<>(TalentCode.class);

    // ---------------- khung ----------------

    /** hp, công, thủ, tốc, bạo, kháng bạo, chính xác, né, khống chế, kháng khống. */
    private static HeroStatsDto stats(long hp, long atk, long def, int spd, double crit, double accuracy, double dodge) {
        return new HeroStatsDto(hp, atk, def, spd, crit, 0.0, 1.50, accuracy, dodge, 0, 0, 0, 0, 0, 0, 0, 1_000);
    }

    private static HeroStatsDto attacker() { return stats(BIG, 10_000, 0, 300, 0, 1, 0); }

    private static HeroStatsDto dummy() { return stats(BIG, 10, 0, 50, 0, 1, 0); }

    private static CombatUnit unit(String id, HeroStatsDto s, boolean magic, SkillDefinition s1, Map<TalentCode, Integer> talents) {
        HeroTemplate t = new HeroTemplate("T_" + id, id, "", Faction.SCIENCE, magic ? HeroRole.CONTROL : HeroRole.DPS, Rarity.SSR,
                1, 1, 1, 1, 0.0, "Đánh thường", s1, NO_SKILL, "", "", 0, 0, 0, 0, 0, null, "", "", 0, "sanim_1", "#fff", "#fff");
        return new CombatUnit(id, id.startsWith("P"), Integer.parseInt(id.substring(2)), t, 60, 1, 1, false, s, talents, false, magic);
    }

    private static CombatUnit unit(String id, HeroStatsDto s, boolean magic, Map<TalentCode, Integer> talents) {
        return unit(id, s, magic, NO_SKILL, talents);
    }

    private BattleReportDto fight(long seed, List<CombatUnit> mine, List<CombatUnit> foes) {
        return engine.simulate(1, "T", "T", "", new ArrayList<>(mine), new ArrayList<>(foes), NONE, NONE, seed * 0x9E3779B97F4A7C15L); // Random với seed liền nhau cho số đầu tiên gần như trùng nhau
    }

    private static Stream<BattleEventDto> named(BattleReportDto r, TalentCode c, String target) {
        return r.events().stream().filter(e -> c.getDisplayName().equals(e.skillName()) && target.equals(e.targetUnitId()));
    }

    private static BattleEventDto basic(BattleReportDto r, String actor, int round) {
        return r.events().stream().filter(e -> e.round() == round && e.type() == BattleEventType.BASIC_ATTACK
                && actor.equals(e.actorUnitId())).findFirst().orElse(null);
    }

    /** Trung bình của một phép đo trên N trận; NaN = trận đó không tính. */
    private static double mean(java.util.function.LongToDoubleFunction f) {
        double sum = 0;
        int n = 0;
        for (long s = 1; s <= N; s++) {
            double v = f.applyAsDouble(s);
            if (!Double.isNaN(v)) { sum += v; n++; }
        }
        assertTrue(n > 20, "chỉ đo được " + n + " trận");
        return sum / n;
    }

    private static double odds(java.util.function.LongPredicate p) { return mean(s -> p.test(s) ? 1.0 : 0.0); }

    private double hit(long seed, boolean magic, Map<TalentCode, Integer> mine, Map<TalentCode, Integer> foe, int round,
                       HeroStatsDto a, HeroStatsDto d, Consumer<CombatUnit> prep) {
        CombatUnit p = unit("P_0", a, magic, mine);
        prep.accept(p);
        BattleEventDto e = basic(fight(seed, List.of(p), List.of(unit("E_0", d, false, foe))), "P_0", round);
        return e == null || e.amount() == 0 ? Double.NaN : e.amount();
    }

    /** ST đòn đánh thường ở hiệp `round`, trung bình, chia cho lực công 10.000. */
    private double dmg(boolean magic, Map<TalentCode, Integer> mine, Map<TalentCode, Integer> foe, int round) {
        return mean(s -> hit(s, magic, mine, foe, round, attacker(), dummy(), u -> { })) / 10_000.0;
    }

    private static void near(double expected, double actual, double tolerance, TalentCode c, int g) {
        assertEquals(expected, actual, tolerance, c.getDisplayName() + " cấp " + g);
    }

    private static double p(TalentCode c, int g) { return c.getPrimaryValue(g); }

    private static double s(TalentCode c, int g) { return c.getSecondaryValue(g); }

    /** Tướng P_0 máu giấy bị E_0 hạ ngay đòn đầu, P_4 đứng sau còn sống. */
    private BattleReportDto death(long seed, Map<TalentCode, Integer> victim, Map<TalentCode, Integer> killer) {
        return fight(seed, List.of(unit("P_0", stats(10_000, 10, 0, 40, 0, 1, 0), false, victim), unit("P_4", dummy(), false, Map.of())),
                List.of(unit("E_0", stats(BIG, 50_000, 0, 300, 0, 1, 0), false, killer)));
    }

    // ---------------- 48 thiên phú ----------------

    private void bonusAgainst(TalentCode mine, TalentCode theirs, ToDoubleFunction<Integer> bonus) {
        checks.put(mine, g -> {
            near(1.0 + bonus.applyAsDouble(g), dmg(false, Map.of(mine, g), Map.of(theirs, 1), 1), 0.01, mine, g);
            near(1.0, dmg(false, Map.of(mine, g), Map.of(), 1), 0.01, mine, g);
        });
    }

    private void onHitOdds(TalentCode c, StatusEffectType status, double value, int turns, ToDoubleFunction<Integer> odds) {
        checks.put(c, g -> near(odds.applyAsDouble(g), odds(seed -> {
            CombatUnit foe = unit("E_0", dummy(), false, Map.of());
            BattleReportDto r = fight(seed, List.of(unit("P_0", attacker(), false, Map.of(c, g))), List.of(foe));
            return named(r, c, "E_0").anyMatch(e -> e.round() == 1 && e.appliedStatus() == status);
        }), ODDS, c, g));
    }

    private void defineOffense() {
        checks.put(DAMAGE_AMP, g -> {
            near((1 + p(DAMAGE_AMP, g)) * (1 + s(DAMAGE_AMP, g) / 10_000), dmg(false, Map.of(DAMAGE_AMP, g), Map.of(), 1), 0.01, DAMAGE_AMP, g);
            near(1 + s(DAMAGE_AMP, g) / 10_000, dmg(true, Map.of(DAMAGE_AMP, g), Map.of(), 1), 0.01, DAMAGE_AMP, g);
        });
        checks.put(ARCANE_POWER, g -> {
            near((1 + p(ARCANE_POWER, g)) * (1 + s(ARCANE_POWER, g) / 10_000), dmg(true, Map.of(ARCANE_POWER, g), Map.of(), 1), 0.01, ARCANE_POWER, g);
            near(1 + s(ARCANE_POWER, g) / 10_000, dmg(false, Map.of(ARCANE_POWER, g), Map.of(), 1), 0.01, ARCANE_POWER, g);
        });
        checks.put(VALOR, g -> {
            near(1 + p(VALOR, g), dmg(false, Map.of(VALOR, g), Map.of(), 2), 0.01, VALOR, g);
            near(1.0, dmg(false, Map.of(VALOR, g), Map.of(), 3), 0.01, VALOR, g);
            near(1.0, dmg(true, Map.of(VALOR, g), Map.of(), 1), 0.01, VALOR, g);
        });
        checks.put(SOUL_FOCUS, g -> {
            near(1 + p(SOUL_FOCUS, g), dmg(true, Map.of(SOUL_FOCUS, g), Map.of(), 2), 0.01, SOUL_FOCUS, g);
            near(1.0, dmg(true, Map.of(SOUL_FOCUS, g), Map.of(), 3), 0.01, SOUL_FOCUS, g);
            near(1.0, dmg(false, Map.of(SOUL_FOCUS, g), Map.of(), 1), 0.01, SOUL_FOCUS, g);
        });
        checks.put(SHOCKWAVE, g -> {
            near((p(SHOCKWAVE, g) + s(SHOCKWAVE, g)) / 2, dmg(true, Map.of(SHOCKWAVE, g), Map.of(), 1), 0.01, SHOCKWAVE, g);
            near(1.0, dmg(false, Map.of(SHOCKWAVE, g), Map.of(), 1), 0.01, SHOCKWAVE, g);
        });
        checks.put(BATTLE_WILL, g -> near(1 + 50 * p(BATTLE_WILL, g),
                mean(x -> hit(x, false, Map.of(BATTLE_WILL, g), Map.of(), 1, attacker(), dummy(), u -> u.applyDamage(BIG / 2))) / 10_000,
                0.01, BATTLE_WILL, g));
        checks.put(ARMOR_PIERCE, g -> near(1000.0 / (1000 + 1000 * (1 - p(ARMOR_PIERCE, g))),
                mean(x -> hit(x, false, Map.of(ARMOR_PIERCE, g), Map.of(), 1, attacker(), stats(BIG, 10, 1000, 50, 0, 1, 0), u -> { })) / 10_000,
                0.01, ARMOR_PIERCE, g));
        checks.put(FURY_CRIT, g -> near(p(FURY_CRIT, g), critRate(Map.of(FURY_CRIT, g), Map.of(), 0.0), ODDS, FURY_CRIT, g));
        checks.put(CRIT_WARD, g -> near(0.5 - p(CRIT_WARD, g), critRate(Map.of(), Map.of(CRIT_WARD, g), 0.5), ODDS, CRIT_WARD, g));
        checks.put(BRUTAL_CRIT, g -> near(1.5 + p(BRUTAL_CRIT, g), mean(x -> {
            BattleEventDto e = basic(fight(x, List.of(unit("P_0", stats(BIG, 10_000, 0, 300, 0.5, 1, 0), false, Map.of(BRUTAL_CRIT, g))),
                    List.of(unit("E_0", dummy(), false, Map.of()))), "P_0", 1);
            return e.crit() ? e.amount() / 10_000.0 : Double.NaN;
        }), 0.015, BRUTAL_CRIT, g));
        bonusAgainst(SUPPRESS, SACRED_MEND, g -> p(SUPPRESS, g));
        bonusAgainst(SOUL_SEVER, GUARDIAN_LIFE, g -> s(SOUL_SEVER, g));
        checks.put(SOUL_BANISH, g -> {
            double atk = 1 + s(SOUL_BANISH, g); // cấp IV thêm 6% Công
            near(atk * (1 + p(SOUL_BANISH, g)), dmg(false, Map.of(SOUL_BANISH, g), Map.of(HOLY_SPIRIT, 1), 1), 0.01, SOUL_BANISH, g);
            near(atk, dmg(false, Map.of(SOUL_BANISH, g), Map.of(), 1), 0.01, SOUL_BANISH, g);
            for (long x = 1; x <= 30; x++) {
                BattleReportDto r = death(x, Map.of(HOLY_SPIRIT, 4), Map.of(SOUL_BANISH, g));
                assertTrue(named(r, HOLY_SPIRIT, "P_0").findAny().isEmpty(), "Xua Hồn phải cấm Thánh Linh");
            }
        });
        checks.put(LIFE_STEAL, g -> lifeSteal(LIFE_STEAL, false, g));
        checks.put(GREED, g -> lifeSteal(GREED, true, g));
        checks.put(ULT_RECAST, g -> {
            double[] ratio = {0, 0};
            near(p(ULT_RECAST, g), odds(x -> {
                List<BattleEventDto> hits = fight(x, List.of(unit("P_0", attacker(), false, Map.of(ULT_RECAST, g))),
                        List.of(unit("E_0", dummy(), false, Map.of()))).events().stream()
                        .filter(e -> e.round() == 1 && e.type() == BattleEventType.BASIC_ATTACK && "P_0".equals(e.actorUnitId())).toList();
                if (hits.size() == 2) { ratio[0] += hits.get(1).amount(); ratio[1] += hits.get(0).amount(); }
                assertTrue(hits.size() <= 2, "Liên Phát không nối chuỗi");
                return hits.size() == 2;
            }), ODDS, ULT_RECAST, g);
            near(0.5, ratio[0] / ratio[1], 0.01, ULT_RECAST, g);
        });
        checks.put(COMBO_STRIKE, g -> pursuit(COMBO_STRIKE, 1, 0.0, g));
        checks.put(CRIT_PURSUIT, g -> pursuit(CRIT_PURSUIT, BIG, 0.5, g));
    }

    private double critRate(Map<TalentCode, Integer> mine, Map<TalentCode, Integer> foe, double base) {
        return odds(x -> basic(fight(x, List.of(unit("P_0", stats(BIG, 10_000, 0, 300, base, 1, 0), false, mine)),
                List.of(unit("E_0", dummy(), false, foe))), "P_0", 1).crit());
    }

    private void lifeSteal(TalentCode c, boolean magic, int g) {
        for (boolean m : new boolean[]{magic, !magic}) {
            CombatUnit u = unit("P_0", attacker(), m, Map.of(c, g));
            u.applyDamage(BIG / 2);
            BattleReportDto r = fight(7, List.of(u), List.of(unit("E_0", dummy(), false, Map.of())));
            BattleEventDto heal = named(r, c, "P_0").findFirst().orElse(null);
            if (m != magic) { assertNull(heal, c + " chỉ chạy với đúng loại sát thương"); continue; }
            near(p(c, g), heal.amount() / (double) basic(r, "P_0", 1).amount(), 0.001, c, g);
        }
    }

    /** Truy Kích: hạ gục (HP mục tiêu = 1). Bạo Truy: chỉ tính trận có bạo kích. Đòn thêm nhắm địch HP thấp nhất. */
    private void pursuit(TalentCode c, long frontHp, double crit, int g) {
        double[] amount = {0, 0};
        double rate = mean(x -> {
            CombatUnit weak = unit("E_4", dummy(), false, Map.of());
            weak.applyDamage(BIG / 2);
            BattleReportDto r = fight(x, List.of(unit("P_0", stats(BIG, 10_000, 0, 300, crit, 1, 0), false, Map.of(c, g))),
                    List.of(unit("E_0", stats(frontHp, 10, 0, 50, 0, 1, 0), false, Map.of()), weak));
            if (crit > 0 && !basic(r, "P_0", 1).crit()) return Double.NaN;
            List<BattleEventDto> extra = r.events().stream().filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId())
                    && e.type() != BattleEventType.BASIC_ATTACK && "E_4".equals(e.targetUnitId()) && e.amount() > 0).toList();
            assertTrue(extra.size() <= 1);
            extra.stream().filter(e -> !e.crit()).forEach(e -> { amount[0] += e.amount(); amount[1]++; });
            return extra.size();
        });
        near(p(c, g), rate, ODDS + 0.01, c, g);
        near(s(c, g), amount[0] / amount[1] / 10_000, 0.015, c, g);
    }

    private void defineDefense() {
        checks.put(START_GUARD, g -> {
            near(1 - p(START_GUARD, g), dmg(false, Map.of(), Map.of(START_GUARD, g), 4), 0.01, START_GUARD, g);
            near(1.0, dmg(false, Map.of(), Map.of(START_GUARD, g), 5), 0.01, START_GUARD, g);
        });
        checks.put(IRON_WALL, g -> {
            near(1 - p(IRON_WALL, g), dmg(false, Map.of(), Map.of(IRON_WALL, g), 1), 0.01, IRON_WALL, g);
            near(1.0, dmg(true, Map.of(), Map.of(IRON_WALL, g), 1), 0.01, IRON_WALL, g);
        });
        checks.put(MAGIC_WARD, g -> {
            near(1 - p(MAGIC_WARD, g), dmg(true, Map.of(), Map.of(MAGIC_WARD, g), 1), 0.01, MAGIC_WARD, g);
            near(1.0, dmg(false, Map.of(), Map.of(MAGIC_WARD, g), 1), 0.01, MAGIC_WARD, g);
        });
        checks.put(DIVINE_BODY, g -> {
            near(1 - p(DIVINE_BODY, g), dmg(false, Map.of(ULT_RECAST, 1), Map.of(DIVINE_BODY, g), 1), 0.01, DIVINE_BODY, g);
            near(1.0, dmg(false, Map.of(), Map.of(DIVINE_BODY, g), 1), 0.01, DIVINE_BODY, g);
        });
        checks.put(PHANTOM_STEP, g -> {
            near(p(PHANTOM_STEP, g), dodgeRate(Map.of(), Map.of(PHANTOM_STEP, g), 0), ODDS, PHANTOM_STEP, g);
            near((1 - s(PHANTOM_STEP, g)) * (1 + p(DAMAGE_AMP, 1)) * (1 + s(DAMAGE_AMP, 1) / 10_000),
                    dmg(false, Map.of(DAMAGE_AMP, 1), Map.of(PHANTOM_STEP, g), 1), 0.01, PHANTOM_STEP, g);
        });
        checks.put(EAGLE_EYE, g -> {
            near(0.40 - p(EAGLE_EYE, g), dodgeRate(Map.of(EAGLE_EYE, g), Map.of(), 0.40), ODDS, EAGLE_EYE, g);
            near(1 + s(EAGLE_EYE, g), dmg(false, Map.of(EAGLE_EYE, g), Map.of(SWIFT_WIND, 1), 1), 0.01, EAGLE_EYE, g);
        });
        checks.put(DIVINE_PARDON, g -> {
            near(1 + p(DIVINE_PARDON, g), dmg(false, Map.of(DIVINE_PARDON, g), Map.of(), 1), 0.01, DIVINE_PARDON, g);
            HeroStatsDto thin = stats(20_000, 10, 0, 50, 0, 1, 0);
            double cut = 1 - DIVINE_PARDON.getTertiaryValue(g);
            near(s(DIVINE_PARDON, g), odds(x -> {
                double v = hit(x, false, Map.of(), Map.of(DIVINE_PARDON, g), 1, attacker(), thin, u -> { }) / 10_000;
                assertTrue(Math.abs(v - 1) < 0.051 || Math.abs(v / cut - 1) < 0.051, "ST lạ " + v);
                return v < 0.9;
            }), ODDS, DIVINE_PARDON, g);
            near(1.0, dmg(false, Map.of(), Map.of(DIVINE_PARDON, g), 1), 0.01, DIVINE_PARDON, g); // dưới 40% HP: không giảm
        });
        checks.put(THORNS_REFLECT, g -> {
            double[] back = {0, 0};
            near(p(THORNS_REFLECT, g), odds(x -> {
                BattleReportDto r = fight(x, List.of(unit("P_0", attacker(), false, Map.of())), List.of(unit("E_0", dummy(), false, Map.of(THORNS_REFLECT, g))));
                BattleEventDto e = named(r, THORNS_REFLECT, "P_0").filter(v -> v.round() == 1).findFirst().orElse(null);
                if (e != null) { back[0] += e.amount(); back[1] += basic(r, "P_0", 1).amount(); }
                return e != null;
            }), ODDS, THORNS_REFLECT, g);
            near(s(THORNS_REFLECT, g), back[0] / back[1], 0.001, THORNS_REFLECT, g);
        });
        checks.put(AEGIS_WARD, g -> {
            BattleReportDto r = fight(1, List.of(unit("P_0", stats(1_000_000, 10, 0, 50, 0, 1, 0), false, Map.of(AEGIS_WARD, g)), unit("P_4", dummy(), false, Map.of())),
                    List.of(unit("E_0", dummy(), false, Map.of())));
            for (String id : List.of("P_0", "P_4")) {
                near(p(AEGIS_WARD, g) * 1_000_000, named(r, AEGIS_WARD, id).findFirst().orElseThrow().amount(), 1, AEGIS_WARD, g);
            }
            List<Integer> shielded = r.events().stream().filter(e -> "P_4".equals(e.targetUnitId()) && e.shieldAfter() > 0).map(BattleEventDto::round).distinct().toList();
            assertTrue(shielded.stream().allMatch(x -> x <= 2), "Khiên chỉ 2 lượt " + shielded);
        });
        checks.put(REGENERATION, g -> {
            CombatUnit u = unit("P_0", dummy(), false, Map.of(REGENERATION, g));
            u.applyDamage(BIG / 2);
            near(p(REGENERATION, g) * BIG, named(fight(1, List.of(u), List.of(unit("E_0", dummy(), false, Map.of()))), REGENERATION, "P_0")
                    .findFirst().orElseThrow().amount(), 1, REGENERATION, g);
        });
        for (TalentCode c : List.of(RESURRECTION, GUARDIAN_LIFE)) {
            checks.put(c, g -> near(p(c, g), odds(x -> {
                List<BattleEventDto> back = named(death(x, Map.of(c, g), Map.of()), c, "P_0").toList();
                assertTrue(back.size() <= 1, "mỗi trận 1 lần");
                back.forEach(e -> near(s(c, g) * 10_000, e.amount(), 1, c, g));
                return !back.isEmpty();
            }), ODDS, c, g));
        }
        checks.put(HOLY_SPIRIT, g -> {
            int[] byRound = new int[16];
            for (long x = 1; x <= N; x++) {
                BattleEventDto back = named(death(x, Map.of(HOLY_SPIRIT, g), Map.of()), HOLY_SPIRIT, "P_0")
                        .filter(e -> e.type() == BattleEventType.HEAL).findFirst().orElseThrow();
                near(s(HOLY_SPIRIT, g) * 10_000, back.amount(), 1, HOLY_SPIRIT, g);
                byRound[back.round()]++;
            }
            near(p(HOLY_SPIRIT, g), byRound[2] / (double) N, ODDS, HOLY_SPIRIT, g);
            near(p(HOLY_SPIRIT, g) + 0.05, byRound[3] / (double) (N - byRound[2]), ODDS, HOLY_SPIRIT, g);
            assertEquals(N, byRound[2] + byRound[3] + byRound[4] + byRound[5] + byRound[6], "5 lượt chắc chắn hồi sinh");
        });
        checks.put(TENACITY, g -> {
            near(1 + p(TENACITY, g), inBattle(TENACITY, g).hp() / 10_000.0, 0.0001, TENACITY, g);
            near(10_000 * (1 - s(TENACITY, g)), burnTick(Map.of(TENACITY, g)), 1, TENACITY, g);
        });
        checks.put(ODD_GUARD, g -> near(10_000 * 1500.0 / (1500.0 + p(ODD_GUARD, g)), burnTick(Map.of(ODD_GUARD, g)), 1, ODD_GUARD, g));
    }

    private double dodgeRate(Map<TalentCode, Integer> mine, Map<TalentCode, Integer> foe, double dodge) {
        return odds(x -> fight(x, List.of(unit("P_0", attacker(), false, mine)), List.of(unit("E_0", stats(BIG, 10, 0, 50, 0, 1, dodge), false, foe)))
                .events().stream().noneMatch(e -> e.round() == 1 && "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0));
    }

    private long burnTick(Map<TalentCode, Integer> talents) {
        CombatUnit u = unit("P_0", dummy(), false, talents);
        u.applyStatus(StatusEffectType.BURN, 2, 10_000.0);
        return fight(1, List.of(u), List.of(unit("E_0", dummy(), false, Map.of()))).events().stream()
                .filter(e -> e.type() == BattleEventType.DOT_TICK).findFirst().orElseThrow().amount();
    }

    /** Chỉ số khi vào trận, đi qua đúng hai bước của CombatTeamBuilderService. */
    private static HeroStatsDto inBattle(TalentCode c, int g) {
        com.academy.arena.domain.entity.TalentItemInstance chip = new com.academy.arena.domain.entity.TalentItemInstance();
        chip.setTalentCode(c);
        chip.setGrade(g);
        HeroStatsDto base = new HeroStatsDto(10_000, 1_000, 0, 200, 0.0, 100_000);
        return StatCalculatorService.applyInBattleTalents(new StatCalculatorService().applyTalentsAndSigils(base, List.of(chip), List.of()), Map.of(c, g), false);
    }

    private void defineUtility() {
        checks.put(SWIFT_WIND, g -> {
            int spd = inBattle(SWIFT_WIND, g).spd();
            near(200 * (1 + p(SWIFT_WIND, g)) + s(SWIFT_WIND, g), spd, 0.51, SWIFT_WIND, g);
            assertEquals("P_0", firstActor(spd, spd - 1));
            assertEquals("E_0", firstActor(200, spd - 1));
        });
        checks.put(SLUGGISH, g -> {
            HeroStatsDto in = inBattle(SLUGGISH, g);
            near(1 + p(SLUGGISH, g), in.hp() / 10_000.0, 0.0001, SLUGGISH, g);
            assertEquals(180, in.spd());
            assertEquals("E_0", firstActor(in.spd(), 190));
        });
        checks.put(CONTROL_HIT, g -> near(0.5 * (1 + p(CONTROL_HIT, g)), slowRate(Map.of(SLOW_STRIKE, 4, CONTROL_HIT, g), Map.of()), ODDS, CONTROL_HIT, g));
        checks.put(IRON_WILL, g -> near(0.5 * (1 - p(IRON_WILL, g)), slowRate(Map.of(SLOW_STRIKE, 4), Map.of(IRON_WILL, g)), ODDS, IRON_WILL, g));
        checks.put(PURIFY_MIND, g -> near(p(PURIFY_MIND, g), odds(x -> {
            CombatUnit u = unit("P_0", attacker(), false, Map.of(PURIFY_MIND, g));
            u.applyStatus(StatusEffectType.ATK_DOWN, 3, 0.1);
            u.applyStatus(StatusEffectType.STUN, 3, 0.0);
            BattleReportDto r = fight(x, List.of(u), List.of(unit("E_0", dummy(), false, Map.of())));
            BattleEventDto e = named(r, PURIFY_MIND, "P_0").filter(v -> v.round() == 1).findFirst().orElse(null);
            assertTrue(e == null || e.targetStatuses().isEmpty(), "phải tịnh hóa mọi debuff");
            assertEquals(e != null, basic(r, "P_0", 1) != null, "tịnh hóa được Choáng thì hành động ngay");
            return e != null;
        }), ODDS, PURIFY_MIND, g));
        onHitOdds(SLOW_STRIKE, StatusEffectType.SPD_DOWN, 0.10, 2, g -> p(SLOW_STRIKE, g));
        onHitOdds(PROVOKE, StatusEffectType.PROVOKED, 0, 0, g -> p(PROVOKE, g));
        onHitOdds(HEAL_CURSE, StatusEffectType.HEAL_REDUCE, 0, 3, g -> p(HEAL_CURSE, g));
        checks.put(SHOCK_STUN, g -> {
            for (double ratio : new double[]{p(SHOCK_STUN, g) + 0.03, p(SHOCK_STUN, g) - 0.03}) {
                HeroStatsDto thin = stats(Math.round(10_000 / ratio), 10, 0, 50, 0, 1, 0);
                double rate = odds(x -> named(fight(x, List.of(unit("P_0", attacker(), false, Map.of(SHOCK_STUN, g))),
                        List.of(unit("E_0", thin, false, Map.of()))), SHOCK_STUN, "E_0").anyMatch(e -> e.round() == 1));
                near(ratio > p(SHOCK_STUN, g) ? s(SHOCK_STUN, g) : 0.0, rate, ODDS, SHOCK_STUN, g);
            }
        });
        checks.put(DISPEL_STRIKE, g -> near(p(DISPEL_STRIKE, g), odds(x -> {
            CombatUnit foe = unit("E_0", dummy(), false, Map.of());
            for (StatusEffectType t : List.of(StatusEffectType.ATK_UP, StatusEffectType.CRIT_UP, StatusEffectType.CTRL_RES_UP)) foe.applyStatus(t, 5, 0.1);
            BattleEventDto e = named(fight(x, List.of(unit("P_0", attacker(), false, Map.of(DISPEL_STRIKE, g))), List.of(foe)), DISPEL_STRIKE, "E_0")
                    .filter(v -> v.round() == 1).findFirst().orElse(null);
            assertTrue(e == null || e.targetStatuses().isEmpty(), "tối đa 5 buff nên phải hết cả 3");
            return e != null;
        }), ODDS, DISPEL_STRIKE, g));
        checks.put(GLORY, g -> near(p(GLORY, g), odds(x -> {
            BattleEventDto e = named(death(x, Map.of(GLORY, g), Map.of()), GLORY, "P_4").findFirst().orElse(null);
            if (e != null) near(s(GLORY, g) * 100, e.amount(), 0.1, GLORY, g);
            return e != null;
        }), ODDS, GLORY, g));
        checks.put(DESCEND, g -> {
            double[] sum = {0, 0};
            for (long x = 1; x <= 200; x++) {
                BattleReportDto r = fight(x, List.of(unit("P_0", stats(10_000, 10_000, 0, 40, 0, 1, 0), false, Map.of(HOLY_SPIRIT, 4, DESCEND, g)), unit("P_4", dummy(), false, Map.of())),
                        List.of(unit("E_0", stats(BIG, 50_000, 0, 20, 0, 1, 0), false, Map.of())));
                BattleEventDto back = named(r, DESCEND, "P_0").findFirst().orElse(null);
                BattleEventDto after = back == null ? null : basic(r, "P_0", back.round());
                if (after != null) { sum[0] += after.amount(); sum[1]++; }
            }
            near(1 + p(DESCEND, g), sum[0] / sum[1] / 10_000, 0.015, DESCEND, g);
        });
        checks.put(ECHO_DODGE, g -> {
            int[] n = {0, 0};
            for (long x = 1; x <= N; x++) {
                BattleReportDto r = death(x, Map.of(HOLY_SPIRIT, 4, ECHO_DODGE, g), Map.of());
                BattleEventDto back = named(r, ECHO_DODGE, "P_0").findFirst().orElse(null);
                if (back == null) continue;
                n[0]++;
                if (r.events().stream().noneMatch(e -> e.round() == back.round() && "E_0".equals(e.actorUnitId()) && "P_0".equals(e.targetUnitId()) && e.amount() > 0)) n[1]++;
            }
            assertTrue(n[0] > 500);
            near(p(ECHO_DODGE, g), n[1] / (double) n[0], ODDS, ECHO_DODGE, g);
        });
        checks.put(SACRED_MEND, g -> {
            CombatUnit u = unit("P_0", dummy(), false, Map.of(SACRED_MEND, g));
            u.applyDamage(BIG / 2);
            near((1 + p(SACRED_MEND, g)) * 10_000, u.heal(10_000), 1, SACRED_MEND, g);
            near(1 + p(SACRED_MEND, g), healed(Map.of(SACRED_MEND, g)) / (double) healed(Map.of()), 0.001, SACRED_MEND, g);
        });
        checks.put(CLEAR_HEART, g -> near(p(CLEAR_HEART, g), odds(x -> {
            CombatUnit ally = unit("P_0", dummy(), false, Map.of());
            ally.applyDamage(BIG / 2);
            ally.applyStatus(StatusEffectType.ATK_DOWN, 5, 0.1);
            ally.applyStatus(StatusEffectType.DEF_DOWN, 5, 0.1);
            BattleEventDto e = named(fight(x, List.of(ally, unit("P_6", attacker(), false, HEAL, Map.of(CLEAR_HEART, g))), List.of(unit("E_0", dummy(), false, Map.of()))), CLEAR_HEART, "P_0")
                    .filter(v -> v.round() == 1).findFirst().orElse(null);
            assertTrue(e == null || e.targetStatuses().isEmpty(), "xóa toàn bộ debuff");
            return e != null;
        }), ODDS, CLEAR_HEART, g));
    }

    private static final SkillDefinition HEAL = new SkillDefinition("Trị liệu", "", SkillTargetType.ALL_ALLIES, 0.0, 1.0,
            null, 0.0, 0, 0.0, false, 0.0, 0.0, 1, 3);

    private long healed(Map<TalentCode, Integer> healer) {
        CombatUnit ally = unit("P_0", dummy(), false, Map.of());
        ally.applyDamage(BIG / 2);
        return fight(1, List.of(ally, unit("P_6", attacker(), false, HEAL, healer)), List.of(unit("E_0", dummy(), false, Map.of()))).events().stream()
                .filter(e -> e.type() == BattleEventType.HEAL && "P_0".equals(e.targetUnitId())).findFirst().orElseThrow().amount();
    }

    private String firstActor(int mine, int foe) {
        return fight(1, List.of(unit("P_0", stats(BIG, 10, 0, mine, 0, 1, 0), false, Map.of())), List.of(unit("E_0", stats(BIG, 10, 0, foe, 0, 1, 0), false, Map.of())))
                .events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK).findFirst().orElseThrow().actorUnitId();
    }

    private double slowRate(Map<TalentCode, Integer> mine, Map<TalentCode, Integer> foe) {
        return odds(x -> named(fight(x, List.of(unit("P_0", attacker(), false, mine)), List.of(unit("E_0", dummy(), false, foe))), SLOW_STRIKE, "E_0")
                .anyMatch(e -> e.round() == 1));
    }

    private void define() {
        defineOffense();
        defineDefense();
        defineUtility();
    }

    @TestFactory
    Stream<DynamicTest> everyTalentWorksInBattleAtEveryGrade() {
        define();
        assertEquals(EnumSet.allOf(TalentCode.class), checks.keySet(), "phải đủ 48 thiên phú");
        return checks.entrySet().stream().map(e -> DynamicTest.dynamicTest(e.getKey().getDisplayName(), () -> {
            for (int g = 1; g <= TalentCode.MAX_GRADE; g++) e.getValue().accept(g);
        }));
    }

    @Test
    void soulSeverBlocksEveryRevival() {
        near(0.4, odds(x -> named(death(x, Map.of(GUARDIAN_LIFE, 1, HOLY_SPIRIT, 1), Map.of(SOUL_SEVER, 4)), SOUL_SEVER, "P_0").findAny().isPresent()), 0.5, SOUL_SEVER, 4);
        for (long x = 1; x <= 300; x++) {
            BattleReportDto r = death(x, Map.of(GUARDIAN_LIFE, 4, HOLY_SPIRIT, 4), Map.of(SOUL_SEVER, 4));
            BattleEventDto ban = named(r, SOUL_SEVER, "P_0").filter(e -> e.round() == 1).findFirst().orElse(null);
            if (ban == null || ban.targetHpAfter() > 0) continue;
            assertTrue(r.events().stream().noneMatch(e -> e.round() <= 2 && e.type() == BattleEventType.HEAL && "P_0".equals(e.targetUnitId())));
        }
    }

    /** Liên Phát giảm một nửa cả tỉ lệ Khiêu Khích và Giảm Tốc (cùng OddsType 1 trong TAB_Trigger, QUY ƯỚC Q42). */
    @Test
    void recastHalvesControlTalents() {
        double[] n = {0, 0};
        for (long x = 1; x <= 4 * N; x++) {
            List<BattleEventDto> ev = fight(x, List.of(unit("P_0", attacker(), false, Map.of(SLOW_STRIKE, 4, ULT_RECAST, 4))), List.of(unit("E_0", dummy(), false, Map.of()))).events()
                    .stream().filter(e -> e.round() == 1 && "P_0".equals(e.actorUnitId())).toList();
            int cut = -1;
            for (int i = 0; i < ev.size(); i++) if (ULT_RECAST.getDisplayName().equals(ev.get(i).skillName())) cut = i;
            if (cut < 0) continue;
            n[0]++;
            if (ev.subList(cut, ev.size()).stream().anyMatch(e -> SLOW_STRIKE.getDisplayName().equals(e.skillName()))) n[1]++;
        }
        assertEquals(0.25, n[1] / n[0], 0.04);
    }
}
