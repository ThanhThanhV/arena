package com.academy.arena.dto;

public record FormationSlotDto(
        int slotIndex,
        boolean frontRow,
        Long heroInstanceId
) {
}
