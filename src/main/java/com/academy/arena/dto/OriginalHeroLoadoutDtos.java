package com.academy.arena.dto;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog.Attribute;

import java.util.List;

/** DTO hợp nhất cho Trang bị (TAB_Item 4001..4004), Ấn Ký (TAB_Hero.u_Rune), Thiên Phú và Bảo Khí của tướng gốc. */
public final class OriginalHeroLoadoutDtos {

    private OriginalHeroLoadoutDtos() {
    }

    public record OriginalEquipmentItemDto(
            long id,
            int configId,
            String name,
            int itemType,
            int quality,
            int star,
            int icon,
            int enhanceLevel,
            int sellPrice,
            Long equippedOriginalHeroInstanceId,
            Integer equippedSlotIndex,
            List<Attribute> attributes
    ) {
    }

    public record EquipmentSlotStateDto(
            int slotIndex,
            int itemType,
            String slotLabel,
            OriginalEquipmentItemDto equipped,
            List<OriginalEquipmentItemDto> available
    ) {
    }

    public record RuneItemBriefDto(
            long id,
            String sigilType,
            String typeName,
            String grade,
            String gradeName,
            String skill1Code,
            int skill1Grade,
            String skill2Code,
            Integer skill2Grade
    ) {
    }

    public record RuneSlotStateDto(
            int slotIndex,
            int runeType,
            int requiredHeroLevel,
            int requiredHeroStars,
            boolean unlocked,
            RuneItemBriefDto equipped
    ) {
    }

    public record TalentSlotStateDto(
            int slotIndex,
            int requiredStars,
            boolean unlocked,
            Long equippedItemId,
            String talentCode,
            String talentName,
            int grade
    ) {
    }

    public record TalentBagBriefDto(
            long id,
            String talentCode,
            String talentName,
            int grade
    ) {
    }

    public record RelicBriefDto(
            long id,
            String slotType,
            String slotName,
            String setType,
            String setName,
            String grade,
            String gradeName,
            int stars,
            int enhanceLevel
    ) {
    }

    public record OriginalHeroLoadoutDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int level,
            int stars,
            List<EquipmentSlotStateDto> equipmentSlots,
            List<RuneSlotStateDto> runeSlots,
            List<RuneItemBriefDto> availableRunes,
            List<TalentSlotStateDto> talentSlots,
            List<TalentBagBriefDto> availableTalents,
            List<RelicBriefDto> equippedRelics,
            List<RelicBriefDto> availableRelics,
            List<String> activeRelicSetBonuses
    ) {
    }
}
