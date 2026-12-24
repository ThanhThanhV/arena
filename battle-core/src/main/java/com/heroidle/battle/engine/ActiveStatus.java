package com.heroidle.battle.engine;

import com.heroidle.battle.model.StatusDef;

/** Một hiệu ứng đang nằm trên tướng. */
final class ActiveStatus {
    final StatusDef def;
    Unit source;
    double value;
    /** Máu mất hoặc hồi mỗi tầng, đã tính theo Công lúc gắn. */
    double power;
    int rounds;
    int stacks = 1;

    ActiveStatus(StatusDef def) { this.def = def; }
}
