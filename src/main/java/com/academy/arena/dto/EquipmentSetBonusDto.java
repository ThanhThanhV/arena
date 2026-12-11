package com.academy.arena.dto;

import com.academy.arena.domain.enums.EquipmentSetType;

public record EquipmentSetBonusDto(
        EquipmentSetType setType,
        String setName,
        int equippedCount,
        boolean twoPieceActive,
        boolean fourPieceActive,
        String twoPieceDesc,
        String fourPieceDesc
) {
}
