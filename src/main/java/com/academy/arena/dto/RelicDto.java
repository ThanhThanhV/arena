package com.academy.arena.dto;

import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;

public record RelicDto(
        Long id,
        RelicSlotType slotType,
        String slotName,
        RelicSetType setType,
        String setName,
        String setColor,
        RelicGrade grade,
        String gradeName,
        String gradeColor,
        int gradeTier,
        int stars,
        int maxStars,
        int enhanceLevel,
        int maxEnhanceLevel,
        Long equippedHeroId,
        String statSummary,
        long enhanceGoldCost,
        boolean canEnhance,
        long starUpGoldCost,
        int availableStarFodders,
        boolean canStarUp,
        long powerScore
) {
}
