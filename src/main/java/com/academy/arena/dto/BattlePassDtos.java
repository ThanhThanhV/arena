package com.academy.arena.dto;

import java.util.List;

/** BL-64 — Chiến Lệnh. */
public final class BattlePassDtos {

    private BattlePassDtos() {
    }

    public record PassRewardDto(String icon, String label, long amount) {
    }

    public record PassLevelDto(
            int level,
            PassRewardDto free,
            PassRewardDto premium,
            boolean reached,
            boolean freeClaimed,
            boolean premiumClaimed
    ) {
    }

    public record BattlePassDto(
            int seasonNumber,
            String seasonStart,
            long secondsLeft,
            int level,
            int maxLevel,
            int xpInLevel,
            int xpPerLevel,
            int totalXp,
            boolean premium,
            long premiumGemCost,
            long levelGemCost,
            int battleXpToday,
            int battleXpCap,
            int claimable,
            List<String> xpSources,
            List<PassLevelDto> levels
    ) {
    }

    public record PassClaimResultDto(String message, BattlePassDto pass) {
    }
}
