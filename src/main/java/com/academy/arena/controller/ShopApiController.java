package com.academy.arena.controller;

import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.dto.ShopStateDto;
import com.academy.arena.service.ShopService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/shop")
public class ShopApiController {

    private final ShopService shopService;

    public ShopApiController(ShopService shopService) {
        this.shopService = shopService;
    }

    @GetMapping
    public ShopStateDto getShop() {
        return shopService.getShopState();
    }

    @PostMapping("/buy/{offerCode}")
    public ShopBuyResultDto buyOffer(@PathVariable String offerCode) {
        return shopService.buyOffer(offerCode);
    }

    @PostMapping("/refresh")
    public ShopStateDto refreshShop() {
        return shopService.refreshShop();
    }
}
