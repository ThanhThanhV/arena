package com.academy.arena.dto;

/** Trạng thái màn Triệu Hồi (3 banner, lượt miễn phí, điểm triệu hồi). */
public record SummonInfoDto(
        int normalTickets,
        int premiumTickets,
        long gems,
        int friendshipPoints,
        int summonPoints,
        int summonPointsGoal,
        boolean freeNormalAvailable,
        boolean freePremiumAvailable,
        long secondsUntilFreeReset,
        int pityCounter,
        int pityThreshold,
        long premiumGemCostSingle,
        long premiumGemCostTen,
        int friendshipCostPerPull
) {
}
