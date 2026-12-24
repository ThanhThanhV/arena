package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Chuyển buff của mục tiêu sang người tung, giữ trị số và thời hạn còn lại. */
public record StealBuffEffect(int count, double chance) implements Effect {
    static StealBuffEffect parse(Params p, BattleData data) { return new StealBuffEffect(p.integer("count", 1, 1), p.chance("chance", 1)); }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(Scope.TARGETS)) if (cast.battle().roll(chance)) cast.battle().statuses().steal(cast.actor(), t, count);
    }
}
