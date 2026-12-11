package com.academy.arena.domain.catalog;

import java.util.List;

public record StageDefinition(
        int stageNumber,
        int chapter,
        String stageCode,
        String title,
        String backgroundKey,
        boolean bossStage,
        List<EnemySpawn> enemies,
        long firstClearGems,
        int firstClearTickets,
        long firstClearGold,
        long firstClearExp,
        long firstClearStones,
        long repeatGold,
        long repeatExp,
        long repeatStones,
        long afkGoldPerMin,
        long afkExpPerMin,
        double afkStonesPerMin
) {
}
