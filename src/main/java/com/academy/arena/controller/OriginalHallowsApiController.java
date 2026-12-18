package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHallowsDtos.HallowsActionResultDto;
import com.academy.arena.dto.OriginalHallowsDtos.HallowsOverviewDto;
import com.academy.arena.service.OriginalHallowsService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** E2 — API Thánh Đường / Thánh Văn gốc (hallow_pb / UIMyHeroSacristy). */
@RestController
@RequestMapping("/api/original/hallows")
public class OriginalHallowsApiController {

    private final OriginalHallowsService service;

    public OriginalHallowsApiController(OriginalHallowsService service) {
        this.service = service;
    }

    @GetMapping
    public HallowsOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/{race}/level-up")
    public HallowsActionResultDto levelUp(@PathVariable int race) {
        return service.levelUp(race);
    }

    @PostMapping("/{race}/advance")
    public HallowsActionResultDto advance(@PathVariable int race) {
        return service.advance(race);
    }

    @PostMapping("/{race}/reset-advance")
    public HallowsActionResultDto resetAdvance(@PathVariable int race) {
        return service.resetAdvance(race);
    }

    @PostMapping("/{race}/strengthen")
    public HallowsActionResultDto strengthen(@PathVariable int race) {
        return service.strengthen(race);
    }

    @PostMapping("/missions/{missionId}/claim")
    public HallowsActionResultDto claimMission(@PathVariable int missionId) {
        return service.claimMission(missionId);
    }
}
