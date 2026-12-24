package com.academy.arena.controller;

import com.academy.arena.service.OriginalTempleService;
import com.academy.arena.service.OriginalTempleService.BattleDto;
import com.academy.arena.service.OriginalTempleService.BossDto;
import com.academy.arena.service.OriginalTempleService.TempleDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Thánh Điện Dũng Sĩ (temple_pb). */
@RestController
@RequestMapping("/api/original/temple")
public class OriginalTempleApiController {

    private final OriginalTempleService service;

    public OriginalTempleApiController(OriginalTempleService service) { this.service = service; }

    @GetMapping
    public TempleDto overview() { return service.overview(); }

    @GetMapping("/{pos}")
    public BossDto boss(@PathVariable int pos) { return service.boss(pos); }

    @PostMapping("/{pos}/challenge")
    public BattleDto challenge(@PathVariable int pos, @RequestParam int evolve) { return service.challenge(pos, evolve); }
}
