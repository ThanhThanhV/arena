package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/original-heroes/acquisition")
public class OriginalHeroAcquisitionApiController {

    private final OriginalHeroAcquisitionCatalog acquisitionCatalog;

    public OriginalHeroAcquisitionApiController(OriginalHeroAcquisitionCatalog acquisitionCatalog) {
        this.acquisitionCatalog = acquisitionCatalog;
    }

    /** Returns APK-backed acquisition/exchange routes and playable-roster coverage. */
    @GetMapping("/catalog")
    public JsonNode getCatalog() {
        return acquisitionCatalog.getSourceData();
    }
}
