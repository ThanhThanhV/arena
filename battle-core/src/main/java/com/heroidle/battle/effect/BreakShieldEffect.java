package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

public record BreakShieldEffect(Scope to) implements Effect {
    static BreakShieldEffect parse(Params p, BattleData data) { return new BreakShieldEffect(Scope.parse(p)); }

    /** Chạy trước sát thương để đòn đánh vào thẳng máu. */
    @Override public Phase phase() { return Phase.DAMAGE; }

    @Override public void apply(Cast cast) { for (Unit t : cast.recipients(to)) cast.battle().combat().breakShield(t); }
}
