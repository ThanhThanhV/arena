package com.academy.arena.dto;

import com.academy.arena.domain.enums.InventoryItemCode;

import java.util.List;

public record InventoryDto(
        List<InventoryItemDto> items,
        List<HeroShardEntryDto> heroShards,
        List<FiveStarHeroChoiceDto> fiveStarHeroes
) {
    public record InventoryItemDto(
            InventoryItemCode code,
            String name,
            String icon,
            String description,
            int quantity,
            boolean requiresHeroSelection,
            String selectionKind
    ) {
    }

    public record HeroShardEntryDto(
            Long heroId,
            String templateCode,
            String assetKey,
            String name,
            String factionName,
            String factionColor,
            String rarityColor,
            int stars,
            int shards
    ) {
    }

    public record FiveStarHeroChoiceDto(
            String templateCode,
            String assetKey,
            String name,
            String title,
            String factionCode,
            String factionName,
            String factionColor,
            String roleName,
            boolean owned,
            int currentShards
    ) {
    }
}
