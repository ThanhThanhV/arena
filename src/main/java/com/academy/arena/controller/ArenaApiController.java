package com.academy.arena.controller;

import com.academy.arena.dto.ArenaBattleReportDto;
import com.academy.arena.dto.ArenaDefenseUpdateRequest;
import com.academy.arena.dto.ArenaOverviewDto;
import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.service.ArenaService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/arena")
public class ArenaApiController {

    private final ArenaService arenaService;

    public ArenaApiController(ArenaService arenaService) {
        this.arenaService = arenaService;
    }

    @GetMapping("/overview")
    public ArenaOverviewDto getOverview() {
        return arenaService.getOverview();
    }

    @PutMapping("/defense")
    public ArenaOverviewDto updateDefense(@RequestBody ArenaDefenseUpdateRequest req) {
        return arenaService.updateDefense(req == null ? null : req.slotHeroIds());
    }

    @PostMapping("/challenge/{opponentIndex}")
    public ArenaBattleReportDto challengeOpponent(@PathVariable int opponentIndex) {
        return arenaService.challengeOpponent(opponentIndex);
    }

    @PostMapping("/claim-daily")
    public ShopBuyResultDto claimDailyReward() {
        return arenaService.claimDailyReward();
    }

    @PostMapping("/shop/buy/{offerCode}")
    public ShopBuyResultDto buyShopOffer(@PathVariable String offerCode) {
        return arenaService.buyShopOffer(offerCode);
    }

    // Epic 12 / BL-58 — Đấu Trường theo bản gốc
    @PostMapping("/refresh")
    public ArenaOverviewDto refreshOpponents() {
        return arenaService.refreshOpponents();
    }

    @PostMapping("/tickets/buy")
    public ArenaOverviewDto buyTickets(@RequestParam(defaultValue = "1") int count) {
        return arenaService.buyChallengeTickets(count);
    }

    @PostMapping("/season-chest/{index}/claim")
    public ArenaOverviewDto claimSeasonChest(@PathVariable int index) {
        return arenaService.claimSeasonChest(index);
    }
}
