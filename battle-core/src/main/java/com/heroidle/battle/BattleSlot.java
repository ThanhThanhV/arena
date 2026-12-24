package com.heroidle.battle;

import com.heroidle.battle.model.HeroDef;

/** Một tướng ra trận. cell = hàng × 3 + làn; hàng 0 là hàng trước. */
public record BattleSlot(HeroDef hero, int cell, int level) {
    public BattleSlot {
        if (cell < 0 || cell > 8) throw new IllegalArgumentException("Ô phải từ 0 đến 8");
        if (level < 1) throw new IllegalArgumentException("Cấp phải từ 1");
    }
}
