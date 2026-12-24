package com.academy.arena.controller;

import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.service.OriginalExpedService;
import com.academy.arena.service.OriginalExpedService.BuffDto;
import com.academy.arena.service.OriginalExpedService.EnterDto;
import com.academy.arena.service.OriginalExpedService.ExpedDto;
import com.academy.arena.service.OriginalExpedService.HeroDto;
import com.academy.arena.service.OriginalExpedService.LineupDto;
import com.academy.arena.service.OriginalExpedService.StageDto;
import com.academy.arena.service.OriginalExpedService.StepDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Viễn Chinh Bụi Sao (expedition_pb). */
@RestController
@RequestMapping("/api/original/exped")
public class OriginalExpedApiController {

    private final OriginalExpedService service;

    public OriginalExpedApiController(OriginalExpedService service) { this.service = service; }

    @GetMapping
    public ExpedDto overview() { return service.overview(); }

    @GetMapping("/boxes")
    public List<ItemDto> boxes(@RequestParam int level) { return service.boxes(level); }

    @PostMapping("/enter")
    public EnterDto enter(@RequestParam int level) { return service.enter(level); }

    @PostMapping("/retreat")
    public ExpedDto retreat() { return service.retreat(); }

    @PostMapping("/go")
    public StepDto go(@RequestParam int block) { return service.go(block); }

    @PostMapping("/use")
    public StepDto use(@RequestParam int block) { return service.use(block); }

    @GetMapping("/stage")
    public StageDto stage(@RequestParam int block) { return service.stage(block); }

    @PostMapping("/lineup")
    public ExpedDto lineup(@RequestBody LineupDto lineup) { return service.saveLineup(lineup); }

    @PostMapping("/fight")
    public StepDto fight(@RequestParam int block) { return service.fight(block); }

    @GetMapping("/loot")
    public List<BuffDto> loot(@RequestParam int block) { return service.loot(block); }

    @PostMapping("/pick")
    public StepDto pick(@RequestParam int block, @RequestParam int buff) { return service.pick(block, buff); }

    @PostMapping("/offers")
    public List<HeroDto> offers(@RequestParam int block) { return service.offers(block); }

    @PostMapping("/hire")
    public StepDto hire(@RequestParam int block, @RequestParam int index) { return service.hire(block, index); }
}
