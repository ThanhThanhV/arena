package com.academy.arena.dto;

import java.util.List;

public record ArenaOverviewDto(
        int rating,
        int peakRating,
        String rankTierName,
        int playerRank,
        int wins,
        int losses,
        long arenaCoins,
        int dailyAttemptsUsed,
        int dailyAttemptsLimit,
        boolean dailyRewardClaimed,
        long dailyRewardCoins,
        long dailyRewardGems,
        long defensePower,
        List<Long> defenseSlotHeroIds,
        List<OpponentDto> opponents,
        List<LeaderboardEntryDto> leaderboard,
        List<ShopStateDto.ShopOfferDto> shopOffers
) {
    public record OpponentDto(
            int index,
            String name,
            String title,
            int rating,
            long combatPower,
            List<String> heroIcons,
            List<String> heroNames,
            String auraName
    ) {
    }

    public record LeaderboardEntryDto(
            int rank,
            String name,
            String title,
            int rating,
            long combatPower,
            boolean isPlayer
    ) {
    }
}
