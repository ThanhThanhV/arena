package com.academy.arena.controller;

import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.service.OriginalOceanService;
import com.academy.arena.service.OriginalOceanService.FightDto;
import com.academy.arena.service.OriginalOceanService.Lineup;
import com.academy.arena.service.OriginalOceanService.OceanDto;
import com.academy.arena.service.OriginalOceanService.StageDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

/** Suton Oshan (stone_pb). */
@RestController
@RequestMapping("/api/original/ocean")
public class OriginalOceanApiController {

    private final OriginalOceanService service;

    public OriginalOceanApiController(OriginalOceanService service) { this.service = service; }

    @GetMapping
    public OceanDto overview() { return service.overview(); }

    @GetMapping("/stage")
    public StageDto stage(@RequestParam int module, @RequestParam int road, @RequestParam int level) { return service.stage(module, road, level); }

    @GetMapping("/boss")
    public StageDto boss(@RequestParam int module) { return service.bossStage(module); }

    @GetMapping("/rewards")
    public Map<String, List<ItemDto>> rewards() { return service.rewards(); }

    @PostMapping("/lineup")
    public OceanDto lineup(@RequestParam(defaultValue = "false") boolean boss, @RequestBody Lineup lineup) { return service.saveLineup(boss, lineup); }

    @PostMapping("/fight")
    public FightDto fight(@RequestParam int module, @RequestParam int road, @RequestParam int level) { return service.fight(module, road, level); }

    @PostMapping("/fight-boss")
    public FightDto fightBoss(@RequestParam int module, @RequestParam(required = false) List<Integer> buffs) { return service.fightBoss(module, buffs == null ? List.of() : buffs); }
}
