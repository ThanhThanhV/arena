package com.academy.arena.dto;

import java.util.List;

/** DTO cho Đồ Giám (Codex) và Skin (TAB_Shero / models[]) của 97 tướng gốc APK. */
public final class OriginalHeroCodexSkinDtos {

    private OriginalHeroCodexSkinDtos() {
    }

    public record OriginalCodexEntryDto(
            long originalHeroId,
            String name,
            String originalName,
            int race,
            String raceName,
            int type,
            String typeName,
            int initialStar,
            String modelId,
            int skinCount,
            boolean unlocked,
            boolean claimed,
            long rewardGems,
            int rewardItemId,
            String sex,
            String weapon,
            String born,
            String biography
    ) {
    }

    public record OriginalCodexOverviewDto(
            int totalPlayable,
            int unlockedCount,
            int claimedCount,
            long claimableGems,
            List<OriginalCodexEntryDto> entries
    ) {
    }

    public record OriginalCodexClaimResultDto(
            long originalHeroId,
            String heroName,
            long gemsAwarded,
            long totalGems
    ) {
    }

    public record OriginalSkinOptionDto(
            String modelId,
            boolean isDefault,
            boolean available,
            boolean owned,
            boolean equipped,
            long gemCost
    ) {
    }

    public record OriginalHeroSkinsDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            String defaultModelId,
            String equippedModelId,
            long playerGems,
            List<OriginalSkinOptionDto> skins
    ) {
    }
}
