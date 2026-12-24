package com.academy.arena.controller;

import com.academy.arena.service.OriginalMazeService;
import com.academy.arena.service.OriginalMazeService.MazeDto;
import com.academy.arena.service.OriginalMazeService.StepDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Mê Cung Ảo Cảnh (maze_pb). */
@RestController
@RequestMapping("/api/original/maze")
public class OriginalMazeApiController {

    private final OriginalMazeService service;

    public OriginalMazeApiController(OriginalMazeService service) { this.service = service; }

    @GetMapping
    public MazeDto overview() { return service.overview(); }

    @PostMapping("/start")
    public MazeDto start(@RequestBody List<Long> heroIds) { return service.start(heroIds); }

    @PostMapping("/select")
    public MazeDto select(@RequestParam long heroId) { return service.select(heroId); }

    @PostMapping("/fight")
    public StepDto fight(@RequestParam int guard, @RequestParam(defaultValue = "false") boolean skip) { return service.fight(guard, skip); }

    @PostMapping("/answer")
    public StepDto answer(@RequestParam int pos, @RequestParam int choice) { return service.answer(pos, choice); }

    @PostMapping("/divine")
    public StepDto divine(@RequestParam int pos, @RequestParam int card) { return service.divine(pos, card); }

    @PostMapping("/key")
    public StepDto key(@RequestParam int pos) { return service.takeKey(pos); }

    @PostMapping("/box")
    public StepDto box(@RequestParam int pos) { return service.openBox(pos); }

    @PostMapping("/potion")
    public MazeDto potion(@RequestParam long heroId) { return service.usePotion(heroId); }

    @PostMapping("/poison")
    public StepDto poison(@RequestParam int guard) { return service.usePoison(guard); }

    @PostMapping("/summon")
    public MazeDto summon() { return service.useSummon(); }

    @PostMapping("/buy")
    public StepDto buy(@RequestParam int index) { return service.buy(index); }

    @PostMapping("/sweep")
    public StepDto sweep() { return service.sweep(); }

    @PostMapping("/goal")
    public StepDto goal() { return service.claimGoal(); }

    @PostMapping("/next")
    public StepDto next() { return service.nextLayer(); }
}
