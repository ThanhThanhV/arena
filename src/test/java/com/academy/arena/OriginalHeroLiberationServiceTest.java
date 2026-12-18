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

    @Test
    void authentic13To23StarProgressionWorksEndToEnd() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setBreakthroughStones(500_000L);
        playerRepo.save(player);

        // Cấp Tinh Hoa Anh Linh (1032) vào túi gốc + 6 tướng phôi cho chuỗi 13★ → 18★
        // (13→14: 1×6★ bản thể 11512; 14→15: 1×9★ bất kỳ; 15→16: 1×9★ bất kỳ; 16→17: 1×9★ hệ 1; 17→18: đột phá miễn phí)
        OriginalHeroInstance main = spawnHero(player.getId(), 11512L, 13, 300, 6);
        OriginalHeroInstance self6 = spawnHero(player.getId(), 11512L, 6, 1, 0);
        OriginalHeroInstance any9a = spawnHero(player.getId(), 24511L, 9, 1, 0);
        OriginalHeroInstance any9b = spawnHero(player.getId(), 31514L, 9, 1, 0);
        OriginalHeroInstance race9 = spawnHero(player.getId(), 11512L, 9, 1, 0);

        // Cấp vật phẩm 1032 (50 viên) trực tiếp qua OriginalRewardService
        rewardService.addStack(player.getId(), 1032, 100);

        var st13 = liberationService.getNextStarStatus(main.getId());
        assertTrue(st13.eligible());
        assertEquals(13, st13.currentStars());
        assertEquals(23, st13.maxStars());
        assertEquals(1, st13.stage());
        assertEquals(0, st13.litCount());
        assertEquals(4, st13.steps().size());
        assertNotNull(st13.nextStepPreview());

        // 13→14→15→16→17 (4 Hồn Hỏa chuẩn TAB_ElevateStar)
        var r14 = liberationService.advanceNextStarStep(main.getId(), java.util.List.of(self6.getId()), java.util.List.of());
        assertEquals(14, r14.afterStats().stars());
        assertEquals(1, r14.status().litCount());

        var r15 = liberationService.advanceNextStarStep(main.getId(), java.util.List.of(any9a.getId()), java.util.List.of());
        assertEquals(15, r15.afterStats().stars());

        var r16 = liberationService.advanceNextStarStep(main.getId(), java.util.List.of(any9b.getId()), java.util.List.of());
        assertEquals(16, r16.afterStats().stars());

        var r17 = liberationService.advanceNextStarStep(main.getId(), java.util.List.of(race9.getId()), java.util.List.of());
        assertEquals(17, r17.afterStats().stars());
        assertTrue(r17.status().readyToLiberate());

        // 17→18★ Linh Nguyệt (MaxLv 360 + mở khóa u_Rune [30111, 30311])
        var bt18 = liberationService.breakthroughNextStar(main.getId());
        assertTrue(bt18.isBreakthrough());
        assertEquals(18, bt18.afterStats().stars());
        assertEquals(360, bt18.afterStats().maxLevel());
        assertEquals(2, bt18.newlyUnlockedRunes().size());
        assertEquals(2, bt18.status().stage());
        assertEquals(0, bt18.status().litCount());

        // Kiểm chứng đột phá 22→23★ Thánh Nhật (MaxLv 390 + nâng u_Rune [30112, 30312])
        OriginalHeroInstance m22 = heroRepo.findById(main.getId()).orElseThrow();
        m22.setStars(22);
        heroRepo.save(m22);
        var bt23 = liberationService.breakthroughNextStar(main.getId());
        assertEquals(23, bt23.afterStats().stars());
        assertEquals(390, bt23.afterStats().maxLevel());
        assertTrue(bt23.status().maxed());
    }

    @Autowired
    private com.academy.arena.service.OriginalRewardService rewardService;

    private OriginalHeroInstance spawnHero(long playerId, long originalHeroId, int stars, int level, int brk) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(originalHeroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(brk);
        h.setShards(0);
        return heroRepo.save(h);
    }
}
