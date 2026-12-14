package com.academy.arena.controller;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.dto.Epic13Dtos.BountyBoardDto;
import com.academy.arena.dto.Epic13Dtos.FactionSummonResultDto;
import com.academy.arena.dto.Epic13Dtos.FactionSummonStateDto;
import com.academy.arena.dto.Epic13Dtos.TreasureSpinResultDto;
import com.academy.arena.dto.Epic13Dtos.TreasureStateDto;
import com.academy.arena.service.BountyService;
import com.academy.arena.service.FactionSummonService;
import com.academy.arena.service.TreasureHuntService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Epic 13 — Tầm Bảo (BL-59), Triệu Hồi Hệ (BL-60), Lịch Luyện (BL-61). */
@RestController
@RequestMapping("/api")
public class Epic13ApiController {

    private final TreasureHuntService treasureService;
    private final FactionSummonService factionSummonService;
    private final BountyService bountyService;

    public Epic13ApiController(TreasureHuntService treasureService,
                               FactionSummonService factionSummonService,
                               BountyService bountyService) {
        this.treasureService = treasureService;
        this.factionSummonService = factionSummonService;
        this.bountyService = bountyService;
    }

    // ---------- Tầm Bảo ----------
    @GetMapping("/treasure")
    public TreasureStateDto treasure() {
        return treasureService.getState();
    }

    @PostMapping("/treasure/spin")
    public TreasureSpinResultDto spin(@RequestParam(defaultValue = "false") boolean premium,
                                      @RequestParam(defaultValue = "1") int count) {
        return treasureService.spin(premium, count);
    }

    @PostMapping("/treasure/refresh")
    public TreasureStateDto refreshTreasure() {
        return treasureService.refreshWheels();
    }

    @PostMapping("/treasure/milestone/{index}/claim")
    public TreasureStateDto claimMilestone(@PathVariable int index) {
        return treasureService.claimMilestone(index);
    }

    // ---------- Triệu Hồi Hệ ----------
    @GetMapping("/faction-summon")
    public FactionSummonStateDto factionSummon() {
        return factionSummonService.getState();
    }

    @PostMapping("/faction-summon")
    public FactionSummonResultDto doFactionSummon(@RequestParam Faction faction,
                                                  @RequestParam(defaultValue = "1") int count) {
        return factionSummonService.summon(faction, count);
    }

    @PostMapping("/faction-summon/transmute/{heroId}")
    public FactionSummonResultDto transmute(@PathVariable Long heroId) {
        return factionSummonService.transmute(heroId);
    }

    @PostMapping("/faction-summon/shop/{templateCode}")
    public FactionSummonResultDto buyFactionHero(@PathVariable String templateCode) {
        return factionSummonService.buyFromShop(templateCode);
    }

    // ---------- Lịch Luyện ----------
    @GetMapping("/bounty")
    public BountyBoardDto bounty() {
        return bountyService.getBoard();
    }

    @PostMapping("/bounty/refresh")
    public BountyBoardDto refreshBounty() {
        return bountyService.refresh();
    }

    public record DispatchRequest(List<Long> heroIds) {
    }

    @PostMapping("/bounty/{questId}/dispatch")
    public BountyBoardDto dispatch(@PathVariable int questId, @RequestBody(required = false) DispatchRequest req) {
        return bountyService.dispatch(questId, req == null ? null : req.heroIds(), false);
    }

    @PostMapping("/bounty/{questId}/quick")
    public BountyBoardDto quickDispatch(@PathVariable int questId) {
        return bountyService.dispatch(questId, null, true);
    }

    @PostMapping("/bounty/{questId}/claim")
    public BountyBoardDto claimBounty(@PathVariable int questId) {
        return bountyService.claim(questId);
    }
}
