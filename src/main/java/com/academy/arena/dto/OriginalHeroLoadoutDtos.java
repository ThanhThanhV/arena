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
            String skill1Name,
            int skill1Grade,
            String skill1Desc,
            String skill2Code,
            String skill2Name,
            Integer skill2Grade,
            String skill2Desc,
            List<SigilDto.StatLineDto> statLines,
            int originalItemId,
            int refineLevel,
            boolean canRefine,
            String refineSummary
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
            int grade,
            String description
    ) {
    }

    public record TalentBagBriefDto(
            long id,
            String talentCode,
            String talentName,
            int grade,
            String description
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
            int enhanceLevel,
            Integer originalConfigId,
            int originalIconId,
            String originalName,
            String originalSetName,
            String originalSlotName,
            String baseStatText,
            Integer subStatType,
            Integer subStatValue,
            String subStatText
    ) {
    }

    public record RuneRefineResultDto(
            String message,
            RuneItemBriefDto rune,
            long gemsRemaining
    ) {
    }

    public record RelicWashResultDto(
            String message,
            RelicBriefDto relic,
            long gemsRemaining
    ) {
    }

    public record C10CatalogSummaryDto(
            int learnSkillCount,
            int runeRefineTiers,
            int treasureCount,
            int treasureSetCount,
            int normalWashGemCost,
            int highWashGemCost,
            List<String> treasureSetNames
    ) {
    }

    public record EquipCompRecipeDto(
            int targetConfigId,
            String targetName,
            int targetQuality,
            int targetStar,
            int targetIcon,
            int itemType,
            int needConfigId,
            String needName,
            int needNum,
            long goldCost,
            int ownedFodder,
            int maxSynthesizable,
            int recipeType,
            int needQuality,
            int needStar,
            int needIcon
    ) {
    }

    public record EquipSuiteBonusDto(
            int pieceCount,
            int quality,
            int star,
            int attrId,
            int valueBps,
            String label
    ) {
    }

    public record EquipSynthesizeResultDto(
            String message,
            int synthesizedCount,
            long goldSpent,
            List<OriginalEquipmentItemDto> created
    ) {
    }

    public record EquipSmeltResultDto(
            String message,
            int smeltedCount,
            long goldGained,
            long forgePointsGained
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
            List<String> activeRelicSetBonuses,
            List<EquipSuiteBonusDto> equipSuiteBonuses
    ) {
    }
}
