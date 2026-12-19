package com.academy.arena.controller;

import com.academy.arena.dto.Epic13BDtos.ClientConfigDto;
import com.academy.arena.dto.Epic13BDtos.MailboxDto;
import com.academy.arena.dto.Epic13BDtos.MainQuestDto;
import com.academy.arena.dto.Epic13BDtos.OnlineRewardDto;
import com.academy.arena.dto.Epic13BDtos.ProfileCardDto;
import com.academy.arena.service.PlayerExtrasService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Epic 13 phần B (BL-63): cấu hình client, thưởng online, nhiệm vụ chính, hộp thư, thông tin cá nhân. */
@RestController
@RequestMapping("/api")
public class PlayerExtrasApiController {

    private final PlayerExtrasService extras;

    public PlayerExtrasApiController(PlayerExtrasService extras) {
        this.extras = extras;
    }

    @GetMapping("/client-config")
    public ClientConfigDto clientConfig() {
        return extras.getClientConfig();
    }

    @PostMapping("/online/heartbeat")
    public OnlineRewardDto heartbeat() {
        return extras.heartbeat();
    }

    @PostMapping("/online/claim/{index}")
    public OnlineRewardDto claimOnline(@PathVariable int index) {
        return extras.claimOnline(index);
    }

    @GetMapping("/profile-card/player/{playerId}")
    public ProfileCardDto profileCardOf(@PathVariable Long playerId) {
        return extras.getProfileCardOf(playerId);
    }

    @GetMapping("/main-quest")
    public MainQuestDto mainQuest() {
        return extras.getMainQuest();
    }

    @PostMapping("/main-quest/claim")
    public MainQuestDto claimMainQuest() {
        return extras.claimMainQuest();
    }

    @GetMapping("/mail")
    public MailboxDto mailbox() {
        return extras.getMailbox();
    }

    @PostMapping("/mail/{id}/read")
    public MailboxDto readMail(@PathVariable String id) {
        return extras.readMail(id);
    }

    @PostMapping("/mail/{id}/claim")
    public MailboxDto claimMail(@PathVariable String id) {
        return extras.claimMail(id);
    }

    @PostMapping("/mail/claim-all")
    public MailboxDto claimAllMail() {
        return extras.claimAllMail();
    }

    @GetMapping("/profile-card")
    public ProfileCardDto profileCard() {
        return extras.getProfileCard();
    }

    @PostMapping("/profile-card/title/{code}")
    public ProfileCardDto setTitle(@PathVariable String code) {
        return extras.setTitle(code);
    }

    public record RenameRequest(String newName) { }
    public record AvatarRequest(String modelId) { }

    @PostMapping("/profile-card/rename")
    public ProfileCardDto renamePlayer(@RequestBody RenameRequest req) {
        return extras.renamePlayer(req == null ? null : req.newName());
    }

    @PostMapping("/profile-card/avatar")
    public ProfileCardDto setAvatar(@RequestBody AvatarRequest req) {
        return extras.setAvatar(req == null ? null : req.modelId());
    }

    @PostMapping("/profile-card/frame/{frameId}")
    public ProfileCardDto setAvatarFrame(@PathVariable int frameId) {
        return extras.setAvatarFrame(frameId);
    }

    @PostMapping("/profile-card/model")
    public ProfileCardDto setRoleModel(@RequestBody AvatarRequest req) {
        return extras.setRoleModel(req == null ? null : req.modelId());
    }
}
