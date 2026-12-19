package com.academy.arena.controller;

import com.academy.arena.dto.OriginalActivityDtos.ActivityActionResultDto;
import com.academy.arena.dto.OriginalActivityDtos.OriginalActivityOverviewDto;
import com.academy.arena.service.OriginalActivityService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original/activity")
public class OriginalActivityApiController {

    private final OriginalActivityService activityService;

    public OriginalActivityApiController(OriginalActivityService activityService) {
        this.activityService = activityService;
    }

    @GetMapping
    public OriginalActivityOverviewDto getOverview() {
        return activityService.getOverview();
    }

    @PostMapping("/hunter/missions/{missionId}/claim")
    public ActivityActionResultDto claimHunterMission(@PathVariable int missionId) {
        return activityService.claimHunterMission(missionId);
    }

    @PostMapping("/hunter/level-up")
    public ActivityActionResultDto levelUpHunter() {
        return activityService.levelUpHunter();
    }

    @PostMapping("/eight-days/{day}/claim")
    public ActivityActionResultDto claimEightDay(@PathVariable int day) {
        return activityService.claimEightDay(day);
    }

    @PostMapping("/war-pass/unlock-elite")
    public ActivityActionResultDto unlockWarPassElite() {
        return activityService.unlockWarPassElite();
    }

    @PostMapping("/war-pass/buy-level")
    public ActivityActionResultDto buyWarPassLevel() {
        return activityService.buyWarPassLevel();
    }

    @PostMapping("/war-pass/claim/{level}")
    public ActivityActionResultDto claimWarPassTier(
            @PathVariable int level,
            @RequestParam(defaultValue = "free") String track
    ) {
        return activityService.claimWarPassTier(level, track);
    }

    @PostMapping("/war-pass/claim-all")
    public ActivityActionResultDto claimAllWarPass() {
        return activityService.claimAllWarPass();
    }

    @PostMapping("/funds/{code}/unlock-elite")
    public ActivityActionResultDto unlockFundElite(@PathVariable String code) {
        return activityService.unlockFundElite(code);
    }

    @PostMapping("/funds/{code}/claim/{index}")
    public ActivityActionResultDto claimFundMilestone(
            @PathVariable String code,
            @PathVariable int index,
            @RequestParam(defaultValue = "free") String track
    ) {
        return activityService.claimFundMilestone(code, index, track);
    }

    @PostMapping("/funds/{code}/claim-all")
    public ActivityActionResultDto claimAllFund(@PathVariable String code) {
        return activityService.claimAllFund(code);
    }
}
