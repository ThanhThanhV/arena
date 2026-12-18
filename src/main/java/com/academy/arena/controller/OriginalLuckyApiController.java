package com.academy.arena.controller;

import com.academy.arena.dto.OriginalLuckyDtos.ClaimMilestoneResultDto;
import com.academy.arena.dto.OriginalLuckyDtos.LuckyOverviewDto;
import com.academy.arena.dto.OriginalLuckyDtos.SpinResultDto;
import com.academy.arena.service.OriginalLuckyService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** C7 — API Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox). */
@RestController
@RequestMapping("/api/original/lucky")
public class OriginalLuckyApiController {

    private final OriginalLuckyService service;

    public OriginalLuckyApiController(OriginalLuckyService service) {
        this.service = service;
    }

    @GetMapping
    public LuckyOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/spin")
    public SpinResultDto spin(@RequestParam(defaultValue = "1") int type,
                              @RequestParam(defaultValue = "false") boolean multi) {
        return service.spin(type, multi);
    }

    @PostMapping("/refresh")
    public LuckyOverviewDto refresh(@RequestParam(defaultValue = "1") int type) {
        return service.refresh(type);
    }

    @PostMapping("/milestone/{index}/claim")
    public ClaimMilestoneResultDto claimMilestone(@PathVariable int index,
                                                  @RequestParam(defaultValue = "1") int type) {
        return service.claimMilestone(type, index);
    }
}
