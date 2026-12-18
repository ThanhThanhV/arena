package com.academy.arena.controller;

import com.academy.arena.dto.OriginalFavorDtos.*;
import com.academy.arena.service.OriginalFavorService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** API Hảo Cảm Anh Hùng gốc (G11 — favour_pb). */
@RestController
@RequestMapping("/api/original/favor")
public class OriginalFavorApiController {

    private final OriginalFavorService service;

    public OriginalFavorApiController(OriginalFavorService service) {
        this.service = service;
    }

    @GetMapping
    public FavorOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/{originalHeroId}/gift")
    public FavorActionResultDto giveGift(
            @PathVariable long originalHeroId,
            @RequestBody GiveGiftRequest req) {
        return service.giveGift(
                originalHeroId,
                req != null ? req.itemId() : 1201,
                req != null ? req.count() : 1,
                req != null && req.buyIfMissing()
        );
    }

    @PostMapping("/{originalHeroId}/claim-milestone/{level}")
    public FavorActionResultDto claimMilestone(
            @PathVariable long originalHeroId,
            @PathVariable int level) {
        return service.claimMilestone(originalHeroId, level);
    }

    @PostMapping("/buy-gift")
    public FavorActionResultDto buyGift(
            @RequestParam int itemId,
            @RequestParam(defaultValue = "1") int count) {
        return service.buyGift(itemId, count);
    }
}
