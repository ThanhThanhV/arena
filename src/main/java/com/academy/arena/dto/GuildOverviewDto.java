package com.academy.arena.dto;

import com.academy.arena.domain.enums.HeroRole;

import java.util.List;

public record GuildOverviewDto(
        boolean inGuild,
        long createCostGold,
        long guildCoins,
        GuildInfoDto currentGuild,
        MemberStatusDto memberStatus,
        List<GuildInfoDto> directory,
        List<TechStatusDto> techs,
        List<ShopStateDto.ShopOfferDto> shopOffers,
        int shopRefreshesToday,
        int shopRefreshLimit,
        int shopRefreshCost
) {
    public record GuildInfoDto(
            Long id,
            String name,
            String bannerIcon,
            String notice,
            int level,
            long exp,
            long nextLevelExp,
            int memberCount,
            int maxMembers,
            int bossStage,
            long bossCurrentHp,
            long bossMaxHp,
            boolean isNpc,
            boolean joined
    ) {
    }

    public record MemberStatusDto(
            String roleTitle,
            long totalContribution,
            boolean checkedInToday,
            int donationsUsedToday,
            int dailyDonateLimit,
            long goldDonateCost,
            long gemDonateCost,
            int bossAttemptsUsedToday,
            int dailyBossLimit
    ) {
    }

    public record TechStatusDto(
            HeroRole role,
            String roleName,
            String icon,
            int level,
            int maxLevel,
            long upgradeCostCoins,
            String bonusSummary,
            boolean canUpgrade
    ) {
    }
}
