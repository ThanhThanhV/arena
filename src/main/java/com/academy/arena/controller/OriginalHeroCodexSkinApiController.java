package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexClaimResultDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalCodexOverviewDto;
import com.academy.arena.dto.OriginalHeroCodexSkinDtos.OriginalHeroSkinsDto;
import com.academy.arena.service.OriginalHeroCodexSkinService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** API Đồ Giám (Codex) & Skin (TAB_Shero / models[]) canonical cho 97 tướng gốc. */
@RestController
@RequestMapping("/api/original-heroes")
public class OriginalHeroCodexSkinApiController {

    private final OriginalHeroCodexSkinService service;

    public OriginalHeroCodexSkinApiController(OriginalHeroCodexSkinService service) {
        this.service = service;
    }

    @GetMapping("/codex")
    public OriginalCodexOverviewDto getCodex() {
        return service.getCodex();
    }

    @PostMapping("/codex/{originalHeroId}/claim")
    public OriginalCodexClaimResultDto claimCodex(@PathVariable long originalHeroId) {
        return service.claimCodex(originalHeroId);
    }

    @GetMapping("/skins/{instanceId}")
    public OriginalHeroSkinsDto getSkins(@PathVariable long instanceId) {
        return service.getSkins(instanceId);
    }

    @PostMapping("/skins/{instanceId}/unlock/{modelId}")
    public OriginalHeroSkinsDto unlockSkin(@PathVariable long instanceId, @PathVariable String modelId) {
        return service.unlockSkin(instanceId, modelId);
    }

    @PostMapping("/skins/{instanceId}/equip")
    public OriginalHeroSkinsDto equipSkin(
            @PathVariable long instanceId,
            @RequestParam(required = false) String modelId) {
        return service.equipSkin(instanceId, modelId);
    }
}
