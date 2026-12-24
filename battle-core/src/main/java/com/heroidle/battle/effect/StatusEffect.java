package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.engine.Unit;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.StatusDef;
import com.heroidle.battle.model.StatusDef.Tick;
import com.heroidle.battle.support.Params;

/** Gắn một buff hoặc debuff. value: trị số phần trăm; ratio: hệ số nhân Công, dùng cho loại mất máu hoặc hồi máu dần. */
public record StatusEffect(StatusDef status, double value, double ratio, int rounds, double chance, Scope to) implements Effect {

    static StatusEffect parse(Params p, BattleData data) {
        StatusDef def = data.status(p.string("status"));
        boolean ticks = def.tick() != Tick.NONE;
        if (ticks != p.has("ratio")) throw p.error(def.id() + (ticks ? " cần 'ratio'" : " không dùng 'ratio'"));
        if (def.modifiers().isEmpty() == p.has("value")) throw p.error(def.id() + (p.has("value") ? " không dùng 'value'" : " cần 'value'"));
        return new StatusEffect(def, p.number("value", 0), p.number("ratio", 0), p.integer("rounds", 2, 1), p.chance("chance", 1), Scope.parse(p));
    }

    @Override public void apply(Cast cast) {
        double power = status.tick() != Tick.NONE ? cast.actor().atk() * ratio : 0;
        for (Unit t : cast.recipients(to)) cast.battle().statuses().add(cast.actor(), t, status, value, power, rounds, chance);
    }
}
