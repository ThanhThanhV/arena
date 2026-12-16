package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho Điện Anh Linh ({@code UIHeroUpload} — {@code TAB_HeroSoul} & {@code TAB_HeroSoulReward}). */
public final class OriginalHeroUploadDtos {

    private OriginalHeroUploadDtos() { }

    public record ItemPreviewDto(int itemId, String name, int quality, long icon, long count) { }

    public record UploadedSoulDto(
            int index,
            long heroId,
            String name,
            int race,
            int stars,
            int score,
            String headIcon,
            String modelId,
            String dialogue,
            int rebornGemCost
    ) { }

    public record EligibleHeroDto(
            long instanceId,
            long heroId,
            String name,
            int race,
            int stars,
            int level,
            int score,
            String headIcon,
            boolean hasSoulBonus
    ) { }

    public record AchievementTierDto(
            int id,
            int minScore,
            int maxScore,
            int picId,
            boolean claimed,
            boolean claimable,
            List<ItemPreviewDto> rewards
    ) { }

    public record OverviewDto(
            int totalScore,
            int uploadedCount,
            int maxSlots,
            int currentTierId,
            int currentTierPicId,
            boolean dailyGiftAvailable,
            boolean dailyGiftClaimedToday,
            List<ItemPreviewDto> dailyRewardPreview,
            List<UploadedSoulDto> uploaded,
            List<EligibleHeroDto> eligible,
            List<AchievementTierDto> achievements
    ) { }

    public record UploadRequestDto(List<Long> instanceIds) { }

    public record ActionResultDto(
            String message,
            int totalScore,
            List<GrantedItem> award
    ) { }
}
