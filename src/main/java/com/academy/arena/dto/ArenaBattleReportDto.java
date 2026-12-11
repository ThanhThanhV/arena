package com.academy.arena.dto;

public record ArenaBattleReportDto(
        BattleReportDto report,
        String opponentName,
        int oldRating,
        int newRating,
        int ratingDelta,
        long arenaCoinsGained
) {
}
