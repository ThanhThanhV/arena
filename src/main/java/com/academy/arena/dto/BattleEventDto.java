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
        int amount,
        int shieldAfter,
        int targetHpAfter,
        int actorRageAfter,
        int targetRageAfter,
        boolean crit,
        boolean factionCounter,
        StatusEffectType appliedStatus,
        List<StatusEffectType> targetStatuses,
        List<StatusEffectType> actorStatuses,
        String message
) {
}
