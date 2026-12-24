package com.academy.arena.controller;

import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.service.OriginalChessService.RewardRow;
import com.academy.arena.service.OriginalDuelKingService;
import com.academy.arena.service.OriginalDuelKingService.AutoDto;
import com.academy.arena.service.OriginalDuelKingService.DuelKingDto;
import com.academy.arena.service.OriginalDuelKingService.FightDto;
import com.academy.arena.service.OriginalDuelKingService.FloorRankRow;
import com.academy.arena.service.OriginalDuelKingService.HeroDto;
import com.academy.arena.service.OriginalDuelKingService.Team;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Vương Quốc Quyết Đấu (duelking_pb). */
@RestController
@RequestMapping("/api/original/duelking")
public class OriginalDuelKingApiController {

    private final OriginalDuelKingService service;

    public OriginalDuelKingApiController(OriginalDuelKingService service) { this.service = service; }

    public record RewardsDto(List<RewardRow> ranks, List<List<ItemDto>> floors) { }

    @GetMapping
    public DuelKingDto overview() {
        service.settleWeek();
        return service.overview();
    }

    @PostMapping("/lineup")
    public DuelKingDto lineup(@RequestParam int index, @RequestBody Team team) { return service.saveTeam(index, team); }

    @PostMapping("/fight")
    public FightDto fight(@RequestParam int floor, @RequestParam int level) { return service.fight(floor, level); }

    @PostMapping("/card")
    public DuelKingDto card(@RequestParam int floor, @RequestParam int index) { return service.chooseCard(floor, index); }

    @PostMapping("/reset")
    public DuelKingDto reset(@RequestParam int floor) { return service.reset(floor); }

    @GetMapping("/helpers")
    public List<HeroDto> helpers(@RequestParam int floor) { return service.helpers(floor); }

    @PostMapping("/helper")
    public DuelKingDto helper(@RequestParam int floor, @RequestParam int heroId) { return service.chooseHelper(floor, heroId); }

    @PostMapping("/auto")
    public AutoDto auto() { return service.auto(); }

    @GetMapping("/floor-rank")
    public List<FloorRankRow> floorRank(@RequestParam int floor) { return service.floorRank(floor); }

    @GetMapping("/rewards")
    public RewardsDto rewards() { return new RewardsDto(service.rankRewards(), service.floorRewards()); }
}
