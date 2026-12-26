package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroExpansionDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroExpansionDtos.OverviewDto;
import com.academy.arena.service.OriginalHeroExpansionService;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/** REST API cho 6 hệ thống mở rộng trên màn tướng gốc UIMyHero (E7 / E6 / E5 / E3). */
@RestController
@RequestMapping("/api/original-heroes/expansions")
public class OriginalHeroExpansionApiController {

    private final OriginalHeroExpansionService service;

    public OriginalHeroExpansionApiController(OriginalHeroExpansionService service) {
        this.service = service;
    }

    @GetMapping("/{heroInstanceId}")
    public OverviewDto overview(@PathVariable long heroInstanceId) {
        return service.getOverview(heroInstanceId);
    }

    // E7a — Vũ Khí Độc Quyền
    @PostMapping("/{heroInstanceId}/exclusive/activate")
    public ActionResultDto activateExclusive(@PathVariable long heroInstanceId) {
        return service.activateExclusive(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/exclusive/level-up")
    public ActionResultDto levelUpExclusive(@PathVariable long heroInstanceId,
                                            @RequestParam(defaultValue = "1") int times) {
        return service.levelUpExclusive(heroInstanceId, times);
    }

    @PostMapping("/{heroInstanceId}/exclusive/grade-up")
    public ActionResultDto gradeUpExclusive(@PathVariable long heroInstanceId) {
        return service.gradeUpExclusive(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/exclusive/reset")
    public ActionResultDto resetExclusive(@PathVariable long heroInstanceId) {
        return service.resetExclusive(heroInstanceId);
    }

    // E7b — Bổ Hoàn
    @PostMapping("/{heroInstanceId}/aid/tree")
    public ActionResultDto selectAidTree(@PathVariable long heroInstanceId,
                                         @RequestParam int tree) {
        return service.selectAidTree(heroInstanceId, tree);
    }

    @PostMapping("/{heroInstanceId}/aid/activate")
    public ActionResultDto activateAidNode(@PathVariable long heroInstanceId,
                                           @RequestParam(required = false) java.util.List<Long> heroIds) {
        return service.activateAidNode(heroInstanceId, heroIds);
    }

    @PostMapping("/{heroInstanceId}/aid/skill")
    public ActionResultDto selectAidSkill(@PathVariable long heroInstanceId,
                                          @RequestParam int starId, @RequestParam int index) {
        return service.selectAidSkill(heroInstanceId, starId, index);
    }

    // E7c — Tùy Tùng
    @PostMapping("/{heroInstanceId}/follower/upgrade")
    public ActionResultDto upgradeFollower(@PathVariable long heroInstanceId) {
        return service.upgradeFollower(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/follower/roll")
    public ActionResultDto rollFollower(@PathVariable long heroInstanceId,
                                        @RequestBody(required = false) Map<String, List<Integer>> body) {
        List<Integer> locked = body != null ? body.getOrDefault("lockedSlots", List.of()) : List.of();
        return service.rollFollower(heroInstanceId, locked);
    }

    @PostMapping("/{heroInstanceId}/follower/save")
    public ActionResultDto saveFollower(@PathVariable long heroInstanceId) {
        return service.saveFollowerRoll(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/follower/recycle")
    public ActionResultDto recycleFollower(@PathVariable long heroInstanceId) {
        return service.recycleFollower(heroInstanceId);
    }

    // E6 — Stand
    @PostMapping("/{heroInstanceId}/stand/activate")
    public ActionResultDto activateStand(@PathVariable long heroInstanceId) {
        return service.activateStand(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/stand/train")
    public ActionResultDto trainStand(@PathVariable long heroInstanceId) {
        return service.trainStand(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/stand/grade-up")
    public ActionResultDto gradeUpStand(@PathVariable long heroInstanceId) {
        return service.gradeUpStand(heroInstanceId);
    }

    // E5 — Máy Dẫn Lực
    @PostMapping("/{heroInstanceId}/orbment/equip")
    public ActionResultDto equipOrbment(@PathVariable long heroInstanceId,
                                        @RequestParam int orbmentId) {
        return service.equipOrbment(heroInstanceId, orbmentId);
    }

    @PostMapping("/{heroInstanceId}/orbment/star-up")
    public ActionResultDto starUpOrbment(@PathVariable long heroInstanceId) {
        return service.starUpOrbment(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/orbment/socket")
    public ActionResultDto socketGem(@PathVariable long heroInstanceId,
                                     @RequestParam int hole,
                                     @RequestParam int gemId) {
        return service.socketGem(heroInstanceId, hole, gemId);
    }

    @PostMapping("/{heroInstanceId}/orbment/compose-gem")
    public ActionResultDto composeGem(@PathVariable long heroInstanceId,
                                      @RequestParam int gemId) {
        return service.composeGem(heroInstanceId, gemId);
    }

    // E3 — Totem
    @PostMapping("/{heroInstanceId}/totem/equip")
    public ActionResultDto equipTotem(@PathVariable long heroInstanceId,
                                      @RequestParam int totemId) {
        return service.equipTotem(heroInstanceId, totemId);
    }

    @PostMapping("/{heroInstanceId}/totem/level-up")
    public ActionResultDto levelUpTotem(@PathVariable long heroInstanceId,
                                        @RequestParam(defaultValue = "1") int times) {
        return service.levelUpTotem(heroInstanceId, times);
    }

    @PostMapping("/{heroInstanceId}/totem/grade-up")
    public ActionResultDto gradeUpTotem(@PathVariable long heroInstanceId) {
        return service.gradeUpTotem(heroInstanceId);
    }

    @PostMapping("/{heroInstanceId}/totem/reset")
    public ActionResultDto resetTotem(@PathVariable long heroInstanceId) {
        return service.resetTotem(heroInstanceId);
    }
}
