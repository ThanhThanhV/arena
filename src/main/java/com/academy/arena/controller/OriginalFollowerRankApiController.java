package com.academy.arena.controller;

import com.academy.arena.dto.FollowerRankDtos.FollowerRankDto;
import com.academy.arena.service.OriginalFollowerRankService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** Xếp hạng Grand của Tùy Tùng (MSGID_WORLDRANK_ATTENDANT_LIST_REQ). */
@RestController
public class OriginalFollowerRankApiController {

    private final OriginalFollowerRankService service;

    public OriginalFollowerRankApiController(OriginalFollowerRankService service) {
        this.service = service;
    }

    @GetMapping("/api/original/follower-rank")
    public FollowerRankDto board() {
        return service.board();
    }
}
