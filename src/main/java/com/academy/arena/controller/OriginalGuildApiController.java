package com.academy.arena.controller;

import com.academy.arena.dto.OriginalGuildDtos.GuildActionResultDto;
import com.academy.arena.dto.OriginalGuildDtos.GuildBattleResultDto;
import com.academy.arena.dto.OriginalGuildDtos.OriginalGuildOverviewDto;
import com.academy.arena.service.OriginalGuildService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original/guild")
public class OriginalGuildApiController {

    private final OriginalGuildService guildService;

    public OriginalGuildApiController(OriginalGuildService guildService) {
        this.guildService = guildService;
    }

    @GetMapping
    public OriginalGuildOverviewDto getOverview() {
        return guildService.getOverview();
    }

    @PostMapping("/build/{tier}")
    public GuildActionResultDto build(@PathVariable int tier) {
        return guildService.build(tier);
    }

    @PostMapping("/active/missions/{missionId}/claim")
    public GuildActionResultDto claimActiveMission(@PathVariable int missionId) {
        return guildService.claimActiveMission(missionId);
    }

    @PostMapping("/active/level-reward/claim")
    public GuildActionResultDto claimActiveLevelReward() {
        return guildService.claimActiveLevelReward();
    }

    @PostMapping("/red/send/{typeId}")
    public GuildActionResultDto sendRedEnvelope(@PathVariable int typeId) {
        return guildService.sendRedEnvelope(typeId);
    }

    @PostMapping("/red/claim/{envelopeId}")
    public GuildActionResultDto claimRedEnvelope(@PathVariable String envelopeId) {
        return guildService.claimRedEnvelope(envelopeId);
    }

    @PostMapping("/copies/buff")
    public GuildActionResultDto boostCopyBuff() {
        return guildService.boostCopyBuff();
    }

    @PostMapping("/copies/challenge")
    public GuildBattleResultDto challengeCopy() {
        return guildService.challengeCopy();
    }

    @PostMapping("/copies/sweep")
    public GuildBattleResultDto sweepCopy() {
        return guildService.sweepCopy();
    }

    @PostMapping("/copies/buy")
    public GuildActionResultDto buyCopyAttempt() {
        return guildService.buyCopyAttempt();
    }

    @PostMapping("/boss/challenge")
    public GuildBattleResultDto challengeGuildBoss() {
        return guildService.challengeGuildBoss();
    }

    @PostMapping("/boss/rewards/{index}/claim")
    public GuildActionResultDto claimBossReward(@PathVariable int index) {
        return guildService.claimBossReward(index);
    }
}
