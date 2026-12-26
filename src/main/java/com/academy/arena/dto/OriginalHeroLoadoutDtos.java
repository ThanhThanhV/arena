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

    /** inherited = ô đang khóa vì dùng trang bị kế thừa của tướng Cha. */
    public record EquipmentSlotStateDto(
            int slotIndex,
            int itemType,
            String slotLabel,
            OriginalEquipmentItemDto equipped,
            List<OriginalEquipmentItemDto> available,
            boolean inherited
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
            RuneItemBriefDto equipped,
            boolean inherited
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
            String description,
            int maxGrade,
            String nextGradeDescription,
            int availableMergeCopies,
            int requiredMergeCopies,
            long mergeGoldCost,
            boolean canMerge,
            boolean canQuickMerge,
            int slotType,
            int chipItemId,
            int nextUpgradeChipNeed,
            int availableBaseChips,
            int nextUpgradeMatItemId,
            String nextUpgradeMatName,
            long nextUpgradeMatNeed,
            long nextUpgradeMatOwned,
            boolean canLearnUpgrade,
            int forgetCostItemId,
            long forgetCostAmount,
            int forgetRefundItemId,
            long forgetRefundAmount,
            boolean inherited
    ) {
        public TalentSlotStateDto(
                int slotIndex,
                int requiredStars,
                boolean unlocked,
                Long equippedItemId,
                String talentCode,
                String talentName,
                int grade,
                String description,
                int maxGrade,
                String nextGradeDescription,
                int availableMergeCopies,
                int requiredMergeCopies,
                long mergeGoldCost,
                boolean canMerge,
                boolean canQuickMerge
        ) {
            this(slotIndex, requiredStars, unlocked, equippedItemId, talentCode, talentName,
                    grade, description, maxGrade, nextGradeDescription, availableMergeCopies,
                    requiredMergeCopies, mergeGoldCost, canMerge, canQuickMerge,
                    9001, 0, 0, 0, 0, null, 0L, 0L, false, 8002, 50L, 8028, 0L, false);
        }
    }

    public record TalentUpgradeResultDto(
            String message,
            OriginalHeroLoadoutDto loadout,
            int newGrade,
            int chipsConsumed,
            int matItemId,
            long matConsumed
    ) {
    }

    public record TalentForgetResultDto(
            String message,
            OriginalHeroLoadoutDto loadout,
            int costItemId,
            long costSpent,
            int refundItemId,
            long refundAmount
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
            String subStatText,
            Integer pendingSubStatType,
            Integer pendingSubStatValue,
            String pendingSubStatText,
            int washCount
    ) {
        public RelicBriefDto(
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
            this(id, slotType, slotName, setType, setName, grade, gradeName, stars, enhanceLevel,
                    originalConfigId, originalIconId, originalName, originalSetName, originalSlotName,
                    baseStatText, subStatType, subStatValue, subStatText, null, null, null, 0);
        }
    }

    public record RuneRefineCostItemDto(
            int itemId,
            String name,
            long icon,
            int quality,
            long required,
            long owned
    ) {
    }

    public record RuneRefinePreviewDto(
            long sigilId,
            String sigilName,
            String gradeName,
            int currentRefineLevel,
            int nextRefineLevel,
            int maxRefineLevel,
            boolean canRefine,
            String nextBonusDesc,
            List<RuneRefineCostItemDto> costs,
            boolean hasAllItems,
            long fallbackGemCost,
            long playerGems,
            boolean canPay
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

    /** Một dòng thuộc tính ngẫu nhiên; tier 0..2 = xanh / tím / cam theo TAB_TreasureRandomAtt.u_AttColor. */
    public record RelicPropDto(int id, int attType, int value, int max, boolean maxed, double ratio, int tier,
                               int icon, String label, String valueText, String text) {
    }

    public record RelicCostDto(int itemId, String name, long icon, int quality, long need, long owned) {
    }

    /** Hiệu quả bộ; active = tướng đang mặc đủ số món. */
    public record RelicSuitLineDto(int pieces, String text, boolean active) {
    }

    /** Bảo Khí cùng loại dùng làm vật liệu ghép. */
    public record RelicFodderDto(long id, String name, int icon, int quality, int star, int washCount, List<RelicPropDto> props) {
    }

    public record RelicDetailDto(
            RelicBriefDto relic,
            int gradeTier,
            int quality,
            boolean equipped,
            boolean canWash,
            boolean canExchange,
            RelicPropDto base,
            List<RelicPropDto> props,
            List<RelicPropDto> pendingProps,
            List<RelicCostDto> washCost,
            List<Long> lockCosts,
            long gems,
            List<RelicCostDto> synthesisCost,
            List<RelicFodderDto> fodders,
            List<RelicCostDto> sellReward,
            int suitCount,
            int suitStar,
            List<RelicSuitLineDto> suitLines
    ) {
    }

    public record RelicExchangeTargetDto(int configId, String name, int setType, String setName, int position, String positionName,
                                         int icon, int quality, int star, String baseStatText, String suitText,
                                         long gemCost, boolean current) {
    }

    public record RelicSynthesizeResultDto(
            String message,
            RelicBriefDto relic,
            int foddersConsumed
    ) {
    }

    public record RelicExchangeResultDto(
            String message,
            RelicBriefDto relic,
            long gemsSpent,
            long gemsRemaining
    ) {
    }

    public record RelicSellResultDto(
            String message,
            List<RelicCostDto> rewards,
            long goldTotal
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

    public record EquipAutoComposeItemDto(
            int configId,
            String name,
            int quality,
            int star,
            int icon,
            int count
    ) {
    }

    public record EquipAutoComposePreviewDto(
            int itemType,
            long goldCost,
            long playerGold,
            boolean enoughGold,
            int totalCount,
            List<EquipAutoComposeItemDto> items
    ) {
    }

    public record EquipComposeLogItemDto(
            int configId,
            String name,
            int quality,
            int star,
            int icon,
            long count
    ) {
    }

    public record EquipComposeLogDto(
            long id,
            String actionType,
            long goldAmount,
            String createdAt,
            List<EquipComposeLogItemDto> items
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
            List<EquipSuiteBonusDto> equipSuiteBonuses,
            Long inheritParentId,
            List<String> inheritedRelicSlots
    ) {
    }
}
