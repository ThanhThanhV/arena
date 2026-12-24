package com.academy.arena.controller;

import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.dto.GuildBossBattleReportDto;
import com.academy.arena.dto.GuildCreateRequest;
import com.academy.arena.dto.GuildOverviewDto;
import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.service.GuildService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/api/guild")
public class GuildApiController {

    private final GuildService guildService;

    public GuildApiController(GuildService guildService) {
        this.guildService = guildService;
    }

    @GetMapping("/overview")
    public GuildOverviewDto getOverview() {
        return guildService.getOverview();
    }

    @PostMapping("/create")
    public GuildOverviewDto createGuild(@RequestBody GuildCreateRequest req) {
        if (req == null) {
            throw new IllegalArgumentException("Thiếu thông tin tạo Bang Hội.");
        }
        return guildService.createGuild(req.name(), req.bannerIcon(), req.notice());
    }

    @PostMapping("/join/{guildId}")
    public GuildOverviewDto joinGuild(@PathVariable Long guildId) {
        return guildService.joinGuild(guildId);
    }

    @PostMapping("/leave")
    public GuildOverviewDto leaveGuild() {
        return guildService.leaveGuild();
    }

    @PostMapping("/check-in")
    public ShopBuyResultDto checkIn() {
        return guildService.checkIn();
    }

    @PostMapping("/donate")
    public ShopBuyResultDto donate(@RequestParam(defaultValue = "GOLD") String type) {
        return guildService.donate(type);
    }

    @PostMapping("/boss/battle")
    public GuildBossBattleReportDto battleBoss() {
        return guildService.battleGuildBoss();
    }

    @PostMapping("/tech/{role}/upgrade")
    public GuildOverviewDto upgradeTech(@PathVariable HeroRole role) {
        return guildService.upgradeTech(role);
    }

    @PostMapping("/tech/reset")
    public GuildOverviewDto resetTech() {
        return guildService.resetTech();
    }

    @PutMapping("/notice")
    public GuildOverviewDto updateNotice(@RequestBody(required = false) Map<String, String> body) {
        String notice = body == null ? null : body.get("notice");
        return guildService.updateNotice(notice);
    }

    @PutMapping("/rename")
    public GuildOverviewDto renameGuild(@RequestBody(required = false) Map<String, String> body) {
        String name = body == null ? null : body.get("name");
        return guildService.renameGuild(name);
    }

    @PostMapping("/shop/refresh")
    public GuildOverviewDto refreshShop() { return guildService.refreshShop(); }

    @PostMapping("/shop/buy/{offerCode}")
    public ShopBuyResultDto buyShopOffer(@PathVariable String offerCode) {
        return guildService.buyShopOffer(offerCode);
    }
}
