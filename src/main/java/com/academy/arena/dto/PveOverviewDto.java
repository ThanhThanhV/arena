package com.academy.arena.dto;

import com.academy.arena.domain.enums.DungeonType;
import com.academy.arena.domain.enums.Faction;

import java.util.List;

public record PveOverviewDto(
        int highestTowerFloor,
        int maxTowerFloor,
        long nextTowerRecommendedPower,
        List<FactionTowerStatusDto> factionTowers,
        List<DungeonStatusDto> dungeons,
        BossStatusDto boss
) {
    public record FactionTowerStatusDto(
            Faction faction,
            String factionName,
            String factionColor,
            int highestFloor,
            int maxFloor,
            int ownedHeroCount,
            long nextRecommendedPower
    ) {
    }

    public record DungeonStatusDto(
            DungeonType type,
            String name,
            String icon,
            String description,
            int usedToday,
            int maxDaily,
            List<DungeonTierInfo> tiers
    ) {
    }

    public record DungeonTierInfo(
            int tier,
            String label,
            long recommendedPower,
            String rewardSummary
    ) {
    }

    public record BossStatusDto(
            String name,
            String title,
            long bossHp,
            int attemptsUsed,
            int maxDailyAttempts,
            long dailyDamage,
            long bestDamage,
            List<BossMilestoneDto> milestones
    ) {
    }

    public record BossMilestoneDto(
            int index,
            long damageThreshold,
            long gold,
            long gems,
            int tickets,
            String bonusItemName,
            boolean reached,
            boolean claimed
    ) {
    }
}
