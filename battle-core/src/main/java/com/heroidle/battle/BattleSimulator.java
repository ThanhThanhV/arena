package com.heroidle.battle;

import com.heroidle.battle.engine.BattleEngine;
import com.heroidle.battle.model.BattleData;

import java.util.List;

/** Cửa vào của core. An toàn khi nhiều luồng dùng chung; không đụng database, không đọc đồng hồ. */
public final class BattleSimulator {
    private final BattleData data;

    public BattleSimulator(BattleData data) { this.data = data; }

    public BattleReport simulate(List<BattleSlot> attackers, List<BattleSlot> defenders, long seed) {
        check(attackers);
        check(defenders);
        return new BattleEngine(data, attackers, defenders, seed).run();
    }

    private static void check(List<BattleSlot> team) {
        if (team.isEmpty() || team.size() > Rules.TEAM_SIZE) throw new IllegalArgumentException("Đội phải có từ 1 đến " + Rules.TEAM_SIZE + " tướng");
        if (team.stream().map(BattleSlot::cell).distinct().count() != team.size()) throw new IllegalArgumentException("Hai tướng đứng cùng ô");
    }
}
