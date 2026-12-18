package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroSoulDtos.OpenSoulRequest;
import com.academy.arena.dto.OriginalHeroSoulDtos.PositionRequest;
import com.academy.arena.dto.OriginalHeroSoulDtos.SoulOverviewDto;
import com.academy.arena.service.OriginalHeroSoulService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** A13 — API Phụ Linh / Đúc Hồn gốc (UIEquipSoul, MSG_HERO_OPEN_SOUL / UPLEVEL_SOUL / RESET_SOUL). */
@RestController
@RequestMapping("/api/original-heroes/soul")
public class OriginalHeroSoulApiController {

    private final OriginalHeroSoulService soulService;

    public OriginalHeroSoulApiController(OriginalHeroSoulService soulService) {
        this.soulService = soulService;
    }

    @GetMapping("/{instanceId}")
    public SoulOverviewDto getOverview(@PathVariable long instanceId) {
        return soulService.getOverview(instanceId);
    }

    @PostMapping("/{instanceId}/open")
    public SoulOverviewDto openHole(@PathVariable long instanceId, @RequestBody OpenSoulRequest req) {
        if (req == null) throw new IllegalArgumentException("Thiếu dữ liệu mở Phụ Linh.");
        return soulService.openHole(instanceId, req.position(), req.fodderHeroId(), req.fodderItemId());
    }

    @PostMapping("/{instanceId}/upgrade")
    public SoulOverviewDto upgradeHole(@PathVariable long instanceId, @RequestBody PositionRequest req) {
        if (req == null) throw new IllegalArgumentException("Thiếu vị trí Phụ Linh.");
        return soulService.upgradeHole(instanceId, req.position());
    }

    @PostMapping("/{instanceId}/recast")
    public SoulOverviewDto recastHole(@PathVariable long instanceId, @RequestBody PositionRequest req) {
        if (req == null) throw new IllegalArgumentException("Thiếu vị trí Trùng phụ.");
        return soulService.recastHole(instanceId, req.position());
    }
}
