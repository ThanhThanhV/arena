package com.heroidle.battle;

import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.HeroDef;

import java.util.List;
import java.util.Map;
import java.util.Objects;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Dựng tướng và trận nhỏ cho test. Tướng mặc định: Thủ 0, không chí mạng, để tính nhẩm được. */
abstract class BattleFixture {
    static final BattleData DATA = BattleData.standard();
    static final BattleSimulator SIM = new BattleSimulator(DATA);
    static final String HIT = "{'type':'DAMAGE','ratio':1}";
    static final String NEAREST = "{'side':'ENEMY','shape':'CELL','anchor':'NEAREST'}";
    static final String ALL_FOES = "{'side':'ENEMY','shape':'ALL','anchor':'FIXED'}";
    static final String SELF = "{'side':'ALLY','shape':'CELL','anchor':'SELF'}";

    /** Dựng tướng từng phần; phần không đặt thì là chiêu không bao giờ dùng tới. */
    static final class Build {
        String element = "FIRE", skill1 = skill(99, 9, NEAREST, HIT), skill2 = skill1, passive;
        double hp = 100000, atk = 100, def = 0, spd = 100;

        Build element(String v) { element = v; return this; }
        Build hp(double v) { hp = v; return this; }
        Build atk(double v) { atk = v; return this; }
        Build def(double v) { def = v; return this; }
        Build spd(double v) { spd = v; return this; }
        Build skill1(int start, int cycle, String area, String effects) { skill1 = skill(start, cycle, area, effects); return this; }
        Build skill2(int start, int cycle, String area, String effects) { skill2 = skill(start, cycle, area, effects); return this; }
        Build passive(String v) { passive = v; return this; }

        HeroDef hero() {
            return DATA.hero(json("{'id':'x','name':'x','element':'" + element + "','role':'DAMAGE','base':{'hp':" + hp + ",'atk':" + atk + ",'def':" + def
                    + ",'spd':" + spd + ",'crit':0},'basic':{'area':" + NEAREST + ",'effects':[" + HIT + "]},'skill1':" + skill1 + ",'skill2':" + skill2
                    + (passive == null ? "" : ",'passive':" + passive) + "}"));
        }
        BattleSlot at(int cell) { return new BattleSlot(hero(), cell, 1); }
    }

    static Build unit() { return new Build(); }
    /** Bia đỡ đạn: gần như không gây sát thương, đánh sau cùng. */
    static Build dummy() { return unit().atk(1).spd(10); }
    /** Đánh đầu tiên, dùng chiêu này đúng một lần ở hiệp 1. */
    static Build once(String area, String effects) { return unit().spd(200).skill1(1, 99, area, effects); }

    static String json(String s) { return s.replace('\'', '"'); }
    static String skill(int start, int cycle, String area, String effects) {
        return "{'id':'s" + start + "','startTurn':" + start + ",'cycle':" + cycle + ",'area':" + area + ",'effects':[" + effects + "]}";
    }
    static String status(String id, String rest) { return "{'type':'STATUS','status':'" + id + "'," + rest + "}"; }
    static String passive(String trigger, String rest, String effects) {
        return "{'id':'p','trigger':'" + trigger + "'," + (rest.isEmpty() ? "" : rest + ",") + "'effects':[" + effects + "]}";
    }

    static BattleReport fight(List<BattleSlot> a, List<BattleSlot> d) {
        BattleReport r = SIM.simulate(a, d, 7);
        Replay.verify(r);
        return r;
    }
    static BattleReport duel(Build a, Build d) { return fight(List.of(a.at(1)), List.of(d.at(1))); }

    static List<Map<String, Object>> events(BattleReport r, String type, Object... keyValues) {
        return r.events().stream().filter(e -> {
            if (!e.get("t").equals(type)) return false;
            for (int i = 0; i < keyValues.length; i += 2) if (!Objects.equals(e.get(keyValues[i]), keyValues[i + 1])) return false;
            return true;
        }).toList();
    }
    static List<Object> values(List<Map<String, Object>> events, String key) { return events.stream().map(e -> e.get(key)).toList(); }

    /** Chuỗi chiêu mà một tướng đã dùng, SKIP là mất lượt. */
    static List<Object> uses(BattleReport r, String uid) {
        return r.events().stream().filter(e -> uid.equals(e.get("actor")) && (e.get("t").equals("SKIP") || e.get("t").equals("CAST") && e.get("passive") == null))
                .map(e -> e.get("t").equals("SKIP") ? "SKIP" : e.get("skill")).toList();
    }
    static long damage(Map<String, Object> hit) { return (Long) hit.get("damage"); }
    /** Sát thương đòn thứ n (từ 0) của một tướng. */
    static long hit(BattleReport r, String actor, int n) { return damage(events(r, "HIT", "actor", actor, "kind", "HIT").get(n)); }
    /** So với sai số 5% của may rủi. */
    static void assertDamage(double expected, long actual) { assertEquals(expected, actual, expected * Rules.VARIANCE + 1); }
}
