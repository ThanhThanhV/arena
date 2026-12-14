package com.academy.arena.dto;

import com.academy.arena.domain.enums.TalentCategory;
import com.academy.arena.domain.enums.TalentCode;

public record HeroTalentSlotDto(
        int slotIndex,
        String slotLabel,
        int requiredStars,
        boolean unlocked,
        boolean equipped,
        Long itemId,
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
        int availableMergeCopies,
        int requiredMergeCopies,
        long mergeGoldCost,
        boolean canMerge
) {
}
