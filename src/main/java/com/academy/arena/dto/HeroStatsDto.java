package com.academy.arena.dto;

public record HeroStatsDto(
        long hp,
        long atk,
        long def,
        int spd,
        double critRate,
        double critResist,
        double critDamage,
        double accuracy,
        double dodge,
        double armorPierce,
        double damageBonus,
        double damageReduction,
        double effectHit,
        double effectResist,
        double lifeSteal,
        double healBonus,
        long combatPower,
        Extra extra
) {
    /**
     * Thuộc tính gốc không gộp được vào các chỉ số chung (TAB_Attribute 16, 17, 112, 120..127).
     * Nhóm pvp* chỉ có tác dụng khi hai bên đều là đội của người chơi.
     */
    public record Extra(double physReduction, double magicReduction, double healReceived, double critGuard, double abnormalGuard,
                        double pvpDamage, double pvpReduction, double pvpControl, double pvpControlResist, double pvpCrit, double pvpCritResist) {
        public static final Extra NONE = new Extra(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        /** Cộng thêm các dòng thuộc tính gốc (phần vạn; 127 là điểm phẳng). */
        public Extra plus(java.util.function.IntToDoubleFunction attr) {
            return new Extra(physReduction + attr.applyAsDouble(16) / 10000.0, magicReduction + attr.applyAsDouble(17) / 10000.0,
                    healReceived + attr.applyAsDouble(112) / 10000.0, critGuard + attr.applyAsDouble(120) / 10000.0,
                    abnormalGuard + attr.applyAsDouble(127),
                    pvpDamage + attr.applyAsDouble(121) / 10000.0, pvpReduction + attr.applyAsDouble(122) / 10000.0,
                    pvpControl + attr.applyAsDouble(123) / 10000.0, pvpControlResist + attr.applyAsDouble(124) / 10000.0,
                    pvpCrit + attr.applyAsDouble(125) / 10000.0, pvpCritResist + attr.applyAsDouble(126) / 10000.0);
        }
    }

    public HeroStatsDto {
        extra = extra == null ? Extra.NONE : extra;
    }

    public HeroStatsDto(long hp, long atk, long def, int spd, double critRate, double critResist, double critDamage, double accuracy,
                        double dodge, double armorPierce, double damageBonus, double damageReduction, double effectHit,
                        double effectResist, double lifeSteal, double healBonus, long combatPower) {
        this(hp, atk, def, spd, critRate, critResist, critDamage, accuracy, dodge, armorPierce, damageBonus, damageReduction,
                effectHit, effectResist, lifeSteal, healBonus, combatPower, Extra.NONE);
    }

    public HeroStatsDto withExtra(Extra value) {
        return new HeroStatsDto(hp, atk, def, spd, critRate, critResist, critDamage, accuracy, dodge, armorPierce, damageBonus,
                damageReduction, effectHit, effectResist, lifeSteal, healBonus, combatPower, value);
    }

    /**
     * Backward-compatible 6-arg constructor with neutral defaults for extended combat attributes.
     */
    public HeroStatsDto(long hp, long atk, long def, int spd, double critRate, long combatPower) {
        this(hp, atk, def, spd, critRate,
                0.0, 1.50, 1.00, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                combatPower);
    }

    public HeroStatsDto withCoreStats(long newHp, long newAtk, long newDef, int newSpd, double newCritRate, long newPower) {
        return new HeroStatsDto(
                newHp, newAtk, newDef, newSpd, newCritRate,
                critResist, critDamage, accuracy, dodge, armorPierce,
                damageBonus, damageReduction, effectHit, effectResist, lifeSteal, healBonus,
                newPower, extra
        );
    }
}
