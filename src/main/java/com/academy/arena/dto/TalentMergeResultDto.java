package com.academy.arena.dto;

public record TalentMergeResultDto(
        String message,
        int mergedCount,
        TalentItemDto resultItem
) {
}
