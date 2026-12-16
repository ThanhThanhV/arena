package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** GĐ 6.0f — DTO cho Cửa hàng gốc (TAB_Shop/Goods), Mua Vàng (TAB_Gold) & Quà Online (TAB_HangupTime). */
public final class OriginalShopExtrasDtos {

    private OriginalShopExtrasDtos() {
    }

    public record ShopGoodsItemDto(
            int goodsId,
            int position,
            int itemId,
            String itemName,
            int quality,
            long icon,
            int num,
            int priceItemId,
            String priceItemName,
            long priceAmount,
            int discount,
            int buyLimit,
            int boughtCount,
            boolean soldOut
    ) { }

    public record OriginalShopViewDto(
            int shopId,
            String shopName,
            boolean canRefresh,
            int refreshCostItemId,
            long refreshCostAmount,
            int refreshesToday,
            long playerGold,
            long playerGems,
            long playerSoulCoins,
            List<ShopGoodsItemDto> goods
    ) { }

    public record ShopActionResultDto(
            int shopId,
            int goodsId,
            List<GrantedItem> award,
            String message
    ) { }

    public record GoldTierDto(
            int id,
            String label,
            int costItemId,
            long costAmount,
            int dailyLimit,
            int usedToday,
            int remainingToday,
            int profitMinutes,
            long goldReward
    ) { }

    public record GoldBuyOverviewDto(
            long goldPerMinute,
            long playerGold,
            long playerGems,
            List<GoldTierDto> tiers
    ) { }

    public record GoldBuyResultDto(
            int tierId,
            long goldGained,
            long gemsSpent,
            long playerGold,
            long playerGems,
            String message
    ) { }

    public record OnlineMilestoneDto(
            int id,
            int secondsRequired,
            int itemId,
            String itemName,
            int quality,
            long icon,
            long count,
            boolean unlocked,
            boolean claimed,
            boolean claimable
    ) { }

    public record OnlineOverviewDto(
            int onlineSeconds,
            List<OnlineMilestoneDto> milestones
    ) { }

    public record OnlineClaimResultDto(
            int id,
            List<GrantedItem> award,
            String message
    ) { }
}
