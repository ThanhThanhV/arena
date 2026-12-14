package com.academy.arena.dto;

import java.util.List;

public record RelicExploreResultDto(
        String message,
        String zoneName,
        List<RelicDto> rewards
) {
}
