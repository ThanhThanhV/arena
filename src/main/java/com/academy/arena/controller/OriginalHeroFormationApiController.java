package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.service.OriginalHeroFormationService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/** Canonical formation API; it never accepts prototype HeroInstance IDs. */
@RestController
@RequestMapping("/api/original-heroes/formation")
public class OriginalHeroFormationApiController {

    private final OriginalHeroFormationService formationService;

    public OriginalHeroFormationApiController(OriginalHeroFormationService formationService) {
        this.formationService = formationService;
    }

    @GetMapping
    public OriginalHeroFormationService.FormationDto getFormation() {
        return formationService.getFormation();
    }

    @PutMapping
    public OriginalHeroFormationService.FormationDto updateFormation(
            @RequestBody OriginalHeroFormationUpdateRequest request) {
        try {
            return formationService.updateFormation(request);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        }
    }
}
