package com.academy.arena.controller;

import com.academy.arena.dto.OriginalBagDtos.BagActionResultDto;
import com.academy.arena.dto.OriginalBagDtos.BagOverviewDto;
import com.academy.arena.service.OriginalBagService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 6.0d — API Túi Đồ Gốc (`item_pb`: xem túi, mở rương/hộp tự chọn, ghép mảnh anh hùng, bán). */
@RestController
@RequestMapping("/api/original/bag")
public class OriginalBagApiController {

    private final OriginalBagService service;

    public OriginalBagApiController(OriginalBagService service) {
        this.service = service;
    }

    @GetMapping
    public BagOverviewDto getBag() {
        return service.getBag();
    }

    @PostMapping("/{itemId}/use")
    public BagActionResultDto useItem(
            @PathVariable int itemId,
            @RequestParam(defaultValue = "1") int count,
            @RequestParam(required = false) Integer choiceIndex) {
        return service.useItem(itemId, count, choiceIndex);
    }

    @PostMapping("/{itemId}/compose")
    public BagActionResultDto composeShard(
            @PathVariable int itemId,
            @RequestParam(defaultValue = "1") int times) {
        return service.composeShard(itemId, times);
    }

    @PostMapping("/{itemId}/sell")
    public BagActionResultDto sellItem(
            @PathVariable int itemId,
            @RequestParam(defaultValue = "1") int count) {
        return service.sellItem(itemId, count);
    }
}
