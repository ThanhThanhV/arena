package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/** Read-only access to original APK star, level, breakthrough and attribute tables. */
@RestController
@RequestMapping("/api/original-hero-progression")
public class OriginalHeroProgressionApiController {

    private final OriginalHeroProgressionCatalog catalog;

    public OriginalHeroProgressionApiController(OriginalHeroProgressionCatalog catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/heroes/{originalHeroId}")
    public JsonNode getHeroProgression(@PathVariable long originalHeroId) {
        try {
            return catalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy tiến trình gốc của tướng ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/heroes/{originalHeroId}/star-progression/{starLevel}")
    public OriginalHeroStarProgression getStarProgression(
            @PathVariable long originalHeroId,
            @PathVariable int starLevel) {
        try {
            return catalog.getStarProgression(originalHeroId, starLevel);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy tiến trình sao " + starLevel + " của tướng ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/heroes/{originalHeroId}/breakthroughs/{breakLevel}")
    public OriginalHeroBreakthrough getBreakthrough(
            @PathVariable long originalHeroId,
            @PathVariable int breakLevel) {
        try {
            return catalog.getBreakthrough(originalHeroId, breakLevel);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy đột phá cấp " + breakLevel + " của tướng ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/heroes/{originalHeroId}/star-models/{star}")
    public OriginalHeroStarModel getStarModel(
            @PathVariable long originalHeroId,
            @PathVariable int star) {
        try {
            return catalog.getStarModel(originalHeroId, star);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy bậc sao " + star + " của tướng ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/tables")
    public JsonNode getSharedTables() {
        return catalog.getSharedTables();
    }
}
