package com.academy.arena.dto;

public record AfkStatusDto(
        long elapsedSeconds,
        long maxSeconds,
        long accruedGold,
        long accruedExp,
        long accruedStones,
        double goldPerMin,
        double expPerMin,
        double stonesPerMin,
        String currentAfkStageCode
) {
}
