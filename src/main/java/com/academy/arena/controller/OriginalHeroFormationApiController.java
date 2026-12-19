package com.academy.arena.controller;

import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.service.OriginalHeroFormationService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/**
 * Canonical formation API ({@code lineup_pb}: LINEUP_LIST, LINEUP_GET_BY_TYPE, LINEUP_SAVE);
 * never accepts prototype HeroInstance IDs.
 */
@RestController
@RequestMapping("/api/original-heroes/formation")
public class OriginalHeroFormationApiController {

    private final OriginalHeroFormationService formationService;

    public OriginalHeroFormationApiController(OriginalHeroFormationService formationService) {
        this.formationService = formationService;
    }

    @GetMapping
    public OriginalHeroFormationService.FormationDto getFormation(
            @RequestParam(name = "lineupType", required = false) Integer lineupType) {
        try {
            int type = lineupType == null ? OriginalLineupType.LEVEL.getCode() : lineupType;
            return formationService.getFormation(type);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        }
    }

    @GetMapping("/types/{lineupType}")
    public OriginalHeroFormationService.FormationDto getFormationByType(@PathVariable int lineupType) {
        try {
            return formationService.getFormation(lineupType);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        }
    }

    @GetMapping("/all")
    public List<OriginalHeroFormationService.FormationDto> listAllFormations() {
        return formationService.listAllFormations();
    }

    @PutMapping
    public OriginalHeroFormationService.FormationDto updateFormation(
            @RequestParam(name = "lineupType", required = false) Integer lineupType,
            @RequestBody OriginalHeroFormationUpdateRequest request) {
        int type = lineupType == null ? OriginalLineupType.LEVEL.getCode() : lineupType;
        return saveForType(type, request);
    }

    @PutMapping("/types/{lineupType}")
    public OriginalHeroFormationService.FormationDto updateFormationByType(
            @PathVariable int lineupType,
            @RequestBody OriginalHeroFormationUpdateRequest request) {
        return saveForType(lineupType, request);
    }

    private OriginalHeroFormationService.FormationDto saveForType(
            int lineupType, OriginalHeroFormationUpdateRequest request) {
        try {
            return formationService.updateFormation(lineupType, request);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        }
    }
}
