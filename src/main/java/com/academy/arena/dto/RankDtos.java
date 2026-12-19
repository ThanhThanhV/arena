package com.academy.arena.dto;

import java.util.List;

/** DTO cho Bảng Xếp Hạng chung (UIRank / UIRankShow). */
public final class RankDtos {

    private RankDtos() {
    }

    public record RankEntryDto(
            int rank,
            Long entityId,
            String name,
            int level,
            long score,
            String scoreLabel,
            String subtitle,
            String avatarKey,
            boolean mine
    ) {
    }

    public record RankBoardSummaryDto(
            String type,
            String title,
            RankEntryDto top1,
            int myRank,
            String myScoreLabel,
            int totalEntries,
            int claimableRewards
    ) {
        public RankBoardSummaryDto(String type, String title, RankEntryDto top1,
                                   int myRank, String myScoreLabel, int totalEntries) {
            this(type, title, top1, myRank, myScoreLabel, totalEntries, 0);
        }
    }

    public record RankOverviewDto(
            List<RankBoardSummaryDto> boards,
            int totalClaimableRewards
    ) {
        public RankOverviewDto(List<RankBoardSummaryDto> boards) {
            this(boards, 0);
        }
    }

    public record RankBoardDetailDto(
            String type,
            String title,
            int myRank,
            String myScoreLabel,
            List<RankEntryDto> entries
    ) {
    }

    public record RankRewardMilestoneDto(
            int id,
            int order,
            long targetValue,
            String description,
            int rewardItemId,
            long rewardCount,
            boolean unlocked,
            boolean claimed
    ) {
    }

    public record RankBoardRewardsDto(
            String type,
            String title,
            long currentBest,
            String topPlayerName,
            int claimableCount,
            List<RankRewardMilestoneDto> milestones
    ) {
    }

    public record RankRewardClaimResultDto(
            String message,
            int rewardItemId,
            long rewardCount,
            RankBoardRewardsDto rewards
    ) {
    }
}
