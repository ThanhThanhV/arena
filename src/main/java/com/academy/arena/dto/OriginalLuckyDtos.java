package com.academy.arena.dto;

import java.util.List;

/** DTO cho C7 — Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox). */
public final class OriginalLuckyDtos {

    private OriginalLuckyDtos() {
    }

    public record WheelSlotDto(
            int slotIndex,
            int itemId,
            String name,
            int quality,
            long icon,
            int itemType,
            long count,
            boolean rare,
            int weight
    ) { }

    public record MilestoneRewardDto(
            int itemId,
            String name,
            int quality,
            long icon,
            long count
    ) { }

    public record MilestoneDto(
            int index,
            int pointsRequired,
            boolean claimed,
            boolean claimable,
            List<MilestoneRewardDto> previewRewards
    ) { }

    public record HistoryItemDto(
            int type,
            int itemId,
            String name,
            long count,
            boolean rare,
            long epochMs
    ) { }

    public record WheelModeDto(
            int type,
            int ticketItemId,
            long ticketsOwned,
            int singleTimes,
            int singleTicketCost,
            int multiTimes,
            int multiTicketCost,
            int fallbackGemPerTicket,
            int luck,
            int luckMax,
            boolean freeRefreshAvailable,
            long secondsToFreeRefresh,
            int paidRefreshGems,
            String probabilityText,
            List<WheelSlotDto> slots,
            List<MilestoneDto> milestones
    ) { }

    public record LuckyOverviewDto(
            long gems,
            long luckyShopPoints,
            WheelModeDto normal,
            WheelModeDto premium,
            List<HistoryItemDto> history
    ) { }

    public record SpinResultDto(
            String message,
            int type,
            int spinTimes,
            List<Integer> hitSlotIndexes,
            List<MilestoneRewardDto> rewards,
            LuckyOverviewDto overview
    ) { }

    public record ClaimMilestoneResultDto(
            String message,
            List<MilestoneRewardDto> rewards,
            LuckyOverviewDto overview
    ) { }
}
