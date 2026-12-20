package com.academy.arena.dto;

import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;

import java.util.List;

public record BattleEventDto(
        int round,
        BattleEventType type,
        String actorUnitId,
        String targetUnitId,
        String skillName,
        long amount,
        long shieldAfter,
        long targetHpAfter,
        int actorSkill1Cd,
        int actorSkill2Cd,
        boolean crit,
        boolean factionCounter,
        StatusEffectType appliedStatus,
        List<StatusEffectType> targetStatuses,
        List<StatusEffectType> actorStatuses,
        String message,
        List<Long> hitDamages,
        String transformModelKey
) {
    public BattleEventDto {
        hitDamages = hitDamages == null ? List.of() : List.copyOf(hitDamages);
    }

    public BattleEventDto(
            int round,
            BattleEventType type,
            String actorUnitId,
            String targetUnitId,
            String skillName,
            long amount,
            long shieldAfter,
            long targetHpAfter,
            int actorSkill1Cd,
            int actorSkill2Cd,
            boolean crit,
            boolean factionCounter,
            StatusEffectType appliedStatus,
            List<StatusEffectType> targetStatuses,
            List<StatusEffectType> actorStatuses,
            String message,
            List<Long> hitDamages
    ) {
        this(round, type, actorUnitId, targetUnitId, skillName, amount, shieldAfter, targetHpAfter,
                actorSkill1Cd, actorSkill2Cd, crit, factionCounter, appliedStatus, targetStatuses, actorStatuses,
                message, hitDamages, null);
    }

    public BattleEventDto(
            int round,
            BattleEventType type,
            String actorUnitId,
            String targetUnitId,
            String skillName,
            long amount,
            long shieldAfter,
            long targetHpAfter,
            int actorSkill1Cd,
            int actorSkill2Cd,
            boolean crit,
            boolean factionCounter,
            StatusEffectType appliedStatus,
            List<StatusEffectType> targetStatuses,
            List<StatusEffectType> actorStatuses,
            String message
    ) {
        this(round, type, actorUnitId, targetUnitId, skillName, amount, shieldAfter, targetHpAfter,
                actorSkill1Cd, actorSkill2Cd, crit, factionCounter, appliedStatus, targetStatuses, actorStatuses,
                message, List.of(), null);
    }
}
