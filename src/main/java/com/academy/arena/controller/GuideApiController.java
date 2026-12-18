package com.academy.arena.controller;

import com.academy.arena.service.GuideService;
import com.academy.arena.service.GuideService.GuideStateDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * REST API cho hệ thống hướng dẫn người chơi theo từng chức năng (1 lần duy nhất mỗi chức năng).
 * Hỗ trợ cấu hình server (`academy.guide.enabled`) và bật/tắt hoặc xem lại từ đầu theo từng người chơi.
 */
@RestController
@RequestMapping("/api/guide")
public class GuideApiController {

    private final GuideService guideService;

    public GuideApiController(GuideService guideService) {
        this.guideService = guideService;
    }

    public record GuideEnabledRequest(Boolean enabled) { }

    @GetMapping
    public GuideStateDto state() {
        return guideService.getState();
    }

    @PutMapping("/enabled")
    public GuideStateDto setEnabled(@RequestBody GuideEnabledRequest request) {
        if (request == null || request.enabled() == null) {
            throw new IllegalArgumentException("Thiếu trạng thái bật/tắt hướng dẫn.");
        }
        return guideService.setPlayerEnabled(request.enabled());
    }

    @PostMapping("/complete/{featureKey}")
    public GuideStateDto markCompleted(@PathVariable String featureKey) {
        return guideService.markCompleted(featureKey);
    }

    @PostMapping("/reset")
    public GuideStateDto reset() {
        return guideService.resetCompleted();
    }
}
