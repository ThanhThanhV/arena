package com.heroidle.battle;

import com.heroidle.battle.support.Json;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Kết quả trận. counters chỉ dùng cho mô phỏng, không gửi cho client. */
public record BattleReport(boolean attackerWins, int rounds, long seed, List<Map<String, Object>> units,
                           List<Map<String, Object>> events, Map<String, Long> finalHp, Map<String, Integer> counters) {

    /** Biên bản gửi cho client. */
    public String toJson() {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("reportVersion", 2);
        m.put("rulesVersion", Rules.VERSION);
        m.put("seed", seed);
        m.put("winner", attackerWins ? "ATTACKER" : "DEFENDER");
        m.put("units", units);
        m.put("events", events);
        return Json.write(m);
    }
}
