package com.academy.arena.controller;

import com.academy.arena.dto.OriginalChampionDtos.BulletDto;
import com.academy.arena.dto.OriginalChampionDtos.MatchRowDto;
import com.academy.arena.dto.OriginalChampionDtos.OverviewDto;
import com.academy.arena.dto.OriginalChampionDtos.PraiseResultDto;
import com.academy.arena.dto.OriginalChampionDtos.RankRowDto;
import com.academy.arena.dto.OriginalChampionDtos.ReplayDto;
import com.academy.arena.dto.OriginalChampionDtos.RewardRowDto;
import com.academy.arena.dto.OriginalChampionDtos.VersusDto;
import com.academy.arena.service.OriginalChampionService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Giải Vô Địch Chiến Đấu (MSG_ARENA_CHAMP_* gốc). */
@RestController
@RequestMapping("/api/original/arena/champion")
public class OriginalChampionApiController {

    public record BulletRequest(String text) { }

    private final OriginalChampionService service;

    public OriginalChampionApiController(OriginalChampionService service) {
        this.service = service;
    }

    @GetMapping
    public OverviewDto overview() { return service.overview(); }

    @GetMapping("/bracket")
    public List<MatchRowDto> bracket() { return service.bracket(); }

    @GetMapping("/matches/{id}")
    public VersusDto match(@PathVariable Long id) { return service.match(id); }

    @GetMapping("/matches/{id}/replay")
    public ReplayDto replay(@PathVariable Long id) { return service.replay(id); }

    @GetMapping("/rank")
    public List<RankRowDto> rank() { return service.rank(); }

    @GetMapping("/rewards")
    public List<RewardRowDto> rewards() { return service.rewards(); }

    @GetMapping("/logs")
    public List<MatchRowDto> logs() { return service.logs(); }

    @GetMapping("/guesses")
    public List<MatchRowDto> guesses() { return service.guesses(); }

    @PostMapping("/guess")
    public OverviewDto guess(@RequestParam Long matchId, @RequestParam boolean atk, @RequestParam int amount) {
        return service.guess(matchId, atk, amount);
    }

    @PostMapping("/praise/{key}")
    public PraiseResultDto praise(@PathVariable String key) { return service.praise(key); }

    @GetMapping("/bullets")
    public List<BulletDto> bullets(@RequestParam(defaultValue = "0") long after) { return service.bullets(after); }

    @PostMapping("/bullets")
    public List<BulletDto> sendBullet(@RequestBody BulletRequest req) { return service.sendBullet(req.text()); }
}
