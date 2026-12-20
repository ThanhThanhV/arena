package com.academy.arena.dto;

import java.util.List;

/** DTO cho Shop Đặc Biệt tại Topmenu Thành Chính (9 danh mục hộp tự chọn & Ấn Ký Vàng ngẫu nhiên). */
public final class SpecialShopDtos {
    private SpecialShopDtos() { }

    public record SpecialChoiceDto(
            int choiceId,
            int itemId,
            String name,
            String subtitle,
            String desc,
            long icon,
            int quality,
            int packCount,
            long owned
    ) { }

    public record SpecialProductDto(
            String categoryId,
            String name,
            String badge,
            String desc,
            String mode,
            long icon,
            int quality,
            long priceGems,
            List<SpecialChoiceDto> choices
    ) { }

    public record SpecialShopOverviewDto(
            long gems,
            long gold,
            List<SpecialProductDto> products
    ) { }

    public record SpecialShopBuyRequest(
            String categoryId,
            Integer choiceId,
            Integer quantity
    ) { }

    public record SpecialGrantedItemDto(
            int itemId,
            String name,
            long icon,
            int quality,
            long count
    ) { }

    public record SpecialShopBuyResultDto(
            String message,
            long remainingGems,
            long remainingGold,
            List<SpecialGrantedItemDto> rewards,
            List<SigilDto> mintedSigils,
            SpecialShopOverviewDto overview
    ) { }
}
