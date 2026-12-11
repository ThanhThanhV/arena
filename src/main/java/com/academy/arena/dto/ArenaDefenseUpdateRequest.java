package com.academy.arena.dto;

import java.util.List;

public record ArenaDefenseUpdateRequest(
        List<Long> slotHeroIds
) {
}
