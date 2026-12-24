package com.heroidle.lab;

import com.heroidle.battle.BattleReport;
import com.heroidle.battle.BattleSimulator;
import com.heroidle.battle.BattleSlot;
import com.heroidle.battle.HeroRoster;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Json;
import com.heroidle.battle.support.Params;

import java.util.List;
import java.util.Map;

/** Hai API của phòng thử trận. Dữ liệu sai thì ném IllegalArgumentException. */
final class LabApi {
    private static final int MAX_LEVEL = 200;
    private final BattleData data = BattleData.standard();
    private final HeroRoster roster = HeroRoster.standard(data);
    private final BattleSimulator simulator = new BattleSimulator(data);
    private final String gameData = Json.write(Map.of(
            "heroes", HeroRoster.ids().stream().map(id -> Json.parse(HeroRoster.source(id))).toList(),
            "statuses", ((Map<?, ?>) Json.parse(BattleData.resource("/battle/statuses.json"))).get("statuses"),
            "elements", Json.parse(BattleData.resource("/battle/elements.json"))));

    /** Tướng, buff, hệ đúng như core đang dùng, để client không giữ bản sao. */
    String gameData() { return gameData; }

    /** Nhận {seed, attackers:[{hero, cell, level}], defenders:[...]}. */
    String battle(String body) {
        Params p = new Params("trận", Json.parse(body));
        int seed = p.integer("seed", 1, 0);
        List<BattleSlot> attackers = team(p, "attackers"), defenders = team(p, "defenders");
        p.done();
        BattleReport r = simulator.simulate(attackers, defenders, seed);
        return "{\"report\":" + r.toJson() + ",\"finalHp\":" + Json.write(r.finalHp()) + "}";
    }

    private List<BattleSlot> team(Params p, String key) { return p.objects(key).stream().map(this::slot).toList(); }

    private BattleSlot slot(Params p) {
        BattleSlot s = new BattleSlot(roster.get(p.string("hero")), p.integer("cell", -1, 0), p.integer("level", 1, 1));
        if (s.level() > MAX_LEVEL) throw p.error("cấp tối đa " + MAX_LEVEL);
        p.done();
        return s;
    }
}
