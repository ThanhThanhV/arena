package com.academy.arena.dto;

import com.academy.arena.service.OriginalRewardService.GrantedItem;

import java.util.List;

/** DTO cho C2 — Săn Boss gốc (Tấn Công Thứ Nguyên / TAB_BossLevel / TAB_BossLevelReward). */
public final class OriginalBossDtos {

    private OriginalBossDtos() {
    }

    public record BossItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record BossMonsterDto(
            long monsterId,
            String name,
            int level,
            int position,
            long shapeId,
            int race,
            long fightValue,
            long maxHp
    ) { }

    public record BossMilestoneDto(
            int index,
            long damageThreshold,
            int dropId,
            List<BossItemDto> rewards,
            boolean reached,
            boolean claimed,
            boolean claimable
    ) { }

    public record BossOverviewDto(
            int bracketId,
            int minLevel,
            int maxLevel,
            String bossName,
            long shapeId,
            int fightGround,
            String description,
            BossMonsterDto boss,
            int attemptsLeft,
            int freeAttemptsTotal,
            int buyUsed,
            int buyLimit,
            long nextBuyCost,
            long dailyDamage,
            long bestDamage,
            int openHour,
            int closeHour,
            List<BossItemDto> everyReward,
            List<BossMilestoneDto> milestones
    ) { }

    public record BossChallengeResultDto(
            BattleReportDto battle,
            long damageDealt,
            long dailyDamage,
            long bestDamage,
            List<GrantedItem> award,
            BossOverviewDto overview
    ) { }

    public record BossBuyResultDto(
            long gemsSpent,
            long gemsRemaining,
            BossOverviewDto overview
    ) { }

    public record BossClaimResultDto(
            long damageThreshold,
            List<GrantedItem> award,
            BossOverviewDto overview
    ) { }
}
