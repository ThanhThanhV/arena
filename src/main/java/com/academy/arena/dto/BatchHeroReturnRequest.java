package com.academy.arena.dto;

import java.util.List;

public record BatchHeroReturnRequest(
        List<Long> heroIds,
        String mode
) {
}
