package com.academy.arena.controller;

import com.academy.arena.service.EventGoalService;
import com.academy.arena.service.EventGoalService.GoalAwardDto;
import com.academy.arena.service.EventGoalService.GoalEventDto;
import com.academy.arena.service.OriginalEventService;
import com.academy.arena.service.OriginalEventService.EventDto;
import com.academy.arena.service.OriginalEventService.GiftAwardDto;
import com.academy.arena.service.OriginalEventService.GiftsDto;
import com.academy.arena.service.OriginalEventService.ThousandAwardDto;
import com.academy.arena.service.OriginalEventService.ThousandDto;
import com.academy.arena.service.OriginalEventService.TrainingDto;
import com.academy.arena.service.OriginalEventService.TrainingFightDto;
import com.academy.arena.service.OriginalPrivilegeService;
import com.academy.arena.service.OriginalPrivilegeService.ProductDto;
import com.academy.arena.service.OriginalPrivilegeService.StoreAwardDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Sự kiện có đủ số liệu trong APK: Mạnh Hơn, Huấn Luyện Cực Hạn, Rút 1000. */
@RestController
@RequestMapping("/api/original/events")
public class OriginalEventApiController {

    private final OriginalEventService service;

    private final OriginalPrivilegeService privileges;
    private final EventGoalService goals;

    public OriginalEventApiController(OriginalEventService service, OriginalPrivilegeService privileges, EventGoalService goals) {
        this.service = service;
        this.privileges = privileges;
        this.goals = goals;
    }

    @GetMapping
    public List<EventDto> overview() { return service.overview(); }

    /** POST vì lần gọi đầu trong ngày ghi mốc bắt đầu và ngày đăng nhập. */
    @PostMapping("/goals")
    public List<GoalEventDto> goals() { return goals.overview(); }

    @PostMapping("/goals/claim")
    public GoalAwardDto claimGoal(@RequestParam String event, @RequestParam int index) { return goals.claim(event, index); }

    @GetMapping("/store")
    public List<ProductDto> store() { return privileges.list(); }

    @PostMapping("/store/buy")
    public StoreAwardDto buyProduct(@RequestParam int id) { return privileges.buy(id); }

    @PostMapping("/store/claim")
    public StoreAwardDto claimProduct(@RequestParam int id) { return privileges.claim(id); }

    @GetMapping("/gifts")
    public GiftsDto gifts() { return service.gifts(); }

    @PostMapping("/gifts/buy")
    public GiftAwardDto buyGift(@RequestParam int type) { return service.buyGift(type); }

    @GetMapping("/training")
    public TrainingDto training() { return service.training(); }

    @PostMapping("/training/fight")
    public TrainingFightDto trainingFight() { return service.trainingFight(); }

    @PostMapping("/training/next")
    public TrainingDto trainingNext() { return service.trainingNext(); }

    @GetMapping("/thousand")
    public ThousandDto thousand() { return service.thousand(); }

    @PostMapping("/thousand/draw")
    public ThousandDto thousandDraw(@RequestParam int slot) { return service.thousandDraw(slot); }

    @PostMapping("/thousand/claim")
    public ThousandAwardDto thousandClaim(@RequestParam int slot) { return service.thousandClaim(slot); }
}
