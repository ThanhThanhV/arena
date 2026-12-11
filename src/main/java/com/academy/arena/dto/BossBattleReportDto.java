package com.academy.arena.dto;

public record BossBattleReportDto(
        BattleReportDto report,
        long damageDealt,
        long dailyTotalDamage,
        long bestDamage
) {
}
