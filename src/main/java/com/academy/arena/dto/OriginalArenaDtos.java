package com.academy.arena.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

/** DTOs cho C1 — Đấu Trường gốc (/api/original/arena/**). */
public final class OriginalArenaDtos {

    private OriginalArenaDtos() { }

    public record RewardItemDto(
            int itemId,
            String name,
            int quality,
            long icon,
            long count
    ) { }

    public record SeasonChestDto(
            int index,
            int battlesRequired,
            boolean unlocked,
            boolean claimed,
            List<RewardItemDto> rewards
    ) { }

    public record RankTierRewardDto(
            int index,
            int rankMin,
            int rankMax,
            String rankLabel,
            boolean currentTier,
            List<RewardItemDto> rewards
    ) { }

    public record HeroPreviewDto(
            long originalHeroId,
            String name,
            String modelId,
            int race,
            int level,
            int stars,
            long power
    ) { }

    public record RivalDto(
            String rivalKey,
            boolean realPlayer,
            Long targetPlayerId,
            String name,
            String title,
            int level,
            int score,
            int rank,
            long power,
            String headModelId,
            List<HeroPreviewDto> heroes
    ) { }

    public record LeaderboardRowDto(
            int rank,
            String targetKey,
            boolean isSelf,
            boolean realPlayer,
            String name,
            String title,
            int level,
            int score,
            long power,
            String headModelId,
            boolean canPraise,
            boolean praised
    ) { }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record BattleLogDto(
            String id,
            String timestamp,
            boolean attacker,
            String opponentName,
            String opponentHead,
            boolean victory,
            int scoreDelta,
            int scoreAfter,
            int rankAfter,
            Long videoId
    ) { }

    public record DefenseLineupDto(
            String formationPattern,
            List<Long> slotHeroIds,
            List<HeroPreviewDto> heroes,
            long totalPower
    ) { }

    public record ArenaOverviewDto(
            int rank,
            int score,
            int peakScore,
            int wins,
            int losses,
            long myPower,
            int myLevel,
            String myName,
            String myHeadModelId,
            int freeAttemptsLeft,
            int freeAttemptsLimit,
            int ticketItemId,
            long ticketsOwned,
            int ticketBuyCostGems,
            int reputationItemId,
            long reputationOwned,
            int arenaShopId,
            long seasonEndsInSeconds,
            int seasonBattleCount,
            boolean skipUnlocked,
            int skipUnlockBattles,
            int praiseLeftToday,
            int praiseLimitToday,
            int praiseTopNum,
            boolean dailyRewardClaimed,
            boolean seasonRewardClaimed,
            List<SeasonChestDto> seasonChests,
            List<RivalDto> rivals,
            List<LeaderboardRowDto> leaderboard,
            List<RankTierRewardDto> everydayRewards,
            List<RankTierRewardDto> endRewards,
            List<BattleLogDto> battleLogs,
            DefenseLineupDto defense
    ) { }

    public record ArenaChallengeResultDto(
            boolean victory,
            int scoreBefore,
            int scoreAfter,
            int scoreDelta,
            int rankBefore,
            int rankAfter,
            boolean skipped,
            List<RewardItemDto> rewards,
            BattleReportDto battle,
            ArenaOverviewDto overview,
            String message
    ) { }

    public record ArenaActionResultDto(
            String message,
            List<RewardItemDto> rewards,
            ArenaOverviewDto overview
    ) { }

    public record DefenseUpdateRequest(
            String formationPattern,
            List<Long> slotHeroIds,
            Long reliefHeroId
    ) { }
}
