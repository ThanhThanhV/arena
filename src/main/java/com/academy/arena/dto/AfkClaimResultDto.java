package com.academy.arena.dto;

public record AfkClaimResultDto(
        long goldGained,
        long expGained,
        long stonesGained,
        boolean quickBattle,
        int normalTicketsGained,
        int friendshipPointsGained,
        long gemsSpent
) {
}
