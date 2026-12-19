package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho E4 — Duel Disk + Thẻ Quyết Đấu gốc (dueldisk_pb + card_pb). */
public final class OriginalDuelDiskDtos {

    private OriginalDuelDiskDtos() {
    }

    public record CostItemDto(
            int itemId,
            String name,
            int quality,
            long icon,
            long required,
            long owned
    ) { }

    public record CardPreviewDto(
            int id,
            String name,
            int quality,
            int star,
            int evoLevel,
            int evoNeedLevel,
            int icon,
            String skillName,
            int skillLevel,
            int skillIcon,
            String skillDesc,
            String secondarySkillName,
            int secondarySkillLevel,
            int secondarySkillIcon,
            String secondarySkillDesc
    ) { }

    public record CardViewDto(
            int id,
            int type,
            int quality,
            int star,
            int evoLevel,
            int evoNeedLevel,
            int itemId,
            String name,
            int icon,
            String features,
            String lore,
            String skillName,
            int skillLevel,
            int skillIcon,
            String skillDesc,
            String secondarySkillName,
            int secondarySkillLevel,
            int secondarySkillIcon,
            String secondarySkillDesc,
            boolean needConfirm,
            long ownedCount,
            int equippedHole,
            boolean canStarUp,
            Integer nextStarCardId,
            CardPreviewDto nextStarPreview,
            List<CostItemDto> starCost,
            boolean canEvolve,
            Integer nextEvoCardId,
            CardPreviewDto nextEvoPreview,
            List<CostItemDto> evoCost,
            List<CostItemDto> resolveReward,
            boolean locked
    ) { }

    public record HoleDto(
            int hole,
            int unlockGrade,
            boolean unlocked,
            List<Integer> skillRounds,
            CardViewDto card
    ) { }

    public record IdentifySeatDto(
            int seat,
            boolean unlocked,
            int packItemId,
            String packName,
            int packQuality,
            boolean ready
    ) { }

    public record PackStockDto(
            int itemId,
            String name,
            int quality,
            int icon,
            String description,
            long owned,
            long quickBuyGems
    ) { }

    public record GradeTierDto(
            int grade,
            int maxLevel,
            int inheritPct,
            long bonusHp,
            long bonusAtk,
            long bonusDef,
            long bonusSpd,
            long inheritHp,
            long inheritAtk,
            long inheritDef,
            long inheritSpd,
            boolean reached,
            boolean current
    ) { }

    public record HandbookFamilyDto(
            int type,
            int baseQuality,
            int maxQuality,
            String name,
            int icon,
            String features,
            String lore,
            String skillName,
            int skillLevel,
            int skillIcon,
            String skillDesc,
            boolean discovered,
            int highestCardId,
            int highestStar,
            int highestEvo,
            long totalOwned
    ) { }

    public record OverviewDto(
            int level,
            int maxLevelForGrade,
            int maxLevel,
            int grade,
            int maxGrade,
            int inheritPct,
            long combatPower,
            long hp,
            long atk,
            long def,
            long spd,
            boolean canLevelUp,
            boolean canBreakthrough,
            List<CostItemDto> actionCost,
            List<HoleDto> holes,
            List<CardViewDto> ownedCards,
            List<IdentifySeatDto> identifySeats,
            List<PackStockDto> packs,
            List<GradeTierDto> grades,
            List<HandbookFamilyDto> handbook,
            int atemPityCount,
            // F23 — TAB_SimpleShop[3501] mua Thẻ Di Tích bằng Vàng (1.800.000 Vàng, tối đa 12/ngày)
            long relicPackGoldPrice,
            int relicPackBoughtToday,
            int relicPackDailyLimit
    ) { }

    public record ActionResultDto(
            String message,
            List<GrantedItem> rewards,
            CardViewDto resultCard,
            OverviewDto overview
    ) { }

    public record ReorderSlotsRequest(List<Integer> order) { }

    public record BatchSlotsRequest(List<Integer> slots) { }

    public record BulkResolveRequest(List<Integer> qualities) { }
}
