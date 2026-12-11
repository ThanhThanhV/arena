package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.StatusEffectType;

public record ArtifactDefinition(
        String code,
        String name,
        String title,
        String description,
        int triggerEveryRounds,
        SkillTargetType skillTargetType,
        double damageMult,
        double healHpPct,
        double shieldHpPct,
        StatusEffectType statusEffect,
        double effectChance,
        int effectDuration,
        int cooldownReduction,
        double passiveHpPct,
        double passiveAtkPct,
        int passiveSpdFlat,
        long unlockGems,
        String colorHex
) {
}
