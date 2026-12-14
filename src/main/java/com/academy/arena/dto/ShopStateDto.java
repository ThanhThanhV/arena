package com.academy.arena.dto;

import java.util.List;

public record ShopStateDto(
        int refreshesUsedToday,
        int freeRefreshLimit,
        long paidRefreshGems,
        List<ShopOfferDto> generalOffers,
        List<ShopOfferDto> soulOffers,
        // Epic 12 / BL-56 — lượt làm mới miễn phí tích theo giờ (bản gốc: 1/giờ, tối đa 5) và giới hạn 100 lượt/ngày
        int freeRefreshTokens,
        long secondsToNextFreeRefresh,
        int maxDailyRefreshes
) {
    public record ShopOfferDto(
            String code,
            String name,
            String icon,
            String description,
            String currency,
            String currencyIcon,
            long price,
            boolean purchased,
            int discountPct,
            int purchaseLimit
    ) {
    }
}
