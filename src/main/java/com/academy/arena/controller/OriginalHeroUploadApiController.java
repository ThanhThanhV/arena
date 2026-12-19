package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroUploadDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.OverviewDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.RebornRequestDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.UploadRequestDto;
import com.academy.arena.service.OriginalHeroUploadService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API Điện Anh Linh ({@code UIHeroUpload} — {@code TAB_HeroSoul} & {@code TAB_HeroSoulReward}). */
@RestController
@RequestMapping("/api/original/hero-upload")
public class OriginalHeroUploadApiController {

    private final OriginalHeroUploadService service;

    public OriginalHeroUploadApiController(OriginalHeroUploadService service) {
        this.service = service;
    }

    @GetMapping
    public OverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/upload")
    public ActionResultDto upload(@RequestBody(required = false) UploadRequestDto body) {
        return service.uploadHeroes(body == null ? null : body.instanceIds());
    }

    @PostMapping("/reborn/{index}")
    public ActionResultDto reborn(
            @PathVariable int index,
            @RequestBody(required = false) RebornRequestDto body) {
        if (body == null) {
            return service.rebornHero(index);
        }
        return service.rebornHero(index, body.useSameRaceDoll(), body.fodderHeroInstanceId());
    }

    @PostMapping("/daily-gift")
    public ActionResultDto dailyGift() {
        return service.claimDailyGift();
    }

    @PostMapping("/achievement/{tierId}")
    public ActionResultDto achievement(@PathVariable int tierId) {
        return service.claimAchievement(tierId);
    }
}
