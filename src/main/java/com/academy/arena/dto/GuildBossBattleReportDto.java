package com.academy.arena.dto;

public record GuildBossBattleReportDto(
        BattleReportDto report,
        int bossStage,
        long damageDealt,
        boolean bossDefeated,
        long bossHpRemaining,
        long bossMaxHp,
        long guildCoinsGained
) {
}
