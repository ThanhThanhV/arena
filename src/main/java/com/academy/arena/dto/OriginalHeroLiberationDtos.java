package com.academy.arena.dto;

import java.util.List;
import java.util.Map;

/** DTO hệ thống Giải Phóng tướng (TAB_HeroLiberation: 13★ → 14★ Linh Nguyệt → 15★ Thánh Nhật). */
public final class OriginalHeroLiberationDtos {

    private OriginalHeroLiberationDtos() {
    }

    public record LiberationFireNodeDto(
            int step,
            String name,
            String stepDesc,
            String explain,
            boolean unlocked,
            long stoneCost,
            long soulCost,
            int hpGrowthPct,
            int atkGrowthPct,
            Map<Integer, Long> flatAttributes
    ) { }

    public record LiberationStatusDto(
            long heroInstanceId,
            long originalHeroId,
            String heroName,
            boolean eligible,
            boolean maxed,
            int currentStars,
            String realmName,
            String nextRealmName,
            int maxLevel,
            int fireMask,
            int litCount,
            boolean canBreakthrough,
            long playerStones,
            long playerSoulCoins,
            long combatPower,
            int totalHpGrowthBonusPct,
            int totalAtkGrowthBonusPct,
            List<LiberationFireNodeDto> fires,
            String message
    ) { }
}
