package com.academy.arena.controller;

import com.academy.arena.dto.SocialDtos.ChatSendRequest;
import com.academy.arena.service.PrivateChatService;
import com.academy.arena.service.PrivateChatService.InboxDto;
import com.academy.arena.service.PrivateChatService.PeerDto;
import com.academy.arena.service.PrivateChatService.ThreadDto;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Chat riêng và danh sách đen. */
@RestController
@RequestMapping("/api/chat")
public class PrivateChatApiController {

    private final PrivateChatService service;

    public PrivateChatApiController(PrivateChatService service) { this.service = service; }

    @GetMapping("/private")
    public InboxDto inbox() { return service.inbox(); }

    @GetMapping("/private/{playerId}")
    public ThreadDto thread(@PathVariable long playerId) { return service.thread(playerId); }

    @PostMapping("/private/{playerId}")
    public ThreadDto send(@PathVariable long playerId, @RequestBody ChatSendRequest req) { return service.send(playerId, req.content()); }

    @DeleteMapping("/private/{playerId}")
    public InboxDto delete(@PathVariable long playerId) { return service.delete(playerId); }

    @GetMapping("/blocks")
    public List<PeerDto> blocks() { return service.blocks(); }

    @PostMapping("/blocks/{playerId}")
    public List<PeerDto> block(@PathVariable long playerId) { return service.block(playerId); }

    @DeleteMapping("/blocks/{playerId}")
    public List<PeerDto> unblock(@PathVariable long playerId) { return service.unblock(playerId); }
}
