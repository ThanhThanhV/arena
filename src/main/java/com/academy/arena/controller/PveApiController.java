package com.academy.arena.controller;

import com.academy.arena.domain.enums.DungeonType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.BossBattleReportDto;
import com.academy.arena.dto.BossMilestoneClaimDto;
import com.academy.arena.dto.PveOverviewDto;
import com.academy.arena.service.PveModeService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/pve")
public class PveApiController {

    private final PveModeService pveService;

    public PveApiController(PveModeService pveService) {
        this.pveService = pveService;
    }

    @GetMapping("/overview")
    public PveOverviewDto getOverview() {
        return pveService.getOverview();
    }

    @PostMapping("/tower/battle")
    public BattleReportDto battleEndlessTower() {
        return pveService.battleEndlessTower();
    }

    @PostMapping("/faction-tower/{faction}/battle")
    public BattleReportDto battleFactionTower(@PathVariable Faction faction) {
        return pveService.battleFactionTower(faction);
    }

    @PostMapping("/dungeon/{type}/battle")
    public BattleReportDto battleDungeon(@PathVariable DungeonType type, @RequestParam(defaultValue = "1") int tier) {
        return pveService.battleDailyDungeon(type, tier);
    }

    @PostMapping("/boss/battle")
    public BossBattleReportDto battleBoss() {
        return pveService.battleWorldBoss();
    }

    @PostMapping("/boss/claim/{milestoneIndex}")
    public BossMilestoneClaimDto claimBossMilestone(@PathVariable int milestoneIndex) {
        return pveService.claimBossMilestone(milestoneIndex);
    }
}
