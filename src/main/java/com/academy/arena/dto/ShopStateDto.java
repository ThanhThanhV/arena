package com.academy.arena.dto;

import java.util.List;

public record ShopStateDto(
        int refreshesUsedToday,
        int freeRefreshLimit,
        long paidRefreshGems,
        List<ShopOfferDto> generalOffers,
        List<ShopOfferDto> soulOffers
) {
    public record ShopOfferDto(
            String code,
            String name,
            String icon,
            String description,
            String currency,
            String currencyIcon,
            long price,
            boolean purchased
    ) {
    }
}
