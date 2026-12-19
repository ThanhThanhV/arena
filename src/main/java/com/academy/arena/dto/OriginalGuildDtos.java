package com.academy.arena.dto;

import java.util.List;

/** DTOs cho C9 — Bang Hội gốc (/api/original/guild/**). */
public final class OriginalGuildDtos {

    private OriginalGuildDtos() { }

    public record RewardItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record BuildTierDto(
            int id,
            String description,
            int costItemId,
            long costAmount,
            long contributionGain,
            long guildExpGain,
            boolean usedToday
    ) { }

    public record ActiveMissionDto(
            int id,
            String name,
            int progress,
            int target,
            int activeReward,
            boolean completed,
            boolean claimed
    ) { }

    public record ActiveOverviewDto(
            int activePoints,
            int memberLevel,
            int claimedLevel,
            int maxLevel,
            int nextLevelPoints,
            long bonusAtk,
            long bonusHp,
            boolean canClaimLevelReward,
            List<RewardItemDto> nextLevelRewards,
            List<ActiveMissionDto> missions
    ) { }

    public record RedTypeDto(
            int typeId,
            String name,
            int issued,
            int itemId,
            long itemCount,
            int sendCostGems,
            int fixedItemId,
            long fixedItemCount,
            int sentToday,
            int dailyLimit
    ) { }

    public record RedEnvelopeEntryDto(
            String id,
            int typeId,
            String name,
            String senderName,
            int itemId,
            long totalAmount,
            long remainingAmount,
            int totalSlots,
            int claimedCount,
            boolean claimedByMe,
            String createdAt
    ) { }

    public record CopyChapterDto(
            int chapter,
            int maxChapter,
            String name,
            String bossName,
            long bossShapeId,
            long bossMaxHp,
            long bossRemainingHp,
            int buffLevel,
            int buffCostGems,
            int attemptsLeft,
            int attemptsLimit,
            long myDamageToday,
            List<RewardItemDto> hitRewards,
            List<RewardItemDto> killRewards,
            int buyLeft,
            int buyLimit,
            int nextBuyCostGems,
            long lastCopyDamage,
            boolean canSweep
    ) { }

    public record BossRewardMilestoneDto(
            int index,
            long damageThreshold,
            int boxType,
            boolean reached,
            boolean claimed,
            List<RewardItemDto> rewards
    ) { }

    public record GuildBossOverviewDto(
            int bracketId,
            String bossName,
            long bossShapeId,
            int attemptsLeft,
            int attemptsLimit,
            long myDamageToday,
            List<BossRewardMilestoneDto> milestones
    ) { }

    public record GuildLogDto(String id, String timestamp, String text) { }

    public record OriginalGuildOverviewDto(
            boolean inGuild,
            Long guildId,
            String guildName,
            int guildLevel,
            long guildExp,
            long guildNextExp,
            int memberLimit,
            long contributionOwned,
            boolean buildUsedToday,
            List<BuildTierDto> builds,
            ActiveOverviewDto active,
            List<RedTypeDto> redTypes,
            List<RedEnvelopeEntryDto> redEnvelopes,
            CopyChapterDto copy,
            GuildBossOverviewDto boss,
            List<GuildLogDto> logs,
            boolean hasRedDot
    ) { }

    public record GuildActionResultDto(
            String message,
            List<RewardItemDto> rewards,
            OriginalGuildOverviewDto overview
    ) { }

    public record GuildBattleResultDto(
            String message,
            long damageDealt,
            boolean bossDefeated,
            List<RewardItemDto> rewards,
            BattleReportDto battle,
            OriginalGuildOverviewDto overview
    ) { }
}
