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
            int totalEntries
    ) {
    }

    public record RankOverviewDto(
            List<RankBoardSummaryDto> boards
    ) {
    }

    public record RankBoardDetailDto(
            String type,
            String title,
            int myRank,
            String myScoreLabel,
            List<RankEntryDto> entries
    ) {
    }
}
