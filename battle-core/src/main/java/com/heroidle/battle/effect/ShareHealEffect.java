package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Hồi máu bằng một phần sát thương vừa gây. Dùng trong combo. */
public record ShareHealEffect(double share, Scope to) implements Effect {
    static ShareHealEffect parse(Params p, BattleData data) { return new ShareHealEffect(p.number("share"), Scope.parse(p)); }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(to)) cast.battle().combat().heal(cast.actor(), t, cast.dealt() * share);
    }
}
