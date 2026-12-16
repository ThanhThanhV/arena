package com.academy.arena.controller;

import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.service.ResonanceService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 6.1 — API Tháp Cộng Hưởng (UIResonance). */
@RestController
@RequestMapping("/api/resonance")
public class ResonanceApiController {

    private final ResonanceService service;

    public ResonanceApiController(ResonanceService service) {
        this.service = service;
    }

    @GetMapping
    public ResonanceOverviewDto getOverview() {
        return service.getOverview();
    }

    @PostMapping("/slots/{slotIndex}/assign")
    public ResonanceOverviewDto assign(@PathVariable int slotIndex, @RequestParam long instanceId) {
        return service.assignSlot(slotIndex, instanceId);
    }

    @DeleteMapping("/slots/{slotIndex}")
    public ResonanceOverviewDto remove(@PathVariable int slotIndex) {
        return service.removeSlot(slotIndex);
    }

    @PostMapping("/slots/unlock")
    public ResonanceOverviewDto unlockSlot() {
        return service.unlockNextSlot();
    }
}
