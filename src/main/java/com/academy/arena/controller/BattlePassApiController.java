package com.academy.arena.controller;

import com.academy.arena.dto.BattlePassDtos.BattlePassDto;
import com.academy.arena.dto.BattlePassDtos.PassClaimResultDto;
import com.academy.arena.service.BattlePassService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** BL-64: Chiến Lệnh. */
@RestController
@RequestMapping("/api/battle-pass")
public class BattlePassApiController {

    private final BattlePassService pass;

    public BattlePassApiController(BattlePassService pass) {
        this.pass = pass;
    }

    @GetMapping
    public BattlePassDto get() {
        return pass.getPass();
    }

    @PostMapping("/claim/{level}")
    public PassClaimResultDto claim(@PathVariable int level, @RequestParam(defaultValue = "false") boolean premium) {
        return pass.claim(level, premium);
    }

    @PostMapping("/claim-all")
    public PassClaimResultDto claimAll() {
        return pass.claimAll();
    }

    @PostMapping("/unlock-premium")
    public PassClaimResultDto unlockPremium() {
        return pass.unlockPremium();
    }

    @PostMapping("/buy-level")
    public PassClaimResultDto buyLevel() {
        return pass.buyLevel();
    }
}
