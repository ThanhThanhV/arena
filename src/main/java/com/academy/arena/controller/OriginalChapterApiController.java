package com.academy.arena.controller;

import com.academy.arena.service.OriginalCampaignService;
import com.academy.arena.service.OriginalCampaignService.AwardResultDto;
import com.academy.arena.service.OriginalCampaignService.ChallengeResultDto;
import com.academy.arena.service.OriginalCampaignService.ItemDto;
import com.academy.arena.service.OriginalCampaignService.LevelDto;
import com.academy.arena.service.OriginalCampaignService.StateDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Chinh chiến gốc — ánh xạ REST của chapter_pb (CHAPTER_*), BOX_AWARD và TAB_StageClear Type 1. */
@RestController
@RequestMapping("/api/original/chapter")
public class OriginalChapterApiController {

    private final OriginalCampaignService service;

    public OriginalChapterApiController(OriginalCampaignService service) {
        this.service = service;
    }

    @GetMapping
    public StateDto state() {
        return service.getState();
    }

    @GetMapping("/{chapterId}/levels")
    public List<LevelDto> levels(@PathVariable int chapterId) {
        return service.chapterLevels(chapterId);
    }

    /** MSG_CHAPTER_CHALLENGE_REQ(levelid) — chỉ ải kế tiếp. */
    @PostMapping("/challenge/{levelId}")
    public ChallengeResultDto challenge(@PathVariable int levelId) {
        return service.challenge(levelId);
    }

    /** MSG_CHAPTER_HANGUP_AWARD / MSG_BOX_AWARD — nhận rương treo máy. */
    @PostMapping("/hangup/claim")
    public AwardResultDto claimHangup() {
        return service.claimHangup();
    }

    /** MSG_CHAPTER_FAST_REQ — Tốc chiến. */
    @PostMapping("/fast")
    public AwardResultDto fast() {
        return service.fast();
    }

    /** MSG_CHAPTER_SET_HANGGUP_REQ(chapterid). */
    @PostMapping("/hangup-chapter/{chapterId}")
    public StateDto setHangupChapter(@PathVariable int chapterId) {
        return service.setHangupChapter(chapterId);
    }

    /** MSG_CHAPTER_EXTRAWARD — quà vượt ải (TAB_Level.ExtraDropid / TAB_LevelPrice). */
    @PostMapping("/extra-award")
    public AwardResultDto extraAward() {
        return service.claimExtraAward();
    }

    /** Thưởng vượt ải TAB_StageClear (Type 1) — nhận lần lượt theo RewardIndex. */
    @PostMapping("/stage-clear/claim")
    public AwardResultDto stageClear() {
        return service.claimStageClear();
    }

    @GetMapping("/bag")
    public List<ItemDto> bag() {
        return service.bag();
    }
}
