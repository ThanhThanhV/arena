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
        RewardBundleDto rewards
) {
}
