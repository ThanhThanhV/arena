package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Gây thêm sát thương bằng một phần sát thương vừa gây cho mục tiêu. Dùng trong combo. */
public record ShareDamageEffect(double share, int max, Scope to) implements Effect {
    static ShareDamageEffect parse(Params p, BattleData data) {
        return new ShareDamageEffect(p.number("share"), p.integer("max", 9, 1), Scope.parse(p));
    }

    @Override public void apply(Cast cast) {
        long amount = Math.round(cast.dealt() * share);
        cast.recipients(to).stream().limit(max).forEach(t -> cast.battle().combat().flat(cast, t, amount, "SHARED"));
    }
}
