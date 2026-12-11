package com.academy.arena.dto;

public record CodexClaimResultDto(
        String templateCode,
        String heroName,
        long gemsGained,
        long totalGems
) {
}
