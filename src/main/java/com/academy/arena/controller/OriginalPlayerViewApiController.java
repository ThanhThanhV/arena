package com.academy.arena.controller;

import com.academy.arena.dto.OriginalPlayerViewDtos.HeroViewDto;
import com.academy.arena.dto.OriginalPlayerViewDtos.PlayerViewDto;
import com.academy.arena.service.OriginalPlayerViewService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/** Xem người chơi khác (MSG_PLAYER_LOOK_EX_REQ → UIChatAdd). */
@RestController
public class OriginalPlayerViewApiController {

    private final OriginalPlayerViewService service;

    public OriginalPlayerViewApiController(OriginalPlayerViewService service) {
        this.service = service;
    }

    @GetMapping("/api/original/players/{playerId}/view")
    public PlayerViewDto view(@PathVariable Long playerId) {
        return service.view(playerId);
    }

    /** Chi tiết một tướng trong đội hình của người chơi khác (MSG_PLAYER_LOOK_HERO_REQ → UISpaceHeroMessage). */
    @GetMapping("/api/original/players/{playerId}/heroes/{heroInstanceId}")
    public HeroViewDto hero(@PathVariable Long playerId, @PathVariable Long heroInstanceId) {
        return service.hero(playerId, heroInstanceId);
    }
}
