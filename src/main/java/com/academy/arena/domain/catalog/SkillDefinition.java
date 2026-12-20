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
        int hitCount,
        double healMaxHpPct,
        boolean splitsDamageAcrossTargets,
        boolean revivesAlly,
        boolean shieldScalesWithHp,
        double skillLifeStealPct,
        boolean healSelfOnly,
        boolean ignoreControl,
        double selfMaxHpTrueDamagePct
) {
    public SkillDefinition {
        hitCount = Math.max(1, hitCount);
        healMaxHpPct = Math.max(0.0, healMaxHpPct);
        skillLifeStealPct = Math.max(0.0, Math.min(1.0, skillLifeStealPct));
        selfMaxHpTrueDamagePct = Math.max(0.0, Math.min(0.50, selfMaxHpTrueDamagePct));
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
            boolean grantsTeamBuff,
            int hitCount,
            double healMaxHpPct,
            boolean splitsDamageAcrossTargets,
            boolean revivesAlly,
            boolean shieldScalesWithHp,
            double skillLifeStealPct,
            boolean healSelfOnly
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct,
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly,
                false, 0.0);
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
            boolean grantsTeamBuff,
            int hitCount,
            double healMaxHpPct
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, healMaxHpPct,
                false, false, false, 0.0, false);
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
            boolean grantsTeamBuff,
            int hitCount
    ) {
        this(name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, 0.0);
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
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, Math.max(1, hits), healMaxHpPct,
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly
        );
    }

    public SkillDefinition withMaxHpHealPct(double pct) {
        return new SkillDefinition(
                name, description, targetType, multiplier, healMultiplier,
                effectType, effectChance, effectDuration, effectPower,
                grantsTeamShield, teamShieldMult, selfShieldMult,
                firstCastRound, cooldown, cleansesAllies, dispelsEnemies, grantsTeamBuff, hitCount, Math.max(0.0, pct),
                splitsDamageAcrossTargets, revivesAlly, shieldScalesWithHp, skillLifeStealPct, healSelfOnly
        );
    }
}
