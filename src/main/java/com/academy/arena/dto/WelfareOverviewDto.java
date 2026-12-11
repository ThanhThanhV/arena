package com.academy.arena.dto;

import java.util.List;

public record WelfareOverviewDto(
        int loginDaysClaimed,
        boolean canCheckInToday,
        List<NewbieDayDto> newbieDays,
        int vipLevel,
        int maxVipLevel,
        long vipExp,
        long nextVipExp,
        double afkBonusPct,
        int extraQuickBattles,
        List<VipTierDto> vipTiers,
        List<String> redeemedCodes,
        List<String> sampleGiftcodes
) {
    public record NewbieDayDto(
            int day,
            String title,
            String rewardSummary,
            boolean claimed,
            boolean claimableNow
    ) {
    }

    public record VipTierDto(
            int level,
            long requiredExp,
            double afkBonusPct,
            int extraQuickBattles,
            String giftSummary,
            boolean unlocked,
            boolean giftClaimed
    ) {
    }
}
