package com.academy.arena.dto;

import java.util.List;

public record BattleReportDto(
        int stageNumber,
        String stageCode,
        String stageTitle,
        String backgroundKey,
        boolean victory,
        int totalRounds,
        FactionAuraDto playerAura,
        FactionAuraDto enemyAura,
        List<BattleUnitSnapshotDto> initialUnits,
        List<BattleEventDto> events,
        RewardBundleDto rewards,
        SupportVehicleBattleDto playerVehicle,
        BattleUnitSnapshotDto playerReinforcement
) {
    public record SupportVehicleBattleDto(
            int strengLevel,
            int reformLevel,
            int modelId,
            String name,
            int animation,
            String effectDesc,
            double reinforcementSpdBonusPct
    ) { }

    public BattleReportDto(
            int stageNumber,
            String stageCode,
            String stageTitle,
            String backgroundKey,
            boolean victory,
            int totalRounds,
            FactionAuraDto playerAura,
            FactionAuraDto enemyAura,
            List<BattleUnitSnapshotDto> initialUnits,
            List<BattleEventDto> events,
            RewardBundleDto rewards
    ) {
        this(stageNumber, stageCode, stageTitle, backgroundKey, victory, totalRounds,
                playerAura, enemyAura, initialUnits, events, rewards, null, null);
    }
}
