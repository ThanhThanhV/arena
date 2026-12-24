package com.academy.arena.controller;

import com.academy.arena.service.OriginalHunterService;
import com.academy.arena.service.OriginalHunterService.AntDto;
import com.academy.arena.service.OriginalHunterService.AntFightDto;
import com.academy.arena.service.OriginalHunterService.HunterDto;
import com.academy.arena.service.OriginalHunterService.HunterFightDto;
import com.academy.arena.service.OriginalHunterService.HunterSweepDto;
import com.academy.arena.service.OriginalHunterService.Lineup;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Thợ Săn × Thí Luyện (huntertrial_pb) và Thảo Phạt × Vua Kiến (multiple_pb). */
@RestController
@RequestMapping("/api/original")
public class OriginalHunterApiController {

    private final OriginalHunterService service;

    public OriginalHunterApiController(OriginalHunterService service) { this.service = service; }

    @GetMapping("/hunter")
    public HunterDto hunter() { return service.hunter(); }

    @PostMapping("/hunter/fight")
    public HunterFightDto fight() { return service.hunterFight(); }

    @PostMapping("/hunter/sweep")
    public HunterSweepDto sweep() { return service.sweep(); }

    @GetMapping("/antman")
    public AntDto ant() { return service.ant(); }

    @PostMapping("/antman/lineup")
    public AntDto antLineup(@RequestParam int index, @RequestBody Lineup lineup) { return service.antLineup(index, lineup); }

    @PostMapping("/antman/swap")
    public AntDto antSwap(@RequestParam int index) { return service.antSwap(index); }

    @PostMapping("/antman/fight")
    public AntFightDto antFight() { return service.antFight(); }
}
