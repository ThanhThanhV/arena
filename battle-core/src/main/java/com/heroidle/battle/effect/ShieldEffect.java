package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Khiên không cộng dồn: giữ khiên dày hơn. */
public record ShieldEffect(double ratio, int rounds, Scope to) implements Effect {
    static ShieldEffect parse(Params p, BattleData data) { return new ShieldEffect(p.number("ratio"), p.integer("rounds", 2, 1), Scope.parse(p)); }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(to)) cast.battle().combat().shield(cast.actor(), t, Math.round(cast.actor().atk() * ratio), rounds);
    }
}
