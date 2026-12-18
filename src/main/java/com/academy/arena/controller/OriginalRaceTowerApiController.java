package com.academy.arena.controller;

import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerBattleResultDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerDetailDto;
import com.academy.arena.dto.OriginalRaceTowerDtos.RaceTowerSummaryDto;
import com.academy.arena.service.OriginalPveService.AwardDto;
import com.academy.arena.service.OriginalRaceTowerService;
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

    public OriginalRaceTowerApiController(OriginalRaceTowerService service) {
        this.service = service;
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
}
