package com.academy.arena.dto;

public record WelfareClaimResultDto(
        String message,
        long gold,
        long heroExp,
        long breakthroughStones,
        long gems,
        int summonTickets,
        long vipExpGained,
        int newVipLevel,
        String bonusItemName
) {
}
