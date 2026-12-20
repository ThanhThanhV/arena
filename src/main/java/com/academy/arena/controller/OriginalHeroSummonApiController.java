package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonResultDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonStateDto;
import com.academy.arena.service.OriginalHeroSummonService;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original-heroes/summon")
public class OriginalHeroSummonApiController {

    private final OriginalHeroSummonCatalog summonCatalog;
    private final OriginalHeroSummonService summonService;

    public OriginalHeroSummonApiController(
            OriginalHeroSummonCatalog summonCatalog,
            OriginalHeroSummonService summonService) {
        this.summonCatalog = summonCatalog;
        this.summonService = summonService;
    }

    /** Source-only banner, cost, weighted pool and pity data. */
    @GetMapping("/catalog")
    public JsonNode getCatalog() {
        return summonCatalog.getSourceData();
    }

    /** Current player summon balances, free pulls, pity counters and lucky chest progress. */
    @GetMapping("/state")
    public OriginalSummonStateDto getState() {
        return summonService.getState();
    }

    /** Execute a source-backed x1 or x10 summon creating canonical OriginalHeroInstance rows. */
    @PostMapping("/pull")
    public OriginalSummonResultDto pull(
            @RequestParam(defaultValue = "PREMIUM") SummonBanner banner,
            @RequestParam(defaultValue = "1") int count,
            @RequestParam(defaultValue = "HERO") String storage) {
        return summonService.summon(banner, count,
                com.academy.arena.service.OriginalSummonStorageService.isShardMode(storage));
    }

    /** Redeem 1000 summon points for a guaranteed 5-star hero from DropID 2053. */
    @PostMapping("/lucky-redeem")
    public OriginalSummonResultDto redeemLucky(@RequestParam(defaultValue = "HERO") String storage) {
        return summonService.redeemLuckyBox(com.academy.arena.service.OriginalSummonStorageService.isShardMode(storage));
    }
}
