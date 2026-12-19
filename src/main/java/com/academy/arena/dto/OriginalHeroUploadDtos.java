package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;
import java.util.Map;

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
            int rebornGemCost,
            int rebornDollItemId,
            String rebornDollName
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
            boolean hasSoulBonus,
            int sendBackDollItemId,
            String sendBackDollName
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
            List<AchievementTierDto> achievements,
            // F21 — Mở rộng chuẩn APK (maxsouce, công thức ô GV[10468/10470/10471]+TAB_Vip[60007], Búp Bê phe, chấm đỏ I8)
            int peakScore,
            int baseSlots,
            int levelBonusSlots,
            int vipBonusSlots,
            int vipLevel,
            Map<Integer, Long> sameRaceDollCounts,
            boolean hasRedDot
    ) { }

    public record UploadRequestDto(List<Long> instanceIds) { }

    public record RebornRequestDto(boolean useSameRaceDoll, Long fodderHeroInstanceId) { }

    public record ActionResultDto(
            String message,
            int totalScore,
            List<GrantedItem> award
    ) { }
}
