package com.academy.arena.controller;

import com.academy.arena.dto.OriginalGrailDtos.DrawResultDto;
import com.academy.arena.dto.OriginalGrailDtos.FeteDto;
import com.academy.arena.dto.OriginalGrailDtos.ShopBuyDto;
import com.academy.arena.dto.OriginalGrailDtos.ShopDto;
import com.academy.arena.dto.OriginalGrailDtos.WarAwardDto;
import com.academy.arena.dto.OriginalGrailDtos.WarBattleDto;
import com.academy.arena.dto.OriginalGrailDtos.WarDto;
import com.academy.arena.service.OriginalGrailService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Trận Chiến Chén Thánh, Kho Báu Đế Vương, Cửa Hàng Bảo Khí (treasure_pb). */
@RestController
@RequestMapping("/api/original/grail")
public class OriginalGrailApiController {

    private final OriginalGrailService service;

    public OriginalGrailApiController(OriginalGrailService service) {
        this.service = service;
    }

    @GetMapping("/war")
    public WarDto war() { return service.war(); }

    @PostMapping("/war/{stage}/{level}/challenge")
    public WarBattleDto challenge(@PathVariable int stage, @PathVariable int level) { return service.challenge(stage, level); }

    @PostMapping("/war/{stage}/{level}/sweep")
    public WarAwardDto sweep(@PathVariable int stage, @PathVariable int level) { return service.sweep(stage, level); }

    @PostMapping("/war/buy")
    public WarDto buyCount() { return service.buyCount(); }

    @PostMapping("/war/{stage}/box/{pos}")
    public WarAwardDto claimStarBox(@PathVariable int stage, @PathVariable int pos) { return service.claimStarBox(stage, pos); }

    @GetMapping("/fete")
    public FeteDto fete() { return service.fete(); }

    @PostMapping("/fete/draw")
    public DrawResultDto draw(@RequestParam(defaultValue = "1") int count) { return service.draw(count); }

    @PostMapping("/fete/box/{pos}")
    public DrawResultDto claimDrawBox(@PathVariable int pos) { return service.claimDrawBox(pos); }

    @GetMapping("/shop/{suit}")
    public ShopDto shop(@PathVariable int suit) { return service.shop(suit); }

    @PostMapping("/shop/goods/{goodsId}/buy")
    public ShopBuyDto buyGoods(@PathVariable int goodsId, @RequestParam(defaultValue = "1") int count) {
        return service.buyGoods(goodsId, count);
    }
}
