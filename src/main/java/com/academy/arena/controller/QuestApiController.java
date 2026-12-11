package com.academy.arena.controller;

import com.academy.arena.dto.QuestClaimResultDto;
import com.academy.arena.dto.QuestOverviewDto;
import com.academy.arena.service.QuestService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/quests")
public class QuestApiController {

    private final QuestService questService;

    public QuestApiController(QuestService questService) {
        this.questService = questService;
    }

    @GetMapping("/overview")
    public QuestOverviewDto getOverview() {
        return questService.getOverview();
    }

    @PostMapping("/claim/{code}")
    public QuestClaimResultDto claimQuest(@PathVariable String code) {
        return questService.claimQuest(code);
    }
}
