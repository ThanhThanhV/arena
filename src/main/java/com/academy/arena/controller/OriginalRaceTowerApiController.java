package com.academy.arena.controller;

import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerBattleResultDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerDetailDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerSummaryDto;
import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.service.OriginalPveService.AwardDto;
import com.academy.arena.service.OriginalRaceTowerService;
import com.academy.arena.service.RankService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** C5 — API Tháp Hệ gốc (racetower_pb / TAB_RaceTowerOpen / TAB_ClimbTower Type 2..6). */
@RestController
@RequestMapping("/api/original/race-towers")
public class OriginalRaceTowerApiController {

    private final OriginalRaceTowerService service;
    private RankService rankService;

    public OriginalRaceTowerApiController(OriginalRaceTowerService service) {
        this.service = service;
    }

    @Autowired(required = false)
    public void setRankService(RankService rankService) {
        this.rankService = rankService;
    }

    @GetMapping
    public List<RaceTowerSummaryDto> overview() {
        return service.listOverview();
    }

    @GetMapping("/{raceType}")
    public RaceTowerDetailDto detail(@PathVariable int raceType) {
        return service.detail(raceType);
    }

    @PostMapping("/{raceType}/challenge")
    public RaceTowerBattleResultDto challenge(@PathVariable int raceType) {
        return service.challenge(raceType);
    }

    @PostMapping("/{raceType}/stage-clear/claim")
    public AwardDto claimStageClear(@PathVariable int raceType) {
        return service.claimStageClear(raceType);
    }

    /** MSG_RACETOWER_RANK_REQ — Bảng xếp hạng riêng từng Tháp Hệ (Race 2..6). */
    @GetMapping("/{raceType}/rank")
    public RankBoardDetailDto rank(@PathVariable int raceType) {
        if (raceType < 2 || raceType > 6) {
            throw new IllegalArgumentException("Tháp Hệ không hợp lệ: " + raceType);
        }
        if (rankService == null) {
            throw new IllegalStateException("Hệ thống BXH chưa sẵn sàng.");
        }
        return rankService.getBoard("RACE_TOWER_" + raceType);
    }
}
