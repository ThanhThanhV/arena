package com.academy.arena.controller;

import com.academy.arena.dto.OriginalVipDtos.VipClaimResultDto;
import com.academy.arena.dto.OriginalVipDtos.VipOverviewDto;
import com.academy.arena.service.OriginalVipService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** C4 — API Quà VIP & Đặc quyền VIP gốc (TAB_VipPrivilege / TAB_Vip / TAB_VipShow / recharge_pb). */
@RestController
@RequestMapping("/api/original/vip")
public class OriginalVipApiController {

    private final OriginalVipService service;

    public OriginalVipApiController(OriginalVipService service) {
        this.service = service;
    }

    @GetMapping
    public VipOverviewDto overview() {
        return service.getOverview();
    }

    @PostMapping("/claim/{vipLevel}")
    public VipClaimResultDto claimGift(@PathVariable int vipLevel) {
        return service.claimVipGift(vipLevel);
    }
}
