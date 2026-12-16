package com.academy.arena.dto;

import java.util.List;

/** DTO hệ thống Tháp Cộng Hưởng (UIResonance & UIResonanceSelectHero). */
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
            int effectiveLevel
    ) { }

    public record CandidateHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int level,
            int stars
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
            String message
    ) { }
}
