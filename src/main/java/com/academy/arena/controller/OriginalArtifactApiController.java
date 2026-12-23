package com.academy.arena.controller;

import com.academy.arena.dto.OriginalArtifactDtos.ActionResultDto;
import com.academy.arena.dto.OriginalArtifactDtos.AincradChallengeResultDto;
import com.academy.arena.dto.OriginalArtifactDtos.AincradOverviewDto;
import com.academy.arena.dto.OriginalArtifactDtos.OverviewDto;
import com.academy.arena.dto.OriginalArtifactDtos.WishOverviewDto;
import com.academy.arena.dto.OriginalArtifactSkinDtos.SkinOverviewDto;
import com.academy.arena.service.OriginalArtifactService;
import com.academy.arena.service.OriginalArtifactSkinService;
import org.springframework.web.bind.annotation.*;

/** API Hệ thống Thần Khí gốc (artifact_pb / UIMagic / UIMagicWish / Ain Grande). */
@RestController
@RequestMapping("/api/original/artifacts")
public class OriginalArtifactApiController {

    private final OriginalArtifactService service;
    private final OriginalArtifactSkinService skinService;

    public OriginalArtifactApiController(OriginalArtifactService service, OriginalArtifactSkinService skinService) {
        this.service = service;
        this.skinService = skinService;
    }

    @GetMapping
    public OverviewDto overview() {
        return service.overview();
    }

    @PostMapping("/{artifactId}/tasks/{taskId}/claim")
    public ActionResultDto claimOpenTask(@PathVariable int artifactId, @PathVariable int taskId) {
        return service.claimOpenTask(artifactId, taskId);
    }

    @GetMapping("/skins")
    public SkinOverviewDto skins() {
        return skinService.overview();
    }

    @PostMapping("/skins/{type}/activate")
    public SkinOverviewDto activateSkin(@PathVariable int type) {
        return skinService.activate(type);
    }

    @PostMapping("/skins/{type}/trial")
    public SkinOverviewDto trialSkin(@PathVariable int type) {
        return skinService.useTrial(type);
    }

    @PostMapping("/skins/{type}/level-up")
    public SkinOverviewDto levelUpSkin(@PathVariable int type, @RequestParam(defaultValue = "0") int cost) {
        return skinService.levelUp(type, cost);
    }

    /** type = 0 là hủy ảo hóa. */
    @PostMapping("/{artifactId}/skin")
    public SkinOverviewDto wearSkin(@PathVariable int artifactId, @RequestParam int type) {
        return skinService.wear(artifactId, type);
    }

    @PostMapping("/{artifactId}/unlock")
    public ActionResultDto unlock(@PathVariable int artifactId) {
        return service.unlock(artifactId);
    }

    @PostMapping("/{artifactId}/equip")
    public ActionResultDto equip(@PathVariable int artifactId) {
        return service.equip(artifactId);
    }

    @PostMapping("/{artifactId}/level-up")
    public ActionResultDto levelUp(@PathVariable int artifactId, @RequestParam(defaultValue = "false") boolean oneKey) {
        return service.levelUp(artifactId, oneKey);
    }

    @PostMapping("/{artifactId}/skill-up")
    public ActionResultDto skillUp(@PathVariable int artifactId) {
        return service.skillUp(artifactId);
    }

    @PostMapping("/{artifactId}/refine")
    public ActionResultDto refine(@PathVariable int artifactId) {
        return service.refine(artifactId);
    }

    @PostMapping("/{artifactId}/seal")
    public ActionResultDto seal(@PathVariable int artifactId, @RequestParam(defaultValue = "1") int count) {
        return service.seal(artifactId, count);
    }

    @PostMapping("/{artifactId}/recast")
    public ActionResultDto recast(@PathVariable int artifactId) {
        return service.recast(artifactId);
    }

    @GetMapping("/wish")
    public WishOverviewDto wishOverview() {
        return service.getWishOverview();
    }

    @PostMapping("/reopen")
    public WishOverviewDto reopen() {
        return service.reopenArtifact();
    }

    @PostMapping("/blessing")
    public WishOverviewDto bless() {
        return service.blessArtifact();
    }

    @PostMapping("/smelt")
    public WishOverviewDto smelt(@RequestParam int itemId, @RequestParam(defaultValue = "1") int count) {
        return service.smeltMaterial(itemId, count);
    }

    @GetMapping("/aincrad")
    public AincradOverviewDto aincradOverview() {
        return service.getAincradOverview();
    }

    @PostMapping("/aincrad/challenge")
    public AincradChallengeResultDto challengeAincrad() {
        return service.challengeAincrad();
    }

    @PostMapping("/aincrad/box/{boxIndex}")
    public AincradOverviewDto claimAincradBox(@PathVariable int boxIndex) {
        return service.claimAincradBox(boxIndex);
    }
}
