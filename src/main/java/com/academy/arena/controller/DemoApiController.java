package com.academy.arena.controller;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.SummonPullDto;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.SkinService;
import com.academy.arena.service.SkinService.HeroSkinsDto;
import com.academy.arena.service.SummonService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.HashSet;
import java.util.concurrent.ThreadLocalRandom;

/** Skin tướng + công cụ demo (chỉ test-mode): nhận thử 1 tướng để kiểm tra cơ chế (vd tướng Hỗn Loạn mẫu). */
@RestController
@RequestMapping("/api")
public class DemoApiController {

    private final SkinService skins;
    private final SummonService summonService;
    private final PlayerBootstrapService bootstrapService;
    private final GameCatalog catalog;
    private final boolean testMode;

    public DemoApiController(SkinService skins, SummonService summonService, PlayerBootstrapService bootstrapService,
                             GameCatalog catalog, @Value("${academy.starter.test-mode:false}") boolean testMode) {
        this.skins = skins;
        this.summonService = summonService;
        this.bootstrapService = bootstrapService;
        this.catalog = catalog;
        this.testMode = testMode;
    }

    @GetMapping("/heroes/{heroId}/skins")
    public HeroSkinsDto heroSkins(@PathVariable Long heroId) {
        return skins.list(heroId);
    }

    @PostMapping("/heroes/{heroId}/skins/{code}/buy")
    public HeroSkinsDto buySkin(@PathVariable Long heroId, @PathVariable String code) {
        return skins.buy(heroId, code);
    }

    @PostMapping("/heroes/{heroId}/skins/{code}/equip")
    public HeroSkinsDto equipSkin(@PathVariable Long heroId, @PathVariable String code) {
        return skins.equip(heroId, code);
    }

    @PostMapping("/dev/grant-hero/{templateCode}")
    @Transactional
    public SummonPullDto grantHero(@PathVariable String templateCode) {
        if (!testMode) {
            throw new IllegalStateException("Chỉ dùng được ở chế độ thử nghiệm (test-mode).");
        }
        var t = catalog.getHero(templateCode);
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        return summonService.grantHero(p, t.rarity(), null, t.code(), new HashSet<>(), ThreadLocalRandom.current());
    }
}
