package com.academy.arena.controller;

import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.service.OriginalHeroLeaseService.LeaseDto;
import com.academy.arena.service.OriginalTrialService;
import com.academy.arena.service.OriginalTrialService.AwardDto;
import com.academy.arena.service.OriginalTrialService.BattleDto;
import com.academy.arena.service.OriginalTrialService.FirstDto;
import com.academy.arena.service.OriginalTrialService.RewardRow;
import com.academy.arena.service.OriginalTrialService.TrialDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.function.Supplier;

/** Khiêu Chiến Giới Hạn (infinitetrial_pb) và mượn tướng bạn bè (nfriend_pb LEASE). */
@RestController
@RequestMapping("/api/original/trial")
public class OriginalTrialApiController {

    private final OriginalTrialService service;

    public OriginalTrialApiController(OriginalTrialService service) { this.service = service; }

    /** Tổng kết ngày chạy ngoài giao dịch của người chơi. */
    private <T> T today(Supplier<T> body) {
        service.settleDay();
        return body.get();
    }

    @GetMapping
    public TrialDto overview() { return today(service::overview); }

    @PostMapping("/start")
    public TrialDto start(@RequestBody OriginalHeroFormationUpdateRequest team, @RequestParam(required = false) Integer leaseSlot) {
        return today(() -> service.start(team, leaseSlot));
    }

    @PostMapping("/buff")
    public TrialDto choose(@RequestParam int id) { return today(() -> service.choose(id)); }

    @PostMapping("/challenge")
    public BattleDto challenge() { return today(service::challenge); }

    @PostMapping("/quit")
    public AwardDto quit() { return today(service::quit); }

    @PostMapping("/first-reward")
    public AwardDto claimFirst() { return today(service::claimFirst); }

    @GetMapping("/first-rewards")
    public List<FirstDto> firstRewards() { return service.firstRewards(); }

    @GetMapping("/daily-rewards")
    public List<RewardRow> dailyRewards() { return today(service::dailyRewards); }

    @GetMapping("/rank-rewards")
    public List<RewardRow> rankRewards() { return service.rankRewards(); }

    @GetMapping("/lease")
    public LeaseDto leases() { return today(service::leases); }

    @PostMapping("/lease/lend")
    public LeaseDto lend(@RequestParam long heroId) { return today(() -> service.lend(heroId)); }

    @PostMapping("/lease/borrow")
    public LeaseDto borrow(@RequestParam(required = false) Long friendId) { return today(() -> service.borrow(friendId)); }
}
