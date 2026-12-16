package com.academy.arena.controller;

import com.academy.arena.dto.OriginalMissionDtos.MissionClaimResultDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionOverviewDto;
import com.academy.arena.service.OriginalMissionService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 6.0c — API Nhiệm Vụ gốc (mission_pb: TAB_DailyMission, TAB_DailyActive, TAB_Achievement, TAB_MainTask). */
@RestController
@RequestMapping("/api/original/missions")
public class OriginalMissionApiController {

    private final OriginalMissionService service;

    public OriginalMissionApiController(OriginalMissionService service) {
        this.service = service;
    }

    @GetMapping
    public MissionOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/daily/{id}/claim")
    public MissionClaimResultDto claimDaily(@PathVariable int id) {
        return service.claimDaily(id);
    }

    @PostMapping("/daily-active/{id}/claim")
    public MissionClaimResultDto claimDailyActive(@PathVariable int id) {
        return service.claimDailyActive(id);
    }

    @PostMapping("/achievements/{id}/claim")
    public MissionClaimResultDto claimAchievement(@PathVariable int id) {
        return service.claimAchievement(id);
    }

    @PostMapping("/main-tasks/{id}/claim")
    public MissionClaimResultDto claimMainTask(@PathVariable int id) {
        return service.claimMainTask(id);
    }
}
