package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroRuntimeProfile;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.service.OriginalHeroAcquisitionService;
import com.academy.arena.service.OriginalHeroCollectionService;
import com.academy.arena.service.OriginalHeroRuntimeProfileService;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/** API for the canonical APK roster and player-owned original hero instances. */
@RestController
@RequestMapping("/api/original-heroes")
public class OriginalHeroApiController {

    private final OriginalHeroCatalog catalog;
    private final OriginalHeroCollectionService collectionService;
    private final OriginalHeroRuntimeProfileService runtimeProfileService;
    private final OriginalHeroAcquisitionService acquisitionService;
    private final OriginalHeroSourceCatalog sourceCatalog;

    public OriginalHeroApiController(OriginalHeroCatalog catalog,
                                     OriginalHeroCollectionService collectionService,
                                     OriginalHeroRuntimeProfileService runtimeProfileService,
                                     OriginalHeroAcquisitionService acquisitionService,
                                     OriginalHeroSourceCatalog sourceCatalog) {
        this.catalog = catalog;
        this.collectionService = collectionService;
        this.runtimeProfileService = runtimeProfileService;
        this.acquisitionService = acquisitionService;
        this.sourceCatalog = sourceCatalog;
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

    @GetMapping("/collection")
    public OriginalHeroCollectionService.CollectionDto getCollection() {
        return collectionService.getCollection();
    }

    @GetMapping("/runtime-profiles")
    public List<OriginalHeroRuntimeProfile> getRuntimeProfiles() {
        return runtimeProfileService.getAll();
    }

    /** Only the fixed first-summon reward proven by the APK tutorial table is granted here. */
    @PostMapping("/tutorial-first-summon")
    public OriginalHeroAcquisitionService.TutorialRewardDto grantTutorialFirstSummon() {
        return acquisitionService.grantTutorialFirstSummon();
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

    /** Raw TAB_Hero/TAB_Skill source rows for exact original skill reconstruction. */
    @GetMapping("/{originalHeroId}/source-data")
    public JsonNode getSourceData(@PathVariable long originalHeroId) {
        try {
            return sourceCatalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy dữ liệu nguồn tướng ID " + originalHeroId, ex);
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

    public record OriginalHeroRosterDto(int schemaVersion, int heroCount, List<JsonNode> heroes) { }
}
