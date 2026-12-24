package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.service.OriginalConquerService;
import com.academy.arena.service.OriginalConquerService.ConquerDto;
import com.academy.arena.service.OriginalConquerService.StepDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Xâm Lược Xeno (conquer_pb). */
@RestController
@RequestMapping("/api/original/conquer")
public class OriginalConquerApiController {

    private final OriginalConquerService service;

    public OriginalConquerApiController(OriginalConquerService service) { this.service = service; }

    @GetMapping
    public ConquerDto overview() { return service.overview(); }

    /** Đội hình riêng của Xeno, id âm là tướng thuê. */
    @PostMapping("/lineup")
    public ConquerDto lineup(@RequestBody OriginalHeroFormationUpdateRequest team) { return service.saveLineup(team); }

    @PostMapping("/challenge")
    public StepDto challenge(@RequestParam int cell) { return service.challenge(cell); }

    @PostMapping("/chip")
    public ConquerDto chip(@RequestParam int cell, @RequestParam int id) { return service.chooseChip(cell, id); }

    @PostMapping("/hire")
    public ConquerDto hire(@RequestParam int cell, @RequestParam int id) { return service.hire(cell, id); }

    @PostMapping("/fountain")
    public ConquerDto fountain(@RequestParam int cell) { return service.fountain(cell); }

    @PostMapping("/revive")
    public ConquerDto revive(@RequestParam int cell) { return service.revive(cell); }

    @PostMapping("/buy")
    public StepDto buy(@RequestParam int cell, @RequestParam int position) { return service.buy(cell, position); }

    @PostMapping("/leave-shop")
    public ConquerDto leaveShop(@RequestParam int cell) { return service.leaveShop(cell); }

    @PostMapping("/box")
    public StepDto box() { return service.openBox(); }

    @PostMapping("/next")
    public ConquerDto next() { return service.nextFloor(); }

    @PostMapping("/stone")
    public ConquerDto stone() { return service.useStone(); }

    @PostMapping("/sweep")
    public StepDto sweep() { return service.sweep(); }
}
