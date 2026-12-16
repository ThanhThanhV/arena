package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original-heroes/summon")
public class OriginalHeroSummonApiController {

    private final OriginalHeroSummonCatalog summonCatalog;

    public OriginalHeroSummonApiController(OriginalHeroSummonCatalog summonCatalog) {
        this.summonCatalog = summonCatalog;
    }

    /** Source-only banner, cost, weighted pool and pity data; does not execute a summon. */
    @GetMapping("/catalog")
    public JsonNode getCatalog() {
        return summonCatalog.getSourceData();
    }
}
