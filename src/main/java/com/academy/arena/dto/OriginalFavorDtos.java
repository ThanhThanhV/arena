package com.academy.arena.dto;

import java.util.List;

/** DTOs cho hệ thống Hảo Cảm Anh Hùng gốc (G11 — UIMyHeroFavor / UIMyHeroFavorGift). */
public final class OriginalFavorDtos {

    private OriginalFavorDtos() { }

    public record GiftStockDto(
            int itemId,
            String name,
            int icon,
            int quality,
            int favour,
            int charm,
            int showType,
            String tierLabel,
            long owned,
            long buyGoldCost,
            long buyGemCost,
            String attrSummary
    ) { }

    public record FavorMilestoneDto(
            int level,
            String title,
            int needFavour,
            int dropId,
            boolean unlocked,
            boolean claimed,
            int rewardItemId,
            String rewardName,
            int rewardIcon,
            int rewardQuality,
            long rewardCount
    ) { }

    public record HeroFavorSummaryDto(
            long originalHeroId,
            String heroName,
            String modelId,
            int race,
            int stars,
            int favorLevel,
            String favorTitle,
            int favorExp,
            int nextLevelNeed,
            long bonusHp,
            long bonusAtk,
            long bonusHpPctBps,
            long bonusAtkPctBps,
            int giftsGiven,
            boolean hasClaimableMilestone,
            List<String> dialogues,
            List<FavorMilestoneDto> milestones
    ) { }

    public record FavorOverviewDto(
            long totalCharm,
            int playerFavorLevel,
            int maxPlayerFavorLevel,
            long teamHpBonus,
            long teamAtkBonus,
            long playerGold,
            long playerGems,
            List<GiftStockDto> gifts,
            List<HeroFavorSummaryDto> heroes
    ) { }

    public record GiveGiftRequest(int itemId, int count, boolean buyIfMissing) { }

    public record FavorActionResultDto(
            String message,
            String reactionLine,
            int newFavorLevel,
            int newPlayerFavorLevel,
            List<OriginalRewardServiceGrantedDto> rewards,
            FavorOverviewDto overview
    ) { }

    public record OriginalRewardServiceGrantedDto(int itemId, String name, int quality, long icon, long count) { }
}
