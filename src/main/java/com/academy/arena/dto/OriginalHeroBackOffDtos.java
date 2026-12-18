package com.academy.arena.dto;

import java.util.List;

/** DTO cho hệ thống Cổng Xuyên Không (UIBackOff.lua): Giải Ước Anh Hùng (7-9★), Đổi Khế Ước (10★+), Giải Ước Cao Cấp (10★+ → 9★). */
public final class OriginalHeroBackOffDtos {

    private OriginalHeroBackOffDtos() {
    }

    public record ReturnDollDto(
            int itemId,
            String name,
            int star,
            int race,
            long icon,
            int count
    ) {
    }

    public record BackOffStateDto(
            long item1020Count,
            long item1021Count,
            long gems,
            int price1020Gems,
            int price1021Gems
    ) {
    }

    public record ReturnPreviewDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int race,
            int currentStars,
            int currentLevel,
            int targetStars,
            int targetLevel,
            boolean advancedMode,
            int costItemId,
            String costItemName,
            int costCount,
            long ownedCostCount,
            int selfCopiesCount,
            String selfModelId,
            List<ReturnDollDto> dolls,
            long goldRefunded,
            long heroExpRefunded,
            long breakthroughStonesRefunded
    ) {
    }

    public record BackOffActionResultDto(
            String message,
            long instanceId,
            int resultStars,
            int resultLevel,
            int selfCopiesGranted,
            List<ReturnDollDto> dollsGranted,
            long goldRefunded,
            long heroExpRefunded,
            long breakthroughStonesRefunded,
            BackOffStateDto state
    ) {
    }

    public record ConvertRequestDto(
            long sourceInstanceId,
            List<Long> costInstanceIds
    ) {
    }

    public record ConvertRuleDto(
            int star,
            int heroNumber,
            List<Integer> targetRaces,
            int costItemId,
            int costCount
    ) {
    }
}
