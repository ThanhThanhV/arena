package com.academy.arena.controller;

import com.academy.arena.dto.OriginalArenaDtos.ArenaActionResultDto;
import com.academy.arena.dto.OriginalArenaDtos.ArenaChallengeResultDto;
import com.academy.arena.dto.OriginalArenaDtos.ArenaOverviewDto;
import com.academy.arena.dto.OriginalArenaDtos.DefenseUpdateRequest;
import com.academy.arena.dto.OriginalArenaDtos.RivalDto;
import com.academy.arena.service.OriginalArenaService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original/arena")
public class OriginalArenaApiController {

    private final OriginalArenaService arenaService;

    public OriginalArenaApiController(OriginalArenaService arenaService) {
        this.arenaService = arenaService;
    }

    @GetMapping
    public ArenaOverviewDto getOverview() {
        return arenaService.getOverview();
    }

    @PostMapping("/refresh")
    public ArenaOverviewDto refreshRivals() {
        return arenaService.refreshRivals();
    }

    @GetMapping("/rivals/{rivalKey}")
    public RivalDto inspectRival(@PathVariable String rivalKey) {
        return arenaService.inspectRival(rivalKey);
    }

    @PostMapping("/tickets/buy")
    public ArenaActionResultDto buyTickets(@RequestParam(defaultValue = "1") int count) {
        return arenaService.buyTickets(count);
    }

    @PostMapping("/challenge/{rivalKey}")
    public ArenaChallengeResultDto challenge(
            @PathVariable String rivalKey,
            @RequestParam(defaultValue = "false") boolean skip) {
        return arenaService.challenge(rivalKey, skip);
    }

    @PostMapping("/season-chests/{index}/claim")
    public ArenaActionResultDto claimSeasonChest(@PathVariable int index) {
        return arenaService.claimSeasonChest(index);
    }

    @PostMapping("/daily-reward/claim")
    public ArenaActionResultDto claimDailyReward() {
        return arenaService.claimDailyReward();
    }

    @PostMapping("/season-reward/claim")
    public ArenaActionResultDto claimSeasonReward() {
        return arenaService.claimSeasonReward();
    }

    @PostMapping("/praise/{targetKey}")
    public ArenaActionResultDto praise(@PathVariable String targetKey) {
        return arenaService.praise(targetKey);
    }

    @PutMapping("/defense")
    public ArenaOverviewDto updateDefense(@RequestBody DefenseUpdateRequest request) {
        return arenaService.updateDefense(request);
    }
}
