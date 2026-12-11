package com.academy.arena.dto;

public record AfkStatusDto(
        long elapsedSeconds,
        long maxSeconds,
        long accruedGold,
        long accruedExp,
        long accruedStones,
        long goldPerMin,
        long expPerMin,
        double stonesPerMin,
        String currentAfkStageCode
) {
}
