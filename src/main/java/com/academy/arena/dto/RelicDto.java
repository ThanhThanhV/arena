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
        long powerScore,
        Long equippedOriginalHeroInstanceId,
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
    public RelicDto(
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
        this(id, slotType, slotName, setType, setName, setColor, grade, gradeName, gradeColor,
                gradeTier, stars, maxStars, enhanceLevel, maxEnhanceLevel, equippedHeroId, statSummary,
                enhanceGoldCost, canEnhance, starUpGoldCost, availableStarFodders, canStarUp, powerScore,
                null, null, 0, null, null, null, statSummary, null, null, null, null, null, null, 0);
    }
}
