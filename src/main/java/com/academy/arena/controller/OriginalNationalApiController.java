package com.academy.arena.controller;

import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.service.OriginalNationalService;
import com.academy.arena.service.OriginalNationalService.AwardDto;
import com.academy.arena.service.OriginalNationalService.FightDto;
import com.academy.arena.service.OriginalNationalService.HeroDto;
import com.academy.arena.service.OriginalNationalService.HeroInfoDto;
import com.academy.arena.service.OriginalNationalService.LogDto;
import com.academy.arena.service.OriginalNationalService.NationalDto;
import com.academy.arena.service.OriginalNationalService.RankRewardsDto;
import com.academy.arena.service.OriginalNationalService.Team;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Đấu Trường Toàn Dân (competition_pb). */
@RestController
@RequestMapping("/api/original/national")
public class OriginalNationalApiController {

    private final OriginalNationalService service;

    public OriginalNationalApiController(OriginalNationalService service) { this.service = service; }

    @GetMapping
    public NationalDto overview() {
        service.settleSeason();
        return service.overview();
    }

    @PostMapping("/lineup")
    public NationalDto lineup(@RequestParam int index, @RequestBody Team team) { return service.saveTeam(index, team); }

    @PostMapping("/match")
    public NationalDto match() { return service.match(); }

    @PostMapping("/fight")
    public FightDto fight() { return service.fight(); }

    @PostMapping("/buy")
    public NationalDto buy() { return service.buy(); }

    @PostMapping("/box")
    public AwardDto box(@RequestParam int tier) { return service.claimBox(tier); }

    @PostMapping("/task")
    public AwardDto task(@RequestParam int index) { return service.claimTask(index); }

    @GetMapping("/logs")
    public List<LogDto> logs() { return service.logs(); }

    @GetMapping("/replay")
    public BattleReportDto replay(@RequestParam long id, @RequestParam int bout) { return service.replay(id, bout); }

    @GetMapping("/people")
    public List<RankEntryDto> people(@RequestParam int tier) { return service.people(tier); }

    @GetMapping("/rewards")
    public RankRewardsDto rewards() { return service.rankRewards(); }

    @GetMapping("/heroes")
    public List<HeroDto> heroes() { return service.heroes(); }

    @GetMapping("/hero")
    public HeroInfoDto hero(@RequestParam int id) { return service.hero(id); }
}
