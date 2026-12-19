package com.academy.arena.controller;

import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.dto.RankDtos.RankBoardRewardsDto;
import com.academy.arena.dto.RankDtos.RankOverviewDto;
import com.academy.arena.dto.RankDtos.RankRewardClaimResultDto;
import com.academy.arena.service.RankService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API Bảng Xếp Hạng chung (UIRank / UIRankShow / UIRankReward). */
@RestController
@RequestMapping("/api/ranks")
public class RankApiController {

    private final RankService rankService;

    public RankApiController(RankService rankService) {
        this.rankService = rankService;
    }

    @GetMapping
    public RankOverviewDto overview() {
        return rankService.getOverview();
    }

    @GetMapping("/{type}")
    public RankBoardDetailDto board(@PathVariable String type) {
        return rankService.getBoard(type);
    }

    @GetMapping("/{type}/rewards")
    public RankBoardRewardsDto boardRewards(@PathVariable String type) {
        return rankService.getBoardRewards(type);
    }

    @PostMapping("/{type}/rewards/{rewardId}/claim")
    public RankRewardClaimResultDto claimReward(@PathVariable String type, @PathVariable int rewardId) {
        return rankService.claimBoardReward(type, rewardId);
    }
}
