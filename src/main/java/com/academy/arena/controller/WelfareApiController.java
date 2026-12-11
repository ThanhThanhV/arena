package com.academy.arena.controller;

import com.academy.arena.dto.GiftcodeRedeemRequest;
import com.academy.arena.dto.WelfareClaimResultDto;
import com.academy.arena.dto.WelfareOverviewDto;
import com.academy.arena.service.WelfareService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/welfare")
public class WelfareApiController {

    private final WelfareService welfareService;

    public WelfareApiController(WelfareService welfareService) {
        this.welfareService = welfareService;
    }

    @GetMapping("/overview")
    public WelfareOverviewDto getOverview() {
        return welfareService.getOverview();
    }

    @PostMapping("/check-in")
    public WelfareClaimResultDto checkIn() {
        return welfareService.checkInNewbieDay();
    }

    @PostMapping("/vip/claim/{vipLevel}")
    public WelfareClaimResultDto claimVipGift(@PathVariable int vipLevel) {
        return welfareService.claimVipGift(vipLevel);
    }

    @PostMapping("/giftcode/redeem")
    public WelfareClaimResultDto redeemGiftcode(@RequestBody GiftcodeRedeemRequest req) {
        if (req == null) {
            throw new IllegalArgumentException("Vui lòng nhập mã Giftcode.");
        }
        return welfareService.redeemGiftcode(req.code());
    }
}
