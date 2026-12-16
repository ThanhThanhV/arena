package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroRuntimeProfile;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.service.OriginalHeroAcquisitionService;
import com.academy.arena.service.OriginalHeroCombatProfileService;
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
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final OriginalHeroCollectionService collectionService;
    private final OriginalHeroRuntimeProfileService runtimeProfileService;
    private final OriginalHeroAcquisitionService acquisitionService;
    private final OriginalHeroCombatProfileService combatProfileService;

    public OriginalHeroApiController(OriginalHeroCatalog catalog,
                                     OriginalHeroSourceCatalog sourceCatalog,
                                     OriginalEquipmentCatalog equipmentCatalog,
                                     OriginalHeroCollectionService collectionService,
                                     OriginalHeroRuntimeProfileService runtimeProfileService,
                                     OriginalHeroAcquisitionService acquisitionService,
                                     OriginalHeroCombatProfileService combatProfileService) {
        this.catalog = catalog;
        this.sourceCatalog = sourceCatalog;
        this.equipmentCatalog = equipmentCatalog;
        this.collectionService = collectionService;
        this.runtimeProfileService = runtimeProfileService;
        this.acquisitionService = acquisitionService;
        this.combatProfileService = combatProfileService;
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

    @GetMapping("/combat-profiles")
    public List<OriginalHeroCombatProfileService.CombatProfileDto> getCombatProfiles() {
        return combatProfileService.getAll();
    }

    @GetMapping("/{originalHeroId}/combat-profile")
    public OriginalHeroCombatProfileService.CombatProfileDto getCombatProfile(
            @PathVariable long originalHeroId) {
        try {
            return combatProfileService.getDefaultProfile(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy dữ liệu chiến đấu cho tướng gốc ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/combat-profiles/instances/{heroInstanceId}")
    public OriginalHeroCombatProfileService.CombatProfileDto getOwnedCombatProfile(
            @PathVariable long heroInstanceId) {
        try {
            return combatProfileService.getOwnedProfile(heroInstanceId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, ex.getMessage(), ex);
        }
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

    @GetMapping("/{originalHeroId}")
    public JsonNode getHero(@PathVariable long originalHeroId) {
        try {
            return catalog.getHero(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy tướng gốc ID " + originalHeroId, ex);
        }
    }


    /**
     * Returns source-defined equipment choices for a hero slot. These are catalog
     * definitions only; ownership and equip state are deliberately not implied.
     */
    @GetMapping("/{originalHeroId}/equipment-catalog/{slotIndex}")
    public OriginalHeroEquipmentCatalogDto getEquipmentCatalog(
            @PathVariable long originalHeroId,
            @PathVariable int slotIndex) {
        try {
            OriginalHeroBaseProfile hero = sourceCatalog.getBaseProfile(originalHeroId);
            if (slotIndex < 1 || slotIndex > hero.equipmentTypes().size()) {
                throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                        "Không tìm thấy ô trang bị " + slotIndex + " của tướng gốc " + originalHeroId);
            }
            int itemType = hero.equipmentTypes().get(slotIndex - 1);
            return new OriginalHeroEquipmentCatalogDto(originalHeroId, slotIndex, itemType,
                    equipmentCatalog.getByType(itemType), true);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy dữ liệu trang bị cho tướng gốc " + originalHeroId, ex);
        }
    }

    public record OriginalHeroEquipmentCatalogDto(long originalHeroId, int slotIndex, int itemType,
                                                   List<OriginalEquipmentCatalog.EquipmentItem> items,
                                                   boolean catalogOnly) { }

    public record OriginalHeroRosterDto(int schemaVersion, int heroCount, List<JsonNode> heroes) { }
}
