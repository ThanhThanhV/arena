package com.academy.arena.dto;

import java.util.List;

/** DTO cho C8 — Thám Hiểm / Phái Cử gốc (UIRisks / UIRisksDispatch / adventure_pb). */
public final class OriginalRisksDtos {

    private OriginalRisksDtos() {
    }

    public record RewardPreviewDto(
            int itemId,
            String name,
            int quality,
            long icon,
            long count
    ) { }

    public record MissionSlotDto(
            int slotId,
            int missionId,
            String name,
            int quality,
            String explain,
            int needHero,
            List<Integer> needStars,
            List<Integer> needRaces,
            int costItemId,
            int costAmount,
            int lastHours,
            long durationSeconds,
            int speedUpGemCost,
            String status, // IDLE, IN_PROGRESS, COMPLETED
            List<Long> heroInstanceIds,
            long startedAtEpochMs,
            long finishAtEpochMs,
            long remainingSeconds,
            List<RewardPreviewDto> rewards
    ) { }

    public record RisksOverviewDto(
            long riskValue,
            long riskValueMax,
            long gems,
            int freeRefreshLeft,
            int refreshGemCost,
            long refreshTicketCount,
            int refreshTicketItemId,
            int refreshUsedToday,
            int totalCompleted,
            int claimableCount,
            boolean privilegePurpleActive,
            boolean privilegeOrangeActive,
            List<Long> busyHeroInstanceIds,
            List<MissionSlotDto> missions
    ) { }

    public record DispatchRequest(
            List<Long> heroInstanceIds
    ) { }

    public record RisksActionResultDto(
            String message,
            List<RewardPreviewDto> rewards,
            RisksOverviewDto overview
    ) { }
}
