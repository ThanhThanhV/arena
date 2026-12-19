package com.academy.arena.dto;

import java.util.List;

/** DTOs cho C13 (Huy Hiệu Thợ Săn + Chiến Lệnh gốc) & C11 (Quà 8 Ngày gốc). */
public final class OriginalActivityDtos {

    private OriginalActivityDtos() { }

    public record RewardItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record HunterMissionDto(
            int id,
            int type,
            String name,
            int progress,
            int target,
            int jumpId,
            boolean completed,
            boolean claimed,
            List<RewardItemDto> rewards
    ) { }

    public record HunterTierPreviewDto(
            int id,
            String title,
            String desc,
            boolean unlocked,
            boolean current,
            List<RewardItemDto> levelUpRewards
    ) { }

    public record HunterOverviewDto(
            int level,
            int maxLevel,
            String title,
            String desc,
            int badgeStage,
            boolean graduated,
            int completedMissions,
            int totalMissions,
            boolean canLevelUp,
            List<RewardItemDto> levelUpRewards,
            List<HunterMissionDto> currentMissions,
            List<HunterTierPreviewDto> tiers
    ) { }

    public record EightDayEntryDto(
            int day,
            String title,
            boolean highlight,
            long heroId,
            String heroName,
            String heroHead,
            boolean unlocked,
            boolean claimed,
            boolean claimable,
            List<RewardItemDto> rewards
    ) { }

    public record EightDaysOverviewDto(
            int daysUnlocked,
            int claimedCount,
            int claimableCount,
            List<EightDayEntryDto> days
    ) { }

    public record WarPassTierDto(
            int level,
            int needExp,
            boolean reached,
            boolean freeClaimed,
            boolean eliteClaimed,
            boolean canClaimFree,
            boolean canClaimElite,
            List<RewardItemDto> freeRewards,
            List<RewardItemDto> eliteRewards
    ) { }

    public record WarPassOverviewDto(
            int level,
            int maxLevel,
            int exp,
            int expPerLevel,
            boolean eliteUnlocked,
            int eliteUnlockGemCost,
            int buyLevelGemCost,
            int claimableCount,
            List<WarPassTierDto> tiers
    ) { }

    public record FundMilestoneDto(
            int index,
            int target,
            boolean reached,
            boolean freeClaimed,
            boolean eliteClaimed,
            boolean canClaimFree,
            boolean canClaimElite,
            List<RewardItemDto> freeRewards,
            List<RewardItemDto> eliteRewards
    ) { }

    public record FundTrackDto(
            String code,
            String name,
            String metricLabel,
            int currentProgress,
            boolean eliteUnlocked,
            int eliteUnlockGemCost,
            int claimableCount,
            List<FundMilestoneDto> milestones
    ) { }

    public record OriginalActivityOverviewDto(
            HunterOverviewDto hunter,
            EightDaysOverviewDto eightDays,
            WarPassOverviewDto warPass,
            int totalRedDots,
            int hunterClaimableCount,
            int fundClaimableCount,
            List<Integer> unlockedHunterHeads,
            List<FundTrackDto> funds
    ) { }

    public record ActivityActionResultDto(
            String message,
            List<RewardItemDto> rewards,
            String grantedHeroName,
            OriginalActivityOverviewDto overview
    ) { }
}
