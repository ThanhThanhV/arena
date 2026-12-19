package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationStatusDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarActionResultDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarStatusDto;
import com.academy.arena.dto.OriginalHeroLiberationDtos.NextStarStepRequest;
import com.academy.arena.service.OriginalHeroLiberationService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 3.9 & E1 — API Giải Phóng tướng 13★ → 23★ (TAB_ElevateStar + UIMyHeroNextRasie/UIMyHeroNextUp). */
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

    // E1: Giải Phóng chuẩn APK 13★ → 23★ theo TAB_ElevateStar
    @GetMapping("/{instanceId}/next")
    public NextStarStatusDto getNextStarStatus(@PathVariable long instanceId) {
        return service.getNextStarStatus(instanceId);
    }

    @PostMapping("/{instanceId}/next/step")
    public NextStarActionResultDto advanceNextStarStep(
            @PathVariable long instanceId,
            @RequestBody(required = false) NextStarStepRequest body
    ) {
        return service.advanceNextStarStep(
                instanceId,
                body != null ? body.fodderIds() : null,
                body != null ? body.fodderItemIds() : null
        );
    }

    @PostMapping("/{instanceId}/next/breakthrough")
    public NextStarActionResultDto breakthroughNextStar(@PathVariable long instanceId) {
        return service.breakthroughNextStar(instanceId);
    }

    /** F12 — MSGID_HERO_STAR_SHAPE_REQ: chọn / chuyển đổi Tư Thế Giải Phóng (Vạn Giải / Quy Nhận / Thể Hoàn Hảo). */
    @PostMapping("/{instanceId}/next/shape")
    public NextStarStatusDto selectNextStarShape(
            @PathVariable long instanceId,
            @RequestParam int shapeId
    ) {
        return service.selectNextStarShape(instanceId, shapeId);
    }
}
