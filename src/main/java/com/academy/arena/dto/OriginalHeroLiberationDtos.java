package com.academy.arena.dto;

import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.FodderRequirementDto;

import java.util.List;
import java.util.Map;

/** DTO hệ thống Giải Phóng tướng (legacy 13★..15★ + chuẩn APK E1 TAB_ElevateStar 13★ → 23★). */
public final class OriginalHeroLiberationDtos {

    private OriginalHeroLiberationDtos() {
    }

    public record LiberationFireNodeDto(
            int step,
            String name,
            String stepDesc,
            String explain,
            boolean unlocked,
            long stoneCost,
            long soulCost,
            int hpGrowthPct,
            int atkGrowthPct,
            Map<Integer, Long> flatAttributes
    ) { }

    public record LiberationStatusDto(
            long heroInstanceId,
            long originalHeroId,
            String heroName,
            boolean eligible,
            boolean maxed,
            int currentStars,
            String realmName,
            String nextRealmName,
            int maxLevel,
            int fireMask,
            int litCount,
            boolean canBreakthrough,
            long playerStones,
            long playerSoulCoins,
            long combatPower,
            int totalHpGrowthBonusPct,
            int totalAtkGrowthBonusPct,
            List<LiberationFireNodeDto> fires,
            String message
    ) { }

    // ------------------------------------------------------------------ E1: Giải Phóng chuẩn APK (TAB_ElevateStar 13★ → 23★)

    public record StatSnapshotDto(
            int stars,
            int maxLevel,
            long hp,
            long atk,
            long def,
            long spd,
            long combatPower
    ) { }

    public record NextStarStepDto(
            int stepIndex,
            int fromStar,
            int toStar,
            String name,
            String explain,
            int maxLevel,
            boolean unlocked,
            boolean current,
            long stoneCost,
            long item1032Cost,
            List<FodderRequirementDto> fodderRequirements
    ) { }

    public record LiberationShapeDto(
            int shapeId,
            String name,
            String tierLabel,
            String description,
            boolean bankai,
            boolean selected,
            String moonDescription,
            String sunDescription
    ) {
        public LiberationShapeDto(int shapeId, String name, String tierLabel, String description, boolean bankai, boolean selected) {
            this(shapeId, name, tierLabel, description, bankai, selected, description, description);
        }
    }

    public record NextStarStatusDto(
            long heroInstanceId,
            long originalHeroId,
            String heroName,
            String modelId,
            int race,
            boolean eligible,
            boolean maxed,
            int currentStars,
            int maxStars,
            int stage,
            String realmName,
            String nextRealmName,
            int litCount,
            boolean readyToLiberate,
            int maxLevel,
            int resonanceLevel,
            int requiredResonanceLevel,
            boolean resonanceGateMet,
            List<Integer> unlockedRunes,
            StatSnapshotDto stats,
            List<NextStarStepDto> steps,
            AwakenPreviewDto nextStepPreview,
            String message,
            Integer selectedShapeId,
            List<LiberationShapeDto> availableShapes
    ) {
        public NextStarStatusDto(
                long heroInstanceId, long originalHeroId, String heroName, String modelId, int race,
                boolean eligible, boolean maxed, int currentStars, int maxStars, int stage,
                String realmName, String nextRealmName, int litCount, boolean readyToLiberate,
                int maxLevel, int resonanceLevel, int requiredResonanceLevel, boolean resonanceGateMet,
                List<Integer> unlockedRunes, StatSnapshotDto stats, List<NextStarStepDto> steps,
                AwakenPreviewDto nextStepPreview, String message
        ) {
            this(heroInstanceId, originalHeroId, heroName, modelId, race, eligible, maxed,
                    currentStars, maxStars, stage, realmName, nextRealmName, litCount, readyToLiberate,
                    maxLevel, resonanceLevel, requiredResonanceLevel, resonanceGateMet, unlockedRunes,
                    stats, steps, nextStepPreview, message, null, List.of());
        }
    }

    public record NextStarStepRequest(
            List<Long> fodderIds,
            List<Integer> fodderItemIds
    ) { }

    public record NextStarActionResultDto(
            String message,
            boolean isBreakthrough,
            StatSnapshotDto beforeStats,
            StatSnapshotDto afterStats,
            List<Integer> newlyUnlockedRunes,
            NextStarStatusDto status
    ) { }
}
