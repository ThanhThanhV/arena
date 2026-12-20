package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonResultDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonStateDto;
import com.academy.arena.service.OriginalHeroFactionSummonService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** API Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ canonical (97 tướng gốc). */
@RestController
@RequestMapping("/api/original-heroes/faction-summon")
public class OriginalHeroFactionSummonApiController {

    private final OriginalHeroFactionSummonService service;

    public OriginalHeroFactionSummonApiController(OriginalHeroFactionSummonService service) {
        this.service = service;
    }

    @GetMapping
    public OriginalFactionSummonStateDto state() {
        return service.getState();
    }

    @PostMapping("/pull")
    public OriginalFactionSummonResultDto pull(
            @RequestParam(defaultValue = "1") int crystalId,
            @RequestParam(defaultValue = "1") int count,
            @RequestParam(defaultValue = "HERO") String storage) {
        return service.summon(crystalId, count,
                com.academy.arena.service.OriginalSummonStorageService.isShardMode(storage));
    }

    @PostMapping("/transmute/{instanceId}")
    public OriginalFactionSummonResultDto transmute(@PathVariable long instanceId) {
        return service.transmute(instanceId);
    }

    @PostMapping("/transmute/{instanceId}/roll")
    public OriginalFactionSummonResultDto rollTransmute(@PathVariable long instanceId) {
        return service.rollTransmute(instanceId);
    }

    @PostMapping("/transmute/save")
    public OriginalFactionSummonResultDto saveTransmute() {
        return service.saveTransmute();
    }

    @PostMapping("/transmute/cancel")
    public OriginalFactionSummonResultDto cancelTransmute() {
        return service.cancelTransmute();
    }

    @PostMapping("/unload/{instanceId}")
    public OriginalFactionSummonResultDto unloadFromFormation(@PathVariable long instanceId) {
        return service.unloadHeroForTransmute(instanceId);
    }

    @PostMapping("/card-summon")
    public OriginalFactionSummonResultDto cardSummon(@RequestParam(defaultValue = "1") int cardId,
                                                     @RequestParam(defaultValue = "HERO") String storage) {
        return service.cardSummon(cardId, com.academy.arena.service.OriginalSummonStorageService.isShardMode(storage));
    }

    @PostMapping("/shop/{originalHeroId}")
    public OriginalFactionSummonResultDto buyShop(
            @PathVariable long originalHeroId,
            @RequestParam(defaultValue = "1") int count) {
        return service.buyShopHero(originalHeroId, count);
    }
}
