package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/** Read-only access to raw, source-backed hero stats and skill progression tables. */
@RestController
@RequestMapping("/api/original-heroes")
public class OriginalHeroSourceApiController {

    private final OriginalHeroSourceCatalog catalog;

    public OriginalHeroSourceApiController(OriginalHeroSourceCatalog catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/{originalHeroId}/source-data")
    public JsonNode getSourceData(@PathVariable long originalHeroId) {
        try {
            return catalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy dữ liệu gốc của tướng ID " + originalHeroId, ex);
        }
    }
}
