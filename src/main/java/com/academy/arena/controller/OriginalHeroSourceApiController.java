package com.academy.arena.controller;

import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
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

    @GetMapping("/{originalHeroId}/base-profile")
    public OriginalHeroBaseProfile getBaseProfile(@PathVariable long originalHeroId) {
        try {
            return catalog.getBaseProfile(originalHeroId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy hồ sơ chỉ số gốc của tướng ID " + originalHeroId, ex);
        }
    }

    @GetMapping("/{originalHeroId}/skills/{groupId}/levels/{level}")
    public OriginalHeroSkillLevel getSkillLevel(
            @PathVariable long originalHeroId,
            @PathVariable long groupId,
            @PathVariable int level) {
        try {
            return catalog.getSkillLevel(originalHeroId, groupId, level);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                    "Không tìm thấy kỹ năng gốc " + groupId + " cấp " + level
                            + " của tướng ID " + originalHeroId, ex);
        }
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
