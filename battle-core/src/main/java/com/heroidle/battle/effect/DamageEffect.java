package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/**
 * Sát thương theo Công. pierce: bỏ qua phần Thủ; execute: thêm sát thương khi mục tiêu dưới ngưỡng máu;
 * lifesteal: hồi theo máu gây ra; splash: lan sang người đứng cạnh nằm ngoài vùng chiêu.
 */
public record DamageEffect(double ratio, int hits, double pierce, double executeBelow, double executeBonus,
                           double lifesteal, double splash) implements Effect {

    static DamageEffect parse(Params p, BattleData data) {
        double below = 0, bonus = 0;
        if (p.has("execute")) {
            Params e = p.object("execute");
            below = e.chance("below", 0);
            bonus = e.number("bonus");
            e.done();
        }
        DamageEffect d = new DamageEffect(p.number("ratio"), p.integer("hits", 1, 1), p.chance("pierce", 0), below, bonus,
                p.number("lifesteal", 0), p.number("splash", 0));
        if (d.ratio <= 0) throw p.error("'ratio' phải lớn hơn 0");
        return d;
    }

    @Override public Phase phase() { return Phase.DAMAGE; }

    @Override public void apply(Cast cast) {
        for (Unit t : cast.targets()) {
            long before = cast.dealtTo(t);
            for (int i = 0; i < hits && t.alive() && !cast.interrupted(); i++) cast.battle().combat().strike(cast, t, this);
            long splashed = Math.round((cast.dealtTo(t) - before) * splash);
            if (splashed <= 0) continue;
            for (Unit n : cast.around(t)) if (!cast.targets().contains(n)) cast.battle().combat().flat(cast, n, splashed, "SPLASH");
        }
    }
}
