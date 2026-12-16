package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroLiberationCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroLiberationDtos.LiberationStatusDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalHeroLiberationService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalHeroLiberationServiceTest {

    @Autowired
    private OriginalHeroLiberationCatalog liberationCatalog;
    @Autowired
    private OriginalHeroLiberationService liberationService;
    @Autowired
    private OriginalHeroInstanceProgressionService progressionService;
    @Autowired
    private PlayerBootstrapService bootstrapService;
    @Autowired
    private PlayerProfileRepository playerRepo;
    @Autowired
    private OriginalHeroInstanceRepository heroRepo;

    @Test
    void loadsCanonicalLiberationTableAndSupportsFallback() {
        assertEquals(459, liberationCatalog.size());
        var explicit = liberationCatalog.getStep(11512L, 13, 1);
        assertEquals(7500L, explicit.stoneCost());
        assertEquals(10L, explicit.soulCost());
        assertEquals(340, explicit.maxLevel());

        // Tướng playable không có dòng riêng trong 51 dòng đầu phải rơi về mẫu 11512 hợp lệ
        var fallback = liberationCatalog.getStep(11501L, 14, 2);
        assertEquals(10000L, fallback.stoneCost());
        assertEquals(15L, fallback.soulCost());
    }

    @Test
    void guardsBelow13StarsThenLights4FiresAndBreaksThroughTo14Stars() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setBreakthroughStones(100_000L);
        player.setSoulCoins(500L);
        playerRepo.save(player);

        OriginalHeroInstance hero = new OriginalHeroInstance();
        hero.setPlayerId(player.getId());
        hero.setOriginalHeroId(11512L);
        hero.setLevel(260);
        hero.setBreakthrough(6);
        hero.setStars(10);
        hero.setShards(0);
        hero = heroRepo.save(hero);

        final long instanceId = hero.getId();
        LiberationStatusDto locked = liberationService.getStatus(instanceId);
        assertFalse(locked.eligible());
        assertEquals(0, locked.litCount());
        assertThrows(IllegalStateException.class, () -> liberationService.lightFire(instanceId, 1));

        // Đạt 13★ Phàm Đỉnh
        hero.setStars(13);
        heroRepo.save(hero);

        long powerBefore = progressionService.getProgression(instanceId).computedStats().combatPower();

        // Thắp lần lượt 4 Hồn Hỏa
        LiberationStatusDto s1 = liberationService.lightFire(instanceId, 1);
        assertTrue(s1.eligible());
        assertEquals(1, s1.litCount());
        assertEquals(10, s1.totalHpGrowthBonusPct());
        assertFalse(s1.canBreakthrough());

        liberationService.lightFire(instanceId, 2);
        liberationService.lightFire(instanceId, 3);
        LiberationStatusDto s4 = liberationService.lightFire(instanceId, 4);
        assertEquals(4, s4.litCount());
        assertTrue(s4.canBreakthrough());
        assertEquals(30, s4.totalHpGrowthBonusPct());
        assertEquals(20, s4.totalAtkGrowthBonusPct());
        assertTrue(s4.combatPower() > powerBefore, "Thắp sáng 4 Hồn Hỏa phải tăng lực chiến thực tế");

        // Đột phá cảnh giới 13★ → 14★ Linh Nguyệt
        LiberationStatusDto bt = liberationService.breakthrough(instanceId);
        assertEquals(14, bt.currentStars());
        assertEquals("Linh Nguyệt", bt.realmName());
        assertEquals(0, bt.litCount());
        assertEquals(340, bt.maxLevel());
        assertEquals(30, bt.totalHpGrowthBonusPct());
        assertEquals(20, bt.totalAtkGrowthBonusPct());

        // Cấp tối đa trong progression service cũng nâng lên 340
        var progAfter = progressionService.getProgression(instanceId);
        assertEquals(14, progAfter.currentStars());
        assertEquals(340, progAfter.maxLevel());
    }
}
