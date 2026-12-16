package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationStatusDto;
import com.academy.arena.service.OriginalHeroLiberationService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 3.9 — API Giải Phóng tướng 13★+ (TAB_HeroLiberation_1.lua). */
@RestController
@RequestMapping("/api/original-heroes/liberation")
public class OriginalHeroLiberationApiController {

    private final OriginalHeroLiberationService service;

    public OriginalHeroLiberationApiController(OriginalHeroLiberationService service) {
        this.service = service;
    }

    @GetMapping("/{instanceId}")
    public LiberationStatusDto getStatus(@PathVariable long instanceId) {
        return service.getStatus(instanceId);
    }

    @PostMapping("/{instanceId}/light-fire/{step}")
    public LiberationStatusDto lightFire(@PathVariable long instanceId, @PathVariable int step) {
        return service.lightFire(instanceId, step);
    }

    @PostMapping("/{instanceId}/breakthrough")
    public LiberationStatusDto breakthrough(@PathVariable long instanceId) {
        return service.breakthrough(instanceId);
    }
}
