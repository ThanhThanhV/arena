package com.academy.arena.dto;

import com.academy.arena.domain.enums.FormationPattern;

import java.util.List;

public record FormationUpdateRequest(
        FormationPattern pattern,
        List<SlotAssignment> slots
) {
    public record SlotAssignment(int slotIndex, Long heroInstanceId) {
    }
}
