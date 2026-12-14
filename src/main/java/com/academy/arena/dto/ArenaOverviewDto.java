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
        List<ShopStateDto.ShopOfferDto> shopOffers,
        // Epic 12 / BL-58 — theo bản gốc: vé khiêu chiến, bỏ qua sau 10 trận, lịch sử, rương mùa đấu
        int challengeTickets,
        long challengeTicketGemCost,
        boolean skipUnlocked,
        List<HistoryEntryDto> history,
        int seasonBattles,
        long seasonEndsInSeconds,
        List<SeasonChestDto> seasonChests
) {
    public record OpponentDto(
            int index,
            String name,
            String title,
            int rating,
            long combatPower,
            List<String> heroIcons,
            List<String> heroNames,
            String auraName,
            List<String> heroAssetKeys,
            boolean realPlayer,
            Long playerId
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

    public record HistoryEntryDto(long epochSeconds, String opponentName, boolean victory, int ratingDelta) {
    }

    public record SeasonChestDto(int index, int battlesRequired, long gems, long arenaCoins, boolean claimed, boolean claimable) {
    }
}
