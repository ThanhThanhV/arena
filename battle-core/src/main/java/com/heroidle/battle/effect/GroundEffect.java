package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.StatusDef;
import com.heroidle.battle.model.StatusDef.Tick;
import com.heroidle.battle.support.Params;

/** Phủ hiệu ứng mất máu lên các ô của vùng chiêu. Ai đứng trên ô đó cuối hiệp thì chịu. */
public record GroundEffect(StatusDef status, double ratio, int rounds) implements Effect {
    static GroundEffect parse(Params p, BattleData data) {
        StatusDef def = data.status(p.string("status"));
        if (def.tick() != Tick.DAMAGE_EACH_ROUND) throw p.error("GROUND cần hiệu ứng mất máu mỗi hiệp");
        return new GroundEffect(def, p.number("ratio"), p.integer("rounds", 2, 1));
    }

    @Override public void apply(Cast cast) {
        cast.battle().field().cover(cast.targetSideAttacker(), cast.cells(), status.id(), Math.round(cast.actor().atk() * ratio), rounds);
        cast.battle().log().add("GROUND", "actor", cast.actor().uid(), "side", cast.targetSideAttacker() ? "ATTACKER" : "DEFENDER",
                "cells", cast.cells(), "status", status.id(), "rounds", rounds);
    }
}
