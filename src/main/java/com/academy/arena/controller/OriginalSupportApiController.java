package com.academy.arena.controller;

import com.academy.arena.dto.OriginalSupportDtos.ActionResultDto;
import com.academy.arena.dto.OriginalSupportDtos.OverviewDto;
import com.academy.arena.service.OriginalSupportService;
import org.springframework.web.bind.annotation.*;

/** G5 — API Hệ thống Tiếp Ứng gốc (hearten_pb / UISupport). */
@RestController
@RequestMapping("/api/original/support")
public class OriginalSupportApiController {

    private final OriginalSupportService support;

    public OriginalSupportApiController(OriginalSupportService support) {
        this.support = support;
    }

    @GetMapping
    public OverviewDto overview() {
        return support.overview();
    }

    @PostMapping("/free-date")
    public ActionResultDto freeDate(@RequestParam(defaultValue = "false") boolean oneKey) {
        return support.freeDate(oneKey);
    }

    @PostMapping("/{heartenId}/unlock")
    public ActionResultDto unlock(@PathVariable int heartenId) {
        return support.unlockHearten(heartenId);
    }

    @PostMapping("/unlock-all")
    public ActionResultDto unlockAll() {
        return support.unlockAllHeartens();
    }

    @PostMapping("/{heartenId}/date")
    public ActionResultDto date(@PathVariable int heartenId, @RequestParam(defaultValue = "false") boolean auto) {
        return support.dateHearten(heartenId, auto);
    }

    @PostMapping("/{heartenId}/gift")
    public ActionResultDto gift(@PathVariable int heartenId, @RequestParam(defaultValue = "1") int count) {
        return support.giftHearten(heartenId, count);
    }

    @PostMapping("/{heartenId}/skill-up")
    public ActionResultDto skillUp(@PathVariable int heartenId) {
        return support.skillUp(heartenId);
    }

    @PostMapping("/{heartenId}/skill-reset")
    public ActionResultDto skillReset(@PathVariable int heartenId) {
        return support.resetSkill(heartenId);
    }

    @PostMapping("/{heartenId}/refine")
    public ActionResultDto refine(@PathVariable int heartenId) {
        return support.refineHearten(heartenId);
    }

    @PostMapping("/equips/{pos}/upgrade")
    public ActionResultDto upgradeEquip(@PathVariable int pos) {
        return support.upgradeEquip(pos);
    }

    @PostMapping("/equips/daily-reward")
    public ActionResultDto claimDailyBox() {
        return support.claimDailyBox();
    }

    @PostMapping("/deploy/{heartenId}")
    public ActionResultDto deploy(@PathVariable int heartenId) {
        return support.deployHearten(heartenId);
    }
}
