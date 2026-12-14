package com.academy.arena.dto;

public record SplitToShardsResultDto(
        String heroName,
        Long recipientHeroId,
        int shardsGained,
        int recipientTotalShards,
        String message
) {
}
