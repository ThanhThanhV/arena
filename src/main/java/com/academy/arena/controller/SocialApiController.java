package com.academy.arena.controller;

import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.SocialDtos.ChatFeedDto;
import com.academy.arena.dto.SocialDtos.ChatSendRequest;
import com.academy.arena.dto.SocialDtos.ChatUnreadDto;
import com.academy.arena.dto.SocialDtos.FriendSearchDto;
import com.academy.arena.dto.SocialDtos.FriendsOverviewDto;
import com.academy.arena.dto.SocialDtos.GuildMembersDto;
import com.academy.arena.service.ChatService;
import com.academy.arena.service.SocialService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Nhóm 3: Bạn bè, Chat (Thế giới / Bang hội), thành viên Bang hội. */
@RestController
@RequestMapping("/api")
public class SocialApiController {

    private final SocialService social;
    private final ChatService chat;

    public SocialApiController(SocialService social, ChatService chat) {
        this.social = social;
        this.chat = chat;
    }

    @GetMapping("/friends")
    public FriendsOverviewDto friends() {
        return social.getFriends();
    }

    @GetMapping("/friends/search")
    public FriendSearchDto search(@RequestParam(required = false) String q) {
        return social.search(q);
    }

    @PostMapping("/friends/{playerId}/request")
    public FriendsOverviewDto request(@PathVariable Long playerId) {
        return social.sendRequest(playerId);
    }

    @PostMapping("/friends/{playerId}/accept")
    public FriendsOverviewDto accept(@PathVariable Long playerId) {
        return social.accept(playerId);
    }

    @PostMapping("/friends/{playerId}/decline")
    public FriendsOverviewDto decline(@PathVariable Long playerId) {
        return social.decline(playerId);
    }

    @PostMapping("/friends/{playerId}/remove")
    public FriendsOverviewDto remove(@PathVariable Long playerId) {
        return social.remove(playerId);
    }

    @PostMapping("/friends/{playerId}/gift")
    public FriendsOverviewDto gift(@PathVariable Long playerId) {
        return social.sendGift(playerId);
    }

    @PostMapping("/friends/gift-all")
    public FriendsOverviewDto giftAll() {
        return social.sendGift(null);
    }

    @PostMapping("/friends/gifts/claim")
    public FriendsOverviewDto claimGifts() {
        return social.claimGifts();
    }

    @PostMapping("/friends/{playerId}/gifts/claim")
    public FriendsOverviewDto claimGiftFrom(@PathVariable Long playerId) {
        return social.claimGiftFrom(playerId);
    }

    @PostMapping("/friends/{playerId}/spar")
    public BattleReportDto spar(@PathVariable Long playerId) {
        return social.sparWithPlayer(playerId);
    }

    @GetMapping("/guild/members")
    public GuildMembersDto guildMembers() {
        return social.guildMembers();
    }

    @GetMapping("/chat")
    public ChatFeedDto chat(@RequestParam(defaultValue = "WORLD") String channel,
                            @RequestParam(defaultValue = "0") Long afterId) {
        return chat.feed(channel, afterId);
    }

    /** Tin chưa đọc cho nút trò chuyện nổi (UIMainHomeChat). */
    @GetMapping("/chat/unread")
    public ChatUnreadDto unread(@RequestParam(defaultValue = "-1") long world, @RequestParam(defaultValue = "-1") long guild) {
        return chat.unread(world, guild);
    }

    @PostMapping("/chat")
    public ChatFeedDto send(@RequestBody ChatSendRequest req,
                            @RequestParam(defaultValue = "0") Long afterId) {
        return chat.send(req == null ? null : req.channel(), req == null ? null : req.content(), afterId);
    }
}
