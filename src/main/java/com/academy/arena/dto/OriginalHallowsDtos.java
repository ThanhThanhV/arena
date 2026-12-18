package com.academy.arena.dto;

import java.util.List;

/** DTO cho E2 — Thánh Đường / Thánh Văn gốc (hallow_pb / UIMyHeroSacristy). */
public final class OriginalHallowsDtos {

    private OriginalHallowsDtos() {
    }

    public record CostItemDto(
            int itemId,
            String name,
            long icon,
            long required,
            long owned
    ) { }

    public record AttrBonusDto(
            int attrId,
            String label,
            long value,
            boolean percent,
            long nextDelta
    ) { }

    public record MissionItemDto(
            int id,
            int race,
            int needLv,
            int rewardItemId,
            String rewardName,
            long rewardIcon,
            int rewardQuality,
            long rewardCount,
            boolean reached,
            boolean claimed,
            boolean claimable
    ) { }

    public record HallowDetailDto(
            int race,
            String name,
            int icon,
            String desc,
            int lv,
            int maxLv,
            int exp,
            int maxExp,
            int stepExp,
            int advStage,
            int advStar,
            int advIndex,
            int advMaxIndex,
            int advNeedHallLv,
            int strongLv,
            int strongMaxLv,
            int strongNeedHallLv,
            List<AttrBonusDto> totalAttrs,
            List<AttrBonusDto> strongAttrs,
            List<CostItemDto> levelUpCosts,
            List<CostItemDto> advanceCosts,
            List<CostItemDto> strongCosts,
            boolean canLevelUp,
            boolean canAdvance,
            boolean canStrengthen,
            long resetAdvanceGems,
            List<MissionItemDto> missions
    ) { }

    public record HallowsOverviewDto(
            long gold,
            long gems,
            long totalBonusPower,
            int claimableMissions,
            List<HallowDetailDto> hallows
    ) { }

    public record HallowsActionResultDto(
            String message,
            boolean leveledUp,
            HallowsOverviewDto overview
    ) { }
}
