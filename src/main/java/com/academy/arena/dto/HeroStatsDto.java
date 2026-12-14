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
        long combatPower
) {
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
                newPower
        );
    }
}
