package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho hệ thống nhiệm vụ gốc (mission_pb: Daily / DailyActive / Achievement / MainTask). */
public final class OriginalMissionDtos {

    private OriginalMissionDtos() {
    }

    public record RewardPreviewDto(int itemId, String name, int quality, long icon, long count) { }

    public record MissionItemDto(
            int id,
            String category,
            int type,
            int groupId,
            String title,
            int progress,
            int target,
            int enliven,
            boolean completed,
            boolean claimed,
            boolean claimable,
            String rewardSummary,
            List<RewardPreviewDto> rewards
    ) { }

    public record DailyActiveChestDto(
            int id,
            int enlivenRequired,
            boolean unlocked,
            boolean claimed,
            boolean claimable,
            String rewardSummary,
            List<RewardPreviewDto> rewards
    ) { }

    public record MissionOverviewDto(
            int dailyEnliven,
            int maxDailyEnliven,
            int claimableDailyCount,
            int claimableAchievementCount,
            int claimableMainTaskCount,
            List<MissionItemDto> daily,
            List<DailyActiveChestDto> dailyActive,
            List<MissionItemDto> achievements,
            List<MissionItemDto> mainTasks
    ) { }

    public record MissionClaimResultDto(
            String category,
            int id,
            int dailyEnliven,
            List<GrantedItem> award,
            String message
    ) { }
}
