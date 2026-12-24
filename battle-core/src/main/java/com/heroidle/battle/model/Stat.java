package com.heroidle.battle.model;

/** Chỉ số mà buff, debuff có thể thay đổi. */
public enum Stat {
    /** Nhân theo phần trăm của chỉ số gốc. */
    ATK, DEF, SPD,
    /** Cộng thẳng vào chỉ số gốc. */
    CRIT, CRIT_DMG, EFF_HIT, EFF_RES,
    /** Gốc bằng 0, chỉ có từ buff, debuff. */
    DMG_DEALT, DMG_TAKEN, HEAL_DONE, HEAL_TAKEN, LIFESTEAL, REFLECT;

    public boolean percentOfBase() { return this == ATK || this == DEF || this == SPD; }
}
