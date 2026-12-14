package com.academy.arena.dto;

import com.academy.arena.domain.enums.DuelMonsterCode;

import java.util.List;

public record DuelDiskDto(
        int level,
        int maxLevel,
        int maxLevelForTier,
        int tier,
        int maxTier,
        int inheritancePct,
        long hp,
        long atk,
        long def,
        int spd,
        long duelPower,
        boolean needsBreakthrough,
        boolean isMaxed,
        long nextLevelGoldCost,
        long nextLevelStoneCost,
        boolean canLevelUp,
        long breakthroughGoldCost,
        long breakthroughStoneCost,
        boolean canBreakthrough,
        List<DuelSlotDto> slots,
        List<DuelMonsterDto> monsters,
        List<DuelTierPreviewDto> tierPreviews
) {
    public record DuelSlotDto(
            int slotIndex,
            boolean equipped,
            DuelMonsterDto monster
    ) {
    }

    public record DuelMonsterDto(
            DuelMonsterCode code,
            String name,
            String rarity,
            String colorHex,
            String skillName,
            String skillDesc,
            boolean unlocked,
            int stars,
            int maxStars,
            int skillLevel,
            int shards,
            int nextShardsCost,
            long nextGoldCost,
            boolean canUpgrade,
            Integer deployedSlotIndex,
            int hpBonus,
            int atkBonus,
            int defBonus,
            int spdBonus
    ) {
    }

    public record DuelTierPreviewDto(
            int tier,
            int maxLevel,
            int inheritancePct,
            String bonusSummary,
            boolean reached
    ) {
    }

    public record DuelAppraiseDropDto(
            DuelMonsterCode code,
            String name,
            String rarity,
            String colorHex,
            int shardsGained,
            boolean newlyUnlocked
    ) {
    }

    public record DuelAppraiseResultDto(
            String message,
            List<DuelAppraiseDropDto> drops,
            DuelDiskDto duelDisk
    ) {
    }

    public record DuelActionResultDto(
            String message,
            DuelDiskDto duelDisk
    ) {
    }
}
