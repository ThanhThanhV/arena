package com.academy.arena.dto;

public record BatchHeroReturnResultDto(
        String mode,
        int processedCount,
        long soulCoinsGained,
        long goldRefunded,
        long heroExpRefunded,
        long breakthroughStonesRefunded,
        int shardsGained,
        String message
) {
}
