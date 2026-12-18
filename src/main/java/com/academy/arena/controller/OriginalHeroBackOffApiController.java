package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroBackOffDtos.BackOffActionResultDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.BackOffStateDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ConvertRequestDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ReturnPreviewDto;
import com.academy.arena.service.OriginalHeroBackOffService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** API Cổng Xuyên Không (UIBackOff.lua): Giải Ước Anh Hùng (7★..9★), Đổi Khế Ước (10★+), Giải Ước Cao Cấp (10★+ → 9★). */
@RestController
@RequestMapping("/api/original-heroes/backoff")
public class OriginalHeroBackOffApiController {

    private final OriginalHeroBackOffService service;

    public OriginalHeroBackOffApiController(OriginalHeroBackOffService service) {
        this.service = service;
    }

    @GetMapping("/state")
    public BackOffStateDto state() {
        return service.getState();
    }

    @PostMapping("/buy-stone")
    public BackOffStateDto buyStone(
            @RequestParam int itemId,
            @RequestParam(defaultValue = "10") int count) {
        return service.buyStone(itemId, count);
    }

    @GetMapping("/return-preview/{instanceId}")
    public ReturnPreviewDto previewReturn(@PathVariable long instanceId) {
        return service.previewReturn(instanceId);
    }

    @PostMapping("/return/{instanceId}")
    public BackOffActionResultDto executeReturn(@PathVariable long instanceId) {
        return service.executeReturn(instanceId);
    }

    @PostMapping("/convert")
    public BackOffActionResultDto convert(@RequestBody(required = false) ConvertRequestDto body) {
        if (body == null) {
            throw new IllegalArgumentException("Thiếu dữ liệu Đổi Khế Ước.");
        }
        List<Long> costs = body.costInstanceIds() == null ? List.of() : body.costInstanceIds();
        return service.convertHero(body.sourceInstanceId(), costs);
    }
}
