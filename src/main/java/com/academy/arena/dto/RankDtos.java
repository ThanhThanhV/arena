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
            boolean mine,
            /** Khung đầu tướng đang đeo (HeadFrameIcon), mặc định 1. */
            int avatarFrameIcon,
            /** Hình tượng đứng trên bục top 3; null = không có (Guild NPC). */
            String modelId,
            /** Giá trị cột cuối của bảng, viết đúng như bản gốc (tên ải, số tầng...). */
            String valueText,
            /** Chỉ có ở bảng Guild. */
            RankGuildDto guild
    ) {
    }

    public record RankGuildDto(Long leaderId, String leaderName, int memberCount, int memberLimit, long totalPower) {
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
            List<RankEntryDto> entries,
            /** Dòng "Bản thân" (bảng Guild: guild của tôi); null = chưa có guild. */
            RankEntryDto me
    ) {
        public RankBoardDetailDto(String type, String title, int myRank, String myScoreLabel, List<RankEntryDto> entries) {
            this(type, title, myRank, myScoreLabel, entries, null);
        }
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
