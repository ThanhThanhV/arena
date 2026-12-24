package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

public record HealEffect(double ratio, Scope to) implements Effect {
    static HealEffect parse(Params p, BattleData data) { return new HealEffect(p.number("ratio"), Scope.parse(p)); }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(to)) cast.battle().combat().heal(cast.actor(), t, cast.actor().atk() * ratio);
    }
}
