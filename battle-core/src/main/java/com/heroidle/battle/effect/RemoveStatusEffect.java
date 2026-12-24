package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.StatusDef.Kind;
import com.heroidle.battle.support.Params;

/** CLEANSE gỡ debuff, DISPEL gỡ buff; gỡ cái được gắn trước nhất. */
public record RemoveStatusEffect(Kind kind, int count, double chance, Scope to) implements Effect {
    static RemoveStatusEffect parse(Params p, Kind kind) {
        return new RemoveStatusEffect(kind, p.integer("count", 1, 1), p.chance("chance", 1), Scope.parse(p));
    }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(to)) if (cast.battle().roll(chance)) cast.battle().statuses().strip(t, kind, count);
    }
}
