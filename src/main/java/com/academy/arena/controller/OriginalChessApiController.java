package com.academy.arena.controller;

import com.academy.arena.service.OriginalChessService;
import com.academy.arena.service.OriginalChessService.ChessDto;
import com.academy.arena.service.OriginalChessService.HeroDto;
import com.academy.arena.service.OriginalChessService.RewardRow;
import com.academy.arena.service.OriginalChessService.StepDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Mê Cung Bàn Cờ (chessboard_pb). */
@RestController
@RequestMapping("/api/original/chess")
public class OriginalChessApiController {

    private final OriginalChessService service;

    public OriginalChessApiController(OriginalChessService service) { this.service = service; }

    @GetMapping
    public ChessDto overview() {
        service.settleWeek();
        return service.overview();
    }

    @PostMapping("/move")
    public StepDto move() { return service.move(); }

    @PostMapping("/challenge")
    public StepDto challenge() { return service.challenge(); }

    @PostMapping("/next")
    public ChessDto next() { return service.nextFloor(); }

    @PostMapping("/buy")
    public ChessDto buy(@RequestParam int count) { return service.buy(count); }

    @GetMapping("/exclusives")
    public List<HeroDto> exclusives() { return service.exclusiveHeroes(); }

    @PostMapping("/activate")
    public ChessDto activate(@RequestParam long heroId) { return service.activate(heroId); }

    @GetMapping("/rank-rewards")
    public List<RewardRow> rankRewards() { return service.rankRewards(); }
}
