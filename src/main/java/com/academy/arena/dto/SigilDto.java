package com.academy.arena.dto;

import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;

import java.util.List;

public record SigilDto(
        Long id,
        SigilType sigilType,
        String typeName,
        String icon,
        String typeColor,
        SigilGrade grade,
        String gradeName,
        String gradeColor,
        int gradeTier,
        String statSummary,
        List<StatLineDto> statLines,
        TalentCode skill1Code,
        String skill1Name,
        String skill1Icon,
        int skill1Grade,
        String skill1GradeLabel,
        String skill1GradeColor,
        String skill1Desc,
        TalentCode skill2Code,
        String skill2Name,
        String skill2Icon,
        Integer skill2Grade,
        String skill2GradeLabel,
        String skill2GradeColor,
        String skill2Desc,
        Long equippedHeroId,
        Integer equippedSlotIndex,
        int availableFodderCount,
        int requiredFodderCount,
        long synthesizeGoldCost,
        String nextGradeName,
        boolean canSynthesize,
        long reforgeGoldCost,
        long reforgeEssenceCost,
        int reforgePity,
        int reforgePityMax,
        PendingReforgeDto pendingReforge
) {
    public record StatLineDto(String icon, String label, String value) {
    }

    public record PendingReforgeDto(
            SigilType sigilType,
            String typeName,
            String icon,
            String statSummary,
            List<StatLineDto> statLines,
            TalentCode skill1Code,
            String skill1Name,
            String skill1Icon,
            int skill1Grade,
            String skill1GradeLabel,
            String skill1GradeColor,
            String skill1Desc,
            TalentCode skill2Code,
            String skill2Name,
            String skill2Icon,
            Integer skill2Grade,
            String skill2GradeLabel,
            String skill2GradeColor,
            String skill2Desc
    ) {
    }
}
