package com.academy.arena.controller;

import com.academy.arena.dto.OriginalChaosDtos.AwardDto;
import com.academy.arena.dto.OriginalChaosDtos.BattleDto;
import com.academy.arena.dto.OriginalChaosDtos.ChaosDto;
import com.academy.arena.dto.OriginalChaosDtos.RankRewardDto;
import com.academy.arena.service.OriginalChaosService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Thế Giới Hỗn Loạn (chaos_pb). Tổng kết tuần chạy trước mỗi yêu cầu, ngoài giao dịch của người chơi. */
@RestController
@RequestMapping("/api/original/chaos")
public class OriginalChaosApiController {

    private final OriginalChaosService service;

    public OriginalChaosApiController(OriginalChaosService service) {
        this.service = service;
    }

    @GetMapping
    public ChaosDto overview() {
        service.settleWeek();
        return service.overview();
    }

    @PostMapping("/{race}/{level}/challenge")
    public BattleDto challenge(@PathVariable int race, @PathVariable int level) {
        service.settleWeek();
        return service.challenge(race, level);
    }

    @PostMapping("/{race}/{level}/sweep")
    public AwardDto sweep(@PathVariable int race, @PathVariable int level, @RequestParam(defaultValue = "1") int count) {
        service.settleWeek();
        return service.sweep(race, level, count);
    }

    @PostMapping("/{race}/fast")
    public AwardDto fast(@PathVariable int race) {
        service.settleWeek();
        return service.fast(race);
    }

    @PostMapping("/buy")
    public ChaosDto buy(@RequestParam(defaultValue = "1") int count) {
        service.settleWeek();
        return service.buy(count);
    }

    @GetMapping("/rank-rewards")
    public List<RankRewardDto> rankRewards() { return service.rankRewards(); }
}
