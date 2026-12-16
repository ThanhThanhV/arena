package com.academy.arena.controller;

import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.dto.RankDtos.RankOverviewDto;
import com.academy.arena.service.RankService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API Bảng Xếp Hạng chung (UIRank / UIRankShow). */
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
}
