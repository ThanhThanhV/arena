package com.academy.arena.dto;

import com.academy.arena.domain.enums.RelicSetType;

public record RelicSetBonusDto(
        RelicSetType setType,
        String setName,
        String colorHex,
        int equippedCount,
        String twoPieceDesc,
        boolean twoPieceActive,
        String fourPieceDesc,
        boolean fourPieceActive
) {
}
