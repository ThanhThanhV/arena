package com.academy.arena.dto;

import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;

public record EquipmentDto(
        Long id,
        EquipmentSlotType slotType,
        String slotName,
        String slotIcon,
        EquipmentSetType setType,
        String setName,
        EquipmentGrade grade,
        String gradeName,
        String gradeColor,
        int enhanceLevel,
        int maxEnhanceLevel,
        Long equippedHeroId,
        int hpBonus,
        int atkBonus,
        int defBonus,
        int spdBonus,
        double critBonus,
        long enhanceGoldCost,
        boolean canForge,
        long forgeGoldCost
) {
}
