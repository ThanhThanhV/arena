package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho hệ thống Quà VIP gốc (TAB_VipPrivilege / TAB_Vip / TAB_VipShow / recharge_pb). */
public final class OriginalVipDtos {

    private OriginalVipDtos() {
    }

    public record VipRewardItemDto(
            int itemId,
            String name,
            int quality,
            int itemType,
            long icon,
            long count
    ) { }

    public record VipPrivilegeLineDto(String text, boolean isNew, boolean isUp) { }

    public record VipTierViewDto(
            int vip,
            String displayLabel,
            long requiredExp,
            String title,
            int costItemId,
            long costAmount,
            long originalCost,
            int hangUpHours,
            int hangUpPlayerExpBonusPct,
            int hangUpHeroExpBonusPct,
            int instanceBuy,
            boolean unlocked,
            boolean claimed,
            boolean claimable,
            String rewardSummary,
            List<VipRewardItemDto> rewards,
            List<VipPrivilegeLineDto> privileges
    ) { }

    public record VipOverviewDto(
            int vipLevel,
            String displayLabel,
            int maxVipLevel,
            int svipThreshold,
            long vipExp,
            long nextVipExp,
            int hangUpHours,
            int hangUpPlayerExpBonusPct,
            int hangUpHeroExpBonusPct,
            int instanceBuyLimit,
            long playerGems,
            String bannerText,
            List<VipTierViewDto> tiers
    ) { }

    public record VipClaimResultDto(
            VipOverviewDto overview,
            int claimedVipLevel,
            long gemsSpent,
            List<GrantedItem> award,
            String message
    ) { }
}
