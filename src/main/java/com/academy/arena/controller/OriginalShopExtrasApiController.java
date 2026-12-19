package com.academy.arena.controller;

import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineClaimResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OriginalShopViewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.ShopActionResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.SigninClaimResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.SigninOverviewDto;
import com.academy.arena.service.OriginalShopExtrasService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** GĐ 6.0f — API Cửa hàng gốc (TAB_Shop/Goods), Mua Vàng (TAB_Gold) & Quà Online (TAB_HangupTime). */
@RestController
@RequestMapping("/api/original")
public class OriginalShopExtrasApiController {

    private final OriginalShopExtrasService service;

    public OriginalShopExtrasApiController(OriginalShopExtrasService service) {
        this.service = service;
    }

    @GetMapping("/shop/{shopId}")
    public OriginalShopViewDto getShop(@PathVariable int shopId) {
        return service.getShop(shopId);
    }

    @PostMapping("/shop/{shopId}/refresh")
    public OriginalShopViewDto refreshShop(@PathVariable int shopId) {
        return service.refreshShop(shopId);
    }

    @PostMapping("/shop/{shopId}/buy/{goodsId}")
    public ShopActionResultDto buyGoods(@PathVariable int shopId,
                                        @PathVariable int goodsId,
                                        @RequestParam(defaultValue = "1") int count) {
        return service.buyGoods(shopId, goodsId, count);
    }

    @GetMapping("/gold")
    public GoldBuyOverviewDto getGoldBuy() {
        return service.getGoldBuyOverview();
    }

    @PostMapping("/gold/buy/{tierId}")
    public GoldBuyResultDto buyGold(@PathVariable int tierId) {
        return service.buyGold(tierId);
    }

    @GetMapping("/online")
    public OnlineOverviewDto getOnline() {
        return service.getOnlineOverview();
    }

    @PostMapping("/online/{id}/claim")
    public OnlineClaimResultDto claimOnline(@PathVariable int id) {
        return service.claimOnlineReward(id);
    }

    @GetMapping("/signin")
    public SigninOverviewDto getSignin() {
        return service.getSigninOverview();
    }

    @PostMapping("/signin/claim")
    public SigninClaimResultDto claimSigninToday() {
        return service.claimSigninToday();
    }

    @PostMapping("/signin/sum/{day}/claim")
    public SigninClaimResultDto claimSigninSum(@PathVariable int day) {
        return service.claimSigninSumMilestone(day);
    }
}
