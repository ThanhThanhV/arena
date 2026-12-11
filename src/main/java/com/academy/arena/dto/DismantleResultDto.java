package com.academy.arena.dto;

public record DismantleResultDto(
        long soulCoinsGained,
        long goldRefunded,
        long expRefunded,
        long stonesRefunded
) {
}
