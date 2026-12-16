package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.service.OriginalHeroCollectionService;
import com.academy.arena.service.OriginalHeroRuntimeProfileService;
import com.academy.arena.domain.catalog.OriginalHeroRuntimeProfile;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/**
 * Read-only API for the canonical APK roster.
 *
 * This endpoint intentionally serves source-backed identity/model/skill metadata
 * without translating it into the retired prototype HeroTemplate model.
 */
@RestController
@RequestMapping("/api/original-heroes")
public class OriginalHeroApiController {

    private final OriginalHeroCatalog catalog;
    private final OriginalHeroCollectionService collectionService;
    private final OriginalHeroRuntimeProfileService runtimeProfileService;
    private final OriginalHeroAcquisitionCatalog acquisitionCatalog;

    public OriginalHeroApiController(OriginalHeroCatalog catalog,
                                     OriginalHeroCollectionService collectionService,
                                     OriginalHeroRuntimeProfileService runtimeProfileService,
                                     OriginalHeroAcquisitionCatalog acquisitionCatalog) {
        this.catalog = catalog;
        this.collectionService = collectionService;
        this.runtimeProfileService = runtimeProfileService;
        this.acquisitionCatalog = acquisitionCatalog;
    }

    @GetMapping
    public OriginalHeroRosterDto getRoster(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) Integer race,
            @RequestParam(required = false) Integer type,
            @RequestParam(required = false) Integer quality) {
        List<JsonNode> heroes = catalog.searchHeroes(query, race, type, quality);
        return new OriginalHeroRosterDto(1, heroes.size(), heroes);
    }

    /** Full canonical roster annotated with actual original-ID ownership, never prototype-code aliases. */
    @GetMapping("/collection")
    public OriginalHeroCollectionService.CollectionDto getCollection() {
        return collectionService.getCollection();
    }

    @GetMapping("/runtime-profiles")
    public List<OriginalHeroRuntimeProfile> getRuntimeProfiles() {
        return runtimeProfileService.getAll();
    }

    @GetMapping("/tutorial-first-summon")
    public OriginalHeroAcquisitionCatalog.TutorialFirstSummon getTutorialFirstSummon() {
        return acquisitionCatalog.getTutorialFirstSummon();
    }

    @GetMapping("/{originalHeroId}/runtime-profile")
    public OriginalHeroRuntimeProfile getRuntimeProfile(@PathVariable long originalHeroId) {
        try {
            return runtimeProfileService.get(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy tướng gốc ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/{originalHeroId}")
    public JsonNode getHero(@PathVariable long originalHeroId) {
        try {
            return catalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy tướng gốc ID " + originalHeroId, ex);
        }
    }

    public record OriginalHeroRosterDto(
            int schemaVersion,
            int heroCount,
            List<JsonNode> heroes
    ) {
    }
}
