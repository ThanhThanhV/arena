package com.academy.arena.dto;

import com.academy.arena.domain.enums.InventoryItemCode;

import java.util.List;

public record InventoryDto(
        List<InventoryItemDto> items,
        List<HeroShardEntryDto> heroShards
) {
    public record InventoryItemDto(
            InventoryItemCode code,
            String name,
            String icon,
            String description,
            int quantity,
            boolean requiresHeroSelection
    ) {
    }

    public record HeroShardEntryDto(
            Long heroId,
            String name,
            String factionName,
            String factionColor,
            String rarityColor,
            int stars,
            int shards
    ) {
    }
}
