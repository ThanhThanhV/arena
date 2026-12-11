package com.academy.arena.dto;

public record QuestClaimResultDto(
        String code,
        String message,
        long vipExpGained,
        int newVipLevel
) {
}
