package com.academy.arena.controller;

import com.academy.arena.service.OriginalRebornService;
import com.academy.arena.service.OriginalRebornService.FightDto;
import com.academy.arena.service.OriginalRebornService.RankDto;
import com.academy.arena.service.OriginalRebornService.RebornDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Edo Tensei (rebornboss_pb). */
@RestController
@RequestMapping("/api/original/reborn")
public class OriginalRebornApiController {

    private final OriginalRebornService service;

    public OriginalRebornApiController(OriginalRebornService service) { this.service = service; }

    @GetMapping
    public RebornDto overview() { return service.overview(); }

    @GetMapping("/rank")
    public RankDto rank(@RequestParam int slot) { return service.rank(slot); }

    @PostMapping("/fight")
    public FightDto fight(@RequestParam int slot) { return service.fight(slot); }
}
