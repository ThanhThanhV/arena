package com.academy.arena.dto;

public record StageSummaryDto(
        int stageNumber,
        int chapter,
        String stageCode,
        String title,
        String backgroundKey,
        boolean bossStage,
        boolean cleared,
        boolean unlocked,
        int enemyCount,
        long recommendedPower,
        long firstClearGems,
        int firstClearTickets,
        long firstClearGold
) {
}
