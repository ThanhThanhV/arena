package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Hồi sinh người gây ra sự kiện, nên dùng trong nội tại ON_ALLY_DOWN hoặc ON_DEATH không khai báo vùng. */
public record ReviveEffect(double hp) implements Effect {
    static ReviveEffect parse(Params p, BattleData data) {
        double hp = p.chance("hp", 0);
        if (hp <= 0) throw p.error("'hp' phải lớn hơn 0");
        return new ReviveEffect(hp);
    }

    @Override public void apply(Cast cast) { for (Unit t : cast.targets()) cast.battle().combat().revive(t, hp); }
}
