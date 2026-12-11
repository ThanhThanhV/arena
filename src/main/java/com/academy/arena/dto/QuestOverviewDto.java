package com.academy.arena.dto;

import java.util.List;

public record QuestOverviewDto(
        List<QuestEntryDto> daily,
        List<QuestEntryDto> weekly,
        List<QuestEntryDto> achievements,
        int claimableCount
) {
    public record QuestEntryDto(
            String code,
            String category,
            String title,
            String description,
            int progress,
            int target,
            boolean completed,
            boolean claimed,
            String rewardSummary,
            long vipExpReward
    ) {
    }
}
