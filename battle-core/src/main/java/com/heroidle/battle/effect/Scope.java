package com.heroidle.battle.effect;

import com.heroidle.battle.support.Params;

/** Hiệu ứng áp lên ai, so với chiêu chứa nó. */
public enum Scope {
    TARGETS,
    SELF,
    /** Đồng đội của mục tiêu, đứng liền ô với mục tiêu. */
    AROUND;

    static Scope parse(Params p) { return p.choice("to", Scope.class, TARGETS); }
}
