package com.academy.arena.dto;

public record FormationSlotDto(
        int slotIndex,
        boolean frontRow,
        int gridCell,
        Long heroInstanceId
) {
}
