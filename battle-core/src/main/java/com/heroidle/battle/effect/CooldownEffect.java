package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Dời lượt dùng kế tiếp của C1 và C2. turns dương là lùi lại, âm là sớm hơn. */
public record CooldownEffect(int turns, double chance, Scope to) implements Effect {
    static CooldownEffect parse(Params p, BattleData data) {
        CooldownEffect e = new CooldownEffect(p.integer("turns", 0, -9), p.chance("chance", 1), Scope.parse(p));
        if (e.turns == 0) throw p.error("'turns' phải khác 0");
        return e;
    }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.recipients(to)) if (cast.battle().roll(chance)) cast.battle().shiftCooldown(t, turns);
    }
}
