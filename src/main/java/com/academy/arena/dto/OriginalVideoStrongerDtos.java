package com.academy.arena.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

/**
 * DTO cho G7 (UIVideo / UIVideoRecords / UIVideoCollect) & G8 (UIStronger / UIStrongerRefer / UIWorldLv).
 */
public final class OriginalVideoStrongerDtos {
    private OriginalVideoStrongerDtos() { }

    // ---- G7: Video phát lại trận ----
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record VideoUnitBriefDto(
            String name,
            String modelId,
            int level,
            int stars,
            int slot,
            int race
    ) { }

    public record VideoSummaryDto(
            Long id,
            Long ownerPlayerId,
            String ownerName,
            int ownerLevel,
            long ownerPower,
            String enemyName,
            int enemyLevel,
            long enemyPower,
            String category,
            String categoryLabel,
            String modeTitle,
            boolean victory,
            int totalRounds,
            int likesCount,
            int viewsCount,
            int sharesCount,
            boolean praisedByMe,
            boolean collectedByMe,
            long createdAtEpochMs,
            List<VideoUnitBriefDto> atkTeam,
            List<VideoUnitBriefDto> defTeam
    ) { }

    public record VideoShareRequest(String channel) { }

    public record VideoFeedDto(
            String tab,
            int dailyPraiseUsed,
            int dailyPraiseLimit,
            int praiseGoldReward,
            int collectedCount,
            int maxCollectRecords,
            int personalCount,
            int maxPersonalRecords,
            int reportLevelRange,
            boolean hasRedDot,
            boolean hasGuild,
            List<VideoSummaryDto> videos
    ) { }

    public record VideoReplayDto(
            VideoSummaryDto video,
            BattleReportDto report
    ) { }

    public record VideoActionDto(
            VideoSummaryDto video,
            int dailyPraiseUsed,
            int dailyPraiseLimit,
            long goldRewarded,
            int collectedCount,
            int maxCollectRecords,
            String message
    ) { }

    // ---- G8: Mạnh Hơn (UIStronger / UIStrongerRefer) & Cấp Thế Giới (UIWorldLv) ----
    public record HeroCategoryScoreDto(
            int type,
            String name,
            String desc,
            int icon,
            int sourceId,
            int myScore,
            int targetScore,
            int percent,
            String rating,
            String actionTarget
    ) { }

    public record HeroStrongerScoreDto(
            Long instanceId,
            int originalHeroId,
            String heroName,
            String modelId,
            int race,
            int level,
            int stars,
            long power,
            int totalScore,
            int targetTotalScore,
            int percent,
            List<HeroCategoryScoreDto> categories
    ) { }

    public record StrongerHeroUnitDto(
            int heroId,
            String name,
            String modelId,
            int race,
            int star,
            int quality,
            String roleTag,
            boolean owned
    ) { }

    public record StrongerTeamDto(
            int id,
            String name,
            String coreDesc,
            String strategyDesc,
            List<StrongerHeroUnitDto> members
    ) { }

    public record RecommendLineupDto(
            int id,
            String name,
            String analysis,
            List<StrongerHeroUnitDto> members
    ) { }

    public record StrongerResourceDto(
            int id,
            String name,
            int icon,
            String desc,
            List<String> sourceLabels,
            String primaryTarget
    ) { }

    public record StrongerFaqDto(
            int id,
            String title,
            List<String> lines
    ) { }

    public record WorldLevelDto(
            int worldLevel,
            int playerLevel,
            int levelGap,
            int expBonusPct,
            int serverDay,
            int topPlayerLevel,
            String summary,
            List<String> rules
    ) { }

    public record StrongerOverviewDto(
            List<HeroStrongerScoreDto> heroScores,
            List<StrongerTeamDto> recommendedTeams,
            List<RecommendLineupDto> recommendLineups,
            List<StrongerResourceDto> resourceGuides,
            List<StrongerFaqDto> faqs,
            WorldLevelDto worldLevel
    ) { }
}
