package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Người đang tới lượt được đánh thêm, tối đa một lần mỗi hiệp. */
public record ExtraTurnEffect(double chance) implements Effect {
    static ExtraTurnEffect parse(Params p, BattleData data) { return new ExtraTurnEffect(p.chance("chance", 1)); }

    @Override public void apply(Cast cast) { cast.battle().grantExtraTurn(cast.actor(), chance); }
}
