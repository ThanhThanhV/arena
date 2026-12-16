package com.academy.arena.dto;

import java.util.List;

/** DTO cho Thức Tỉnh (TAB_ElevateStar), Tái Sinh (Reset) và Điều Trả (Dismantle) tướng gốc. */
public final class OriginalHeroAwakeningDtos {

    private OriginalHeroAwakeningDtos() {
    }

    public record FodderRequirementDto(
            String matchKind, // SELF, SPECIFIC_HERO, SAME_RACE, ANY_RACE
            long targetValue, // 0, specific heroGroup/id, race 1..5, or -1
            String label,
            int requiredStars,
            int count
    ) {
    }

    public record FodderCandidateDto(
            long instanceId,
            long originalHeroId,
            long heroGroupId,
            String name,
            int race,
            int stars,
            int level,
            String modelId
    ) {
    }

    public record AwakenPreviewDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int currentStars,
            int nextStars,
            boolean canAwakenFurther,
            int nextMaxLevel,
            int nextMaxBreakthrough,
            long breakthroughStoneCost,
            long soulCoinCost,
            List<FodderRequirementDto> requirements,
            List<FodderCandidateDto> candidates
    ) {
    }

    public record AwakenRequestDto(List<Long> fodderInstanceIds) {
    }

    public record RefundSummaryDto(
            long goldRefunded,
            long heroExpRefunded,
            long breakthroughStonesRefunded,
            long soulCoinsRefunded
    ) {
    }

    public record AwakenResultDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int newStars,
            int newMaxLevel,
            int newMaxBreakthrough,
            int foddersConsumed,
            RefundSummaryDto fodderRefund,
            String message
    ) {
    }

    public record ResetOrDismantleResultDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            String action,
            RefundSummaryDto refund,
            String message
    ) {
    }

    public record BatchDismantleRequestDto(List<Long> instanceIds) {
    }

    public record BatchDismantleResultDto(
            int dismantledCount,
            RefundSummaryDto refund,
            String message
    ) {
    }
}
