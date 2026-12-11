package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;

public record SkillDefinition(
        String name,
        String description,
        SkillTargetType targetType,
        double multiplier,
        double healMultiplier,
        StatusEffectType effectType,
        double effectChance,
        int effectDuration,
        double effectPower,
        boolean grantsTeamShield,
        double teamShieldMult,
        double selfShieldMult,
        int firstCastRound,
        int cooldown,
        boolean cleansesAllies,
        boolean dispelsEnemies,
        boolean grantsTeamBuff,
        int hitCount
) {
    public SkillDefinition {
        hitCount = Math.max(1, hitCount);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower, false, 0.0, 0.0,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, 0.0,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, false, false, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, false, 1);
    }

    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower,
            boolean grantsTeamShield,
            double teamShieldMult,
            double selfShieldMult,
            int firstCastRound,
            int cooldown,
            boolean cleansesAllies,
            boolean dispelsEnemies,
            boolean grantsTeamBuff
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, 1);
    }

    public SkillDefinition withHitCount(int hits) {
        return new SkillDefinition(
                name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, Math.max(1, hits)
        );
    }
}
