package com.academy.arena.dto;

import java.util.List;

/** DTO cho hệ thống Triệu Hồi 97 tướng gốc (TAB_WildCatch / TAB_Drop / TAB_WildCatchLv / TAB_WildCatchLucky). */
public final class OriginalHeroSummonDtos {

    private OriginalHeroSummonDtos() {
    }

    public record OriginalSummonStateDto(
            int normalTickets,
            int premiumTickets,
            long gems,
            int friendshipPoints,
            int summonPoints,
            int luckyGoal,
            boolean canRedeemLucky,
            long ownedOriginalHeroes,
            int maxHeroSlots,
            boolean tutorialFirstSummonAvailable,
            int pityCounter,
            int pityThreshold,
            int pullsUntilGuaranteedFiveStar,
            int ssPityCounter,
            int ssPityThreshold,
            boolean normalFreeAvailable,
            boolean premiumFreeAvailable,
            long secondsUntilDailyReset,
            int normalSingleTickets,
            int normalTenTickets,
            int premiumSingleTickets,
            long premiumSingleGems,
            int premiumTenTickets,
            long premiumTenGemsPerTicket,
            int friendSinglePoints,
            int friendTenPoints
    ) {
    }

    public record OriginalSummonPullDto(
            long instanceId,
            long originalHeroId,
            String name,
            String originalName,
            int race,
            int type,
            int quality,
            int stars,
            String modelId,
            long sourceDropId,
            boolean isNew,
            boolean pityTriggered,
            boolean rareFiveStar,
            boolean storedAsShards,   // chế độ "Lưu kho": tướng đã tách thành mảnh (instanceId = 0)
            int shardItemId,
            int shardCount
    ) {
        public OriginalSummonPullDto(long instanceId, long originalHeroId, String name, String originalName, int race,
                                     int type, int quality, int stars, String modelId, long sourceDropId, boolean isNew,
                                     boolean pityTriggered, boolean rareFiveStar) {
            this(instanceId, originalHeroId, name, originalName, race, type, quality, stars, modelId, sourceDropId,
                    isNew, pityTriggered, rareFiveStar, false, 0, 0);
        }
    }

    public record OriginalSummonResultDto(
            String banner,
            int count,
            boolean usedFreePull,
            int ticketsSpent,
            long gemsSpent,
            int friendshipPointsSpent,
            int summonPointsGained,
            List<OriginalSummonPullDto> pulls,
            OriginalSummonStateDto state
    ) {
    }
}
