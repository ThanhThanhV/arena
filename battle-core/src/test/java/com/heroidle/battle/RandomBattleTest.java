package com.heroidle.battle;

import com.heroidle.battle.model.HeroDef;
import com.heroidle.battle.support.Json;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** Trận ngẫu nhiên: không lỗi, cùng seed cùng biên bản, phát lại khớp kết quả. */
public class RandomBattleTest extends BattleFixture {
    @Test public void tuongMau() { check(Simulation.heroes(DATA), 2000); }

    /** Tướng sinh ngẫu nhiên từ mọi buff, debuff, kiểu dời chỗ và thời điểm, để bắt lỗi do ghép lạ. */
    @Test public void tuongNgauNhien() {
        Random r = new Random(11);
        List<HeroDef> heroes = new ArrayList<>();
        List<String> elements = List.copyOf(DATA.elements());
        for (int i = 0; i < 300; i++) {
            Build b = unit().element(pick(r, elements)).hp(500 + r.nextInt(800)).atk(60 + r.nextInt(80)).def(r.nextInt(120)).spd(80 + r.nextInt(50))
                    .skill1(1 + r.nextInt(3), 2 + r.nextInt(3), area(r), effects(r)).skill2(1 + r.nextInt(3), 2 + r.nextInt(4), area(r), effects(r));
            String trigger = pick(r, List.of("BATTLE_START", "ROUND_START", "ROUND_END", "ON_CAST", "ON_HIT", "ON_HURT", "ON_KILL", "ON_COMBO", "ON_DEATH", "ON_ALLY_DOWN", "HP_BELOW"));
            String rest = (r.nextBoolean() ? "'area':" + area(r) + "," : "") + "'chance':0." + (1 + r.nextInt(9)) + (trigger.equals("HP_BELOW") ? ",'hpBelow':0.5" : "");
            heroes.add(b.passive(passive(trigger, rest, effects(r))).hero());
        }
        check(heroes, 5000);
    }

    private static void check(List<HeroDef> heroes, int battles) {
        Random r = new Random(1);
        for (int i = 0; i < battles; i++) {
            List<BattleSlot> a = Simulation.team(heroes, r), d = Simulation.team(heroes, r);
            BattleReport p = SIM.simulate(a, d, i);
            Replay.verify(p);
            String json = p.toJson();
            assertEquals(json, SIM.simulate(a, d, i).toJson());
            Json.parse(json);
        }
    }
    private static String area(Random r) {
        return r.nextInt(3) > 0 ? "{'side':'ENEMY','shape':'" + pick(r, List.of("CELL", "ROW", "LANE", "CROSS", "BLOCK_2X2", "ALL")) + "','anchor':'"
                + pick(r, List.of("NEAREST", "LOWEST_HP", "HIGHEST_ATK", "MOST_TARGETS", "RANDOM", "FIXED")) + "'}"
                : "{'side':'ALLY','shape':'" + pick(r, List.of("CELL", "ROW", "CROSS", "ALL")) + "','anchor':'" + pick(r, List.of("SELF", "LOWEST_HP", "RANDOM")) + "'}";
    }
    private static String effects(Random r) {
        List<String> all = new ArrayList<>(List.of("{'type':'HEAL','ratio':0.5}", "{'type':'SHIELD','ratio':1}", "{'type':'BREAK_SHIELD'}", "{'type':'CLEANSE'}", "{'type':'DISPEL'}",
                "{'type':'STEAL_BUFF'}", "{'type':'REVIVE','hp':0.3}", "{'type':'EXTRA_TURN'}", "{'type':'COOLDOWN','turns':1}", "{'type':'COOLDOWN','turns':-1}",
                "{'type':'GROUND','status':'POISON','ratio':0.2}"));
        for (String m : List.of("PUSH", "PULL", "SWAP", "GATHER", "FLIP_ROWS", "SHUFFLE")) all.add("{'type':'MOVE','mode':'" + m + "','rounds':" + (1 + r.nextInt(3)) + "}");
        for (var d : DATA.statuses().values()) {
            all.add(status(d.id(), (d.modifiers().isEmpty() ? "" : "'value':0.3,") + (d.tick().name().equals("NONE") ? "" : "'ratio':0.2,") + "'rounds':" + (1 + r.nextInt(3))));
        }
        StringBuilder out = new StringBuilder(r.nextInt(4) > 0 ? "{'type':'DAMAGE','ratio':0.8,'hits':" + (1 + r.nextInt(3)) + "}" : pick(r, all));
        for (int i = r.nextInt(3); i > 0; i--) out.append(",").append(pick(r, all));
        return out.toString();
    }
    private static <T> T pick(Random r, List<T> l) { return l.get(r.nextInt(l.size())); }
}
