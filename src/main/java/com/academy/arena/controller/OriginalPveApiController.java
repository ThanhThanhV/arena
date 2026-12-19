package com.academy.arena.controller;

import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.service.OriginalPveService;
import com.academy.arena.service.OriginalPveService.AwardDto;
import com.academy.arena.service.OriginalPveService.BattleResultDto;
import com.academy.arena.service.OriginalPveService.InstanceTypeDto;
import com.academy.arena.service.OriginalPveService.TowerDto;
import com.academy.arena.service.RankService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** PvE gốc — Tháp Vô Tận (tower_pb) và Phó bản ngày (instance_pb). */
@RestController
@RequestMapping("/api/original")
public class OriginalPveApiController {

    private final OriginalPveService service;
    private RankService rankService;

    public OriginalPveApiController(OriginalPveService service) {
        this.service = service;
    }

    @Autowired(required = false)
    public void setRankService(RankService rankService) {
        this.rankService = rankService;
    }

    @GetMapping("/tower")
    public TowerDto tower() {
        return service.tower();
    }

    @PostMapping("/tower/challenge")
    public BattleResultDto towerChallenge() {
        return service.towerChallenge();
    }

    @PostMapping("/tower/sweep")
    public AwardDto towerSweep() {
        return service.towerSweep();
    }

    @PostMapping("/tower/stage-clear/claim")
    public AwardDto towerStageClear() {
        return service.towerStageClear();
    }

    @GetMapping("/instances")
    public List<InstanceTypeDto> instances() {
        return service.instances();
    }

    @PostMapping("/instances/{type}/challenge/{difficulty}")
    public BattleResultDto instanceChallenge(@PathVariable int type, @PathVariable int difficulty) {
        return service.instanceChallenge(type, difficulty);
    }

    @PostMapping("/instances/{type}/sweep")
    public AwardDto instanceSweep(@PathVariable int type,
                                  @RequestParam(defaultValue = "false") boolean all,
                                  @RequestParam(required = false) Integer difficulty) {
        return service.instanceSweep(type, all, difficulty);
    }

    // ---------------- Cung Hades (TOWER_PURGATORY_*)

    @GetMapping("/purgatory")
    public OriginalPveService.PurgatoryDto purgatory() {
        return service.purgatory();
    }

    @PostMapping("/purgatory/challenge/{layer}")
    public OriginalPveService.PurBattleDto purgatoryChallenge(@PathVariable int layer) {
        return service.purgatoryChallenge(layer);
    }

    @PostMapping("/purgatory/sweep")
    public AwardDto purgatorySweep() {
        return service.purgatorySweep();
    }

    @PostMapping("/purgatory/buy")
    public AwardDto purgatoryBuy() {
        return service.purgatoryBuy();
    }

    @PostMapping("/purgatory/star-reward/{type}/{index}")
    public AwardDto purgatoryStarReward(@PathVariable int type, @PathVariable int index) {
        return service.purgatoryStarReward(type, index);
    }

    /** BXH Cung Hades riêng (theo tầng & tổng sao). */
    @GetMapping("/purgatory/rank")
    public RankBoardDetailDto purgatoryRank() {
        if (rankService == null) {
            throw new IllegalStateException("Hệ thống BXH chưa sẵn sàng.");
        }
        return rankService.getBoard("PURGATORY");
    }
}
