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
        double teamShieldMult
) {
    public SkillDefinition(
            String name,
            String description,
            SkillTargetType targetType,
            double multiplier,
            double healMultiplier,
            StatusEffectType effectType,
            double effectChance,
            int effectDuration,
            double effectPower
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower, false, 0.0);
    }
}
