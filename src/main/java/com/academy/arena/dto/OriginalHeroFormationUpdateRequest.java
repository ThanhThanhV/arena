package com.academy.arena.dto;

import com.academy.arena.domain.enums.FormationPattern;

import java.util.List;

/** Formation assignments keyed only by owned canonical original-hero instance IDs. */
public record OriginalHeroFormationUpdateRequest(
        FormationPattern pattern,
        List<SlotAssignment> slots,
        Long reliefOriginalHeroInstanceId
) {
    public OriginalHeroFormationUpdateRequest(FormationPattern pattern, List<SlotAssignment> slots) {
        this(pattern, slots, null);
    }

    public record SlotAssignment(int slotIndex, Long originalHeroInstanceId) {
    }
}
