package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** GĐ 6.0d — DTO Túi đồ gốc (item_pb: xem túi, mở rương TAB_Drop, hộp tự chọn giftItem, ghép mảnh 6001/6009, bán). */
public final class OriginalBagDtos {

    private OriginalBagDtos() {
    }

    public record GiftChoiceDto(int index, int itemId, String name, int quality, long icon, int count) { }

    public record BagItemDto(
            int itemId,
            String name,
            int quality,
            int star,
            int race,
            int itemType,
            long icon,
            long count,
            long sellPrice,
            int dropId,
            boolean usable,
            boolean selectorBox,
            boolean composableShard,
            int shardRequired,
            Long composeHeroId,
            String typeDesc,
            String describe,
            List<GiftChoiceDto> giftChoices
    ) { }

    public record EquipmentAttrDto(int attributeId, String name, String val) { }

    public record OriginalBagEquipmentDto(
            long id,
            int configId,
            String name,
            int itemType,
            int quality,
            int star,
            int icon,
            long sellPrice,
            int enhanceLevel,
            Long equippedHeroId,
            int score,
            List<EquipmentAttrDto> stats
    ) { }

    public record BagOverviewDto(
            List<BagItemDto> items,
            List<BagItemDto> shards,
            List<OriginalBagEquipmentDto> equipments,
            int composableShardCount,
            int openableChestCount
    ) { }

    public record BagActionResultDto(
            String action,
            int itemId,
            long remainingCount,
            long goldGained,
            List<GrantedItem> award,
            String message
    ) { }
}
