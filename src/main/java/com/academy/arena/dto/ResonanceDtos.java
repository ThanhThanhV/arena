package com.academy.arena.dto;

import java.util.List;

/** DTO hệ thống Tháp Cộng Hưởng (UIResonance, UIResonanceSelectHero, UIResonanceIncrease, UIResonanceShow). */
public final class ResonanceDtos {

    private ResonanceDtos() {
    }

    public record PillarHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int level,
            int stars
    ) { }

    public record ResonanceSlotDto(
            int slotIndex,
            boolean unlocked,
            Long instanceId,
            Long originalHeroId,
            String heroName,
            String modelId,
            int race,
            int stars,
            int baseLevel,
            int effectiveLevel,
            long cooldownRemainingSeconds,
            long cooldownEndsAtEpochSec,
            boolean amplifiedBonusSlot
    ) {
        public ResonanceSlotDto(
                int slotIndex, boolean unlocked, Long instanceId, Long originalHeroId,
                String heroName, String modelId, int race, int stars, int baseLevel, int effectiveLevel) {
            this(slotIndex, unlocked, instanceId, originalHeroId, heroName, modelId, race, stars,
                    baseLevel, effectiveLevel, 0L, 0L, false);
        }
    }

    public record CandidateHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int level,
            int stars
    ) { }

    public record AmplifyLevelCostDto(
            int currentLevel,
            int nextLevel,
            long breakthroughStones,
            long heroExp,
            long gold,
            long playerBreakthroughStones,
            long playerHeroExp,
            long playerGold,
            boolean canAfford
    ) { }

    public record ResonanceOverviewDto(
            int resonanceLevel,
            int pillarCount,
            int unlockedSlots,
            int maxSlots,
            int usedSlots,
            long nextSlotGemCost,
            long playerGems,
            List<PillarHeroDto> pillars,
            List<ResonanceSlotDto> slots,
            List<CandidateHeroDto> candidates,
            String message,
            // F20 — Mở rộng chuẩn APK (TAB_Resonance / TAB_ResonanceLevel / TAB_ResonanceStar)
            int playerLevel,
            int nextSlotStoneCost,
            long playerResonanceStones,
            long cleanCdGemCost,
            boolean amplified,
            int amplifiedLevel,
            int maxAmplifiedLevel,
            int absoluteMaxLevel,
            boolean canAmplify,
            String amplifyRequirementText,
            AmplifyLevelCostDto nextLevelCost,
            List<ResonanceSlotDto> amplifiedBonusSlots,
            boolean hasRedDot
    ) { }

    /** RESONATE_PRE_DEATTACH: xem trước tháo tướng khỏi ô Cộng Hưởng. */
    public record RemoveSlotPreviewDto(
            int slotIndex,
            long instanceId,
            String heroName,
            int currentLevel,
            int restoredBaseLevel,
            long cooldownSeconds,
            long cleanCdGemCost
    ) { }

    /** RESONATE_HISTORY / UIResonanceIncrease: danh sách tướng 12★+ tăng cực hạn cấp Cộng Hưởng. */
    public record ResonanceHistoryHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int stars,
            int level,
            int capBonus
    ) { }

    public record ResonanceHistoryDto(
            boolean amplified,
            int currentLevel,
            int maxAmplifiedLevel,
            int absoluteMaxLevel,
            int count12Star,
            int count13PlusStar,
            int count18PlusStar,
            int count23Star,
            int totalBonusLevels,
            List<ResonanceHistoryHeroDto> heroes
    ) { }

    // ======================== Tab 2: Kế Thừa Trang Bị (Luật 108) ========================

    public record InheritHeroBriefDto(
            long instanceId,
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int heroType,
            int level,
            int stars,
            int qualifyingEquipCount,
            int qualifyingSigilCount,
            int qualifyingTalentCount,
            int qualifyingRelicCount
    ) { }

    public record EquipInheritChildDto(
            int childIndex,
            int openLv,
            boolean levelMet,
            boolean unlocked,
            int unlockCostItemId,
            int unlockCostAmount,
            InheritHeroBriefDto childHero,
            boolean inheritRune,
            boolean inheritTalent,
            boolean inheritTreasure,
            boolean canUnlockNow
    ) { }

    public record EquipInheritGroupDto(
            int position,
            int openLv,
            boolean levelMet,
            InheritHeroBriefDto parentHero,
            List<EquipInheritChildDto> children
    ) { }

    public record InheritDetailItemDto(
            String name,
            boolean inherited,
            String note
    ) { }

    public record EquipInheritDetailDto(
            int position,
            int childIndex,
            long parentHeroInstanceId,
            String parentName,
            long childHeroInstanceId,
            String childName,
            boolean crossClassConverted,
            boolean inheritRune,
            boolean inheritTalent,
            boolean inheritTreasure,
            List<InheritDetailItemDto> equips,
            List<InheritDetailItemDto> runes,
            List<InheritDetailItemDto> talents,
            List<InheritDetailItemDto> relics
    ) { }

    public record ResonanceEquipOverviewDto(
            int playerLevel,
            long playerInheritCrystals,
            int activeChildCount,
            int unlockedChildSlotCount,
            int totalChildSlotCount,
            int parentMinStar,
            int childMinStar,
            List<EquipInheritGroupDto> groups,
            List<CandidateHeroDto> parentCandidates,
            List<CandidateHeroDto> childCandidates,
            String message
    ) { }
}
