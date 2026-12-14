package com.academy.arena.dto;

import com.academy.arena.domain.enums.TalentCategory;
import com.academy.arena.domain.enums.TalentCode;

public record TalentItemDto(
        Long id,
        TalentCode talentCode,
        String name,
        String icon,
        TalentCategory category,
        String categoryName,
        String categoryColor,
        int grade,
        String gradeLabel,
        String gradeColor,
        int maxGrade,
        String description,
        String nextGradeDescription,
        Long equippedHeroId,
        Integer equippedSlotIndex,
        int availableMergeCopies,
        int requiredMergeCopies,
        long mergeGoldCost,
        boolean canMerge
) {
}
