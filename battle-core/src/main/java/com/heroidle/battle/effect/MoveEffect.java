package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.support.Params;

/** Dời chỗ trong một số hiệp, tính cả hiệp đang đánh. */
public record MoveEffect(Mode mode, int rounds, double chance) implements Effect {
    public enum Mode {
        /** Lùi hoặc kéo lên một hàng; hết chỗ thì địch nhận thêm sát thương. */
        PUSH, PULL,
        /** Đổi chỗ người ở tâm với đồng đội đứng sau nhất của họ. */
        SWAP,
        /** Kéo những người trong vùng về các ô trống gần tâm. */
        GATHER,
        /** Hàng trước và hàng sau đổi cho nhau. */
        FLIP_ROWS,
        SHUFFLE
    }

    static MoveEffect parse(Params p, BattleData data) {
        return new MoveEffect(p.choice("mode", Mode.class), p.integer("rounds", 2, 1), p.chance("chance", 1));
    }

    @Override public Phase phase() { return Phase.MOVE; }

    @Override public void apply(Cast cast) { cast.battle().movement().move(cast, this); }
}
