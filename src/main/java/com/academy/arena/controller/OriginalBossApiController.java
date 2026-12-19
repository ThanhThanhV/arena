package com.academy.arena.controller;

import com.academy.arena.dto.OriginalBossDtos.BossBuyResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossChallengeResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossClaimResultDto;
import com.academy.arena.dto.OriginalBossDtos.BossOverviewDto;
import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.service.OriginalBossService;
import com.academy.arena.service.RankService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** C2 — API Săn Boss gốc (Tấn Công Thứ Nguyên / boss_pb / TAB_BossLevel / TAB_BossLevelReward). */
@RestController
@RequestMapping("/api/original/boss")
public class OriginalBossApiController {

    private final OriginalBossService service;
    private RankService rankService;

    public OriginalBossApiController(OriginalBossService service) {
        this.service = service;
    }

    @Autowired(required = false)
    public void setRankService(RankService rankService) {
        this.rankService = rankService;
    }

    @GetMapping
    public BossOverviewDto overview() {
        return service.getOverview();
    }

    /** I11 — Bảng xếp hạng sát thương Săn Boss (Tấn Công Thứ Nguyên). */
    @GetMapping("/rank")
    public RankBoardDetailDto rank() {
        if (rankService == null) {
            return new RankBoardDetailDto("BOSS", "BXH Tấn Công Thứ Nguyên", 0, "0 ST", java.util.List.of());
        }
        return rankService.getBoard("BOSS");
    }

    @PostMapping("/challenge")
    public BossChallengeResultDto challenge() {
        return service.challenge();
    }

    @PostMapping("/buy")
    public BossBuyResultDto buyAttempt() {
        return service.buyAttempt();
    }

    @PostMapping("/milestones/{threshold}/claim")
    public BossClaimResultDto claimMilestone(@PathVariable long threshold) {
        return service.claimMilestone(threshold);
    }
}
