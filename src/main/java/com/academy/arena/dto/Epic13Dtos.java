package com.academy.arena.dto;

import java.util.List;

/** DTO cho Epic 13 (đợt 3 bám bản gốc): Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện. */
public final class Epic13Dtos {

    private Epic13Dtos() {
    }

    // ---------- Tầm Bảo ----------
    public record WheelSlotDto(int index, String code, String label, String icon, String rarity) {
    }

    public record MilestoneDto(int index, int luckRequired, String rewardLabel, boolean claimed, boolean claimable) {
    }

    public record TreasureStateDto(
            List<WheelSlotDto> normalWheel,
            List<WheelSlotDto> premiumWheel,
            int normalTickets,
            int premiumTickets,
            long normalGoldCost,
            long premiumGemCost,
            int luck,
            int luckMax,
            List<MilestoneDto> milestones,
            boolean freeRefreshAvailable,
            long secondsToFreeRefresh,
            long paidRefreshGems,
            List<String> history,
            long gold,
            long gems
    ) {
    }

    public record TreasureSpinResultDto(List<Integer> hitIndexes, List<String> rewards, TreasureStateDto state) {
    }

    // ---------- Triệu Hồi Hệ ----------
    public record FactionShopEntryDto(String templateCode, String name, String faction, String factionName,
                                      String factionColor, String assetKey, int cost) {
    }

    public record FactionSummonStateDto(int magicCrystals, int transmuteOrders, int heroCards,
                                        int cardsPerSummon, List<FactionShopEntryDto> shop) {
    }

    public record FactionSummonResultDto(List<SummonPullDto> pulls, String message, FactionSummonStateDto state) {
    }

    // ---------- Lịch Luyện ----------
    public record BountyQuestDto(
            int id,
            String name,
            int stars,
            int durationMinutes,
            int heroSlots,
            int minHeroStars,
            List<String> requiredFactions,
            String rewardLabel,
            List<Long> heroIds,
            long secondsLeft,
            String status
    ) {
    }

    public record BountyBoardDto(List<BountyQuestDto> quests, long refreshGemCost, List<Long> busyHeroIds) {
    }
}
