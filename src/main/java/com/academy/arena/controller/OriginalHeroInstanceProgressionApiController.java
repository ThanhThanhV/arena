package com.academy.arena.controller;

import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/** Player-owned instance view of the original APK progression tables. */
@RestController
@RequestMapping("/api/original-hero-progression/instances")
public class OriginalHeroInstanceProgressionApiController {

    private final OriginalHeroInstanceProgressionService progressionService;

    public OriginalHeroInstanceProgressionApiController(
            OriginalHeroInstanceProgressionService progressionService) {
        this.progressionService = progressionService;
    }

    @org.springframework.web.bind.annotation.PostMapping("/{heroInstanceId}/level-up")
    public OriginalHeroInstanceProgressionService.InstanceProgressionDto levelUp(
            @PathVariable long heroInstanceId,
            @org.springframework.web.bind.annotation.RequestParam(defaultValue = "1") int times) {
        try {
            return progressionService.levelUp(heroInstanceId, times);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        }
    }

    @org.springframework.web.bind.annotation.PostMapping("/{heroInstanceId}/breakthrough")
    public OriginalHeroInstanceProgressionService.InstanceProgressionDto breakthrough(
            @PathVariable long heroInstanceId) {
        try {
            return progressionService.breakthrough(heroInstanceId);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        }
    }

    @GetMapping("/{heroInstanceId}")
    public OriginalHeroInstanceProgressionService.InstanceProgressionDto getInstanceProgression(
            @PathVariable long heroInstanceId) {
        try {
            return progressionService.getProgression(heroInstanceId);
        } catch (OriginalHeroInstanceProgressionService.LegacyHeroInstanceException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, ex.getMessage(), ex);
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, ex.getMessage(), ex);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "Dữ liệu tiến trình của tướng chưa khớp với bảng APK gốc: " + ex.getMessage(), ex);
        }
    }
}
