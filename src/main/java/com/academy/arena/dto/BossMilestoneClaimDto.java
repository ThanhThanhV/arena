package com.academy.arena.dto;

public record BossMilestoneClaimDto(
        int milestoneIndex,
        long gold,
        long gems,
        int tickets,
        String chestItemName
) {
}
