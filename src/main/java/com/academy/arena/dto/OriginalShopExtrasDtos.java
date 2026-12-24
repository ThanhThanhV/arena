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
            boolean soldOut,
            int limitType,
            int buyStarMin,
            boolean starUnlocked
    ) {
        public ShopGoodsItemDto(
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
        ) {
            this(goodsId, position, itemId, itemName, quality, icon, num, priceItemId, priceItemName,
                    priceAmount, discount, buyLimit, boughtCount, soldOut, 0, 0, true);
        }
    }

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
            int currencyItemId,
            long currencyBalance,
            /** 0 khi tiệm không có nút làm mới. */
            int refreshLimit,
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

    public record SigninItemDto(
            int itemId,
            String itemName,
            int quality,
            long icon,
            long count
    ) { }

    public record SigninDayDto(
            int day,
            int itemId,
            String itemName,
            int quality,
            long icon,
            long count,
            boolean claimed,
            boolean claimableNow,
            List<SigninItemDto> sumReward
    ) { }

    public record SigninSumMilestoneDto(
            int day,
            List<SigninItemDto> items,
            boolean claimed,
            boolean claimable
    ) { }

    public record SigninOverviewDto(
            int daysClaimed,
            int totalDays,
            boolean canCheckInToday,
            int vipExpBonusPerCheckIn,
            List<SigninDayDto> days,
            List<SigninSumMilestoneDto> sumMilestones
    ) { }

    public record SigninClaimResultDto(
            int day,
            boolean sumMilestone,
            List<GrantedItem> award,
            long vipExpGained,
            String message,
            SigninOverviewDto overview
    ) { }
}
