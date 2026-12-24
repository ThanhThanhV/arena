package com.academy.arena.dto;

import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;

import com.fasterxml.jackson.annotation.JsonInclude;

import java.util.List;
import java.util.Map;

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
        String transformModelKey,
        @JsonInclude(JsonInclude.Include.NON_NULL) Map<String, UnitState> unitStates
) {
    /** Trạng thái và khiên của một đơn vị ở đầu hiệp, để HUD bỏ các hiệu ứng vừa hết hạn cuối hiệp trước. */
    public record UnitState(List<StatusEffectType> statuses, long shield) { }

    public BattleEventDto withUnitStates(Map<String, UnitState> states) {
        return new BattleEventDto(round, type, actorUnitId, targetUnitId, skillName, amount, shieldAfter, targetHpAfter,
                actorSkill1Cd, actorSkill2Cd, crit, factionCounter, appliedStatus, targetStatuses, actorStatuses,
                message, hitDamages, transformModelKey, states);
    }

    public BattleEventDto(int round, BattleEventType type, String actorUnitId, String targetUnitId, String skillName, long amount,
                          long shieldAfter, long targetHpAfter, int actorSkill1Cd, int actorSkill2Cd, boolean crit, boolean factionCounter,
                          StatusEffectType appliedStatus, List<StatusEffectType> targetStatuses, List<StatusEffectType> actorStatuses,
                          String message, List<Long> hitDamages, String transformModelKey) {
        this(round, type, actorUnitId, targetUnitId, skillName, amount, shieldAfter, targetHpAfter, actorSkill1Cd, actorSkill2Cd,
                crit, factionCounter, appliedStatus, targetStatuses, actorStatuses, message, hitDamages, transformModelKey, null);
    }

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
