package com.academy.arena.controller;

import com.academy.arena.dto.SpecialShopDtos.SpecialShopBuyRequest;
import com.academy.arena.dto.SpecialShopDtos.SpecialShopBuyResultDto;
import com.academy.arena.dto.SpecialShopDtos.SpecialShopOverviewDto;
import com.academy.arena.service.SpecialShopService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** API Shop Đặc Biệt trên Topmenu Thành Chính. */
@RestController
@RequestMapping("/api/original/special-shop")
public class SpecialShopApiController {

    private final SpecialShopService service;

    public SpecialShopApiController(SpecialShopService service) {
        this.service = service;
    }

    @GetMapping
    public SpecialShopOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/buy")
    public SpecialShopBuyResultDto buy(@RequestBody SpecialShopBuyRequest request) {
        return service.buy(request);
    }
}
