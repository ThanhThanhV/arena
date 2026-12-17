package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.BatchDismantleResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.ActionResultDto;
import com.academy.arena.dto.OriginalHeroUploadDtos.OverviewDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroAwakeningService;
import com.academy.arena.service.OriginalHeroUploadService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalHeroUploadServiceTest {

    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalHeroUploadService uploadService;
    @Autowired private OriginalHeroAwakeningService awakeningService;

    private OriginalHeroInstance addHero(Long playerId, long heroId, int stars, int level) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(0);
        h.setShards(0);
        return heroRepo.save(h);
    }

    @Test
    void starterTestModeGrantsOneBillionCoreResources() {
        PlayerProfile p = bootstrapService.createNewPlayerProfile("Test1B");
        long billion = PlayerBootstrapService.STARTER_RESOURCE_AMOUNT;
        assertEquals(billion, p.getGold());
        assertEquals(billion, p.getGems());
        assertEquals(billion, p.getHeroExp());
        assertEquals(billion, p.getBreakthroughStones());
        assertEquals(billion, p.getSoulCoins());
        assertEquals(billion, p.getTalentEssence());
        assertEquals(billion, p.getSigilShards());
        assertEquals(billion, p.getSummonTickets());
    }

    @Test
    void heroUploadDailyGiftAchievementAndRebornFlow() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        addHero(p.getId(), 12516L, 5, 1); // giữ lại 1 tướng
        OriginalHeroInstance h1 = addHero(p.getId(), 11512L, 5, 1); // có trong TAB_HeroSoul (score = 50)
        OriginalHeroInstance h2 = addHero(p.getId(), 11514L, 5, 1); // score = 50

        ActionResultDto up = uploadService.uploadHeroes(List.of(h1.getId(), h2.getId()));
        assertEquals(100, up.totalScore());

        OverviewDto ov = uploadService.getOverview();
        assertEquals(100, ov.totalScore());
        assertEquals(2, ov.uploadedCount());
        assertEquals(1, ov.currentTierId());
        assertTrue(ov.dailyGiftAvailable());
        assertTrue(ov.achievements().get(0).claimable());

        ActionResultDto daily = uploadService.claimDailyGift();
        assertFalse(daily.award().isEmpty());
        assertThrows(IllegalStateException.class, () -> uploadService.claimDailyGift());

        ActionResultDto ach = uploadService.claimAchievement(1);
        assertFalse(ach.award().isEmpty());
        assertThrows(IllegalStateException.class, () -> uploadService.claimAchievement(1));

        long gemsBefore = playerRepo.findById(p.getId()).orElseThrow().getGems();
        ActionResultDto reborn = uploadService.rebornHero(0);
        assertEquals(50, reborn.totalScore());
        assertEquals(gemsBefore - 30, playerRepo.findById(p.getId()).orElseThrow().getGems());
    }

    @Test
    void batchDismantleRefundsAndPreservesLastHero() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance keep = addHero(p.getId(), 12516L, 5, 1);
        OriginalHeroInstance d1 = addHero(p.getId(), 11512L, 5, 10);
        OriginalHeroInstance d2 = addHero(p.getId(), 11514L, 5, 1);

        BatchDismantleResultDto preview = awakeningService.previewBatchDismantle(List.of(d1.getId(), d2.getId()));
        assertEquals(2, preview.dismantledCount());
        assertTrue(preview.refund().goldRefunded() > 0);
        assertTrue(preview.refund().soulCoinsRefunded() > 0);

        BatchDismantleResultDto res = awakeningService.batchDismantle(List.of(d1.getId(), d2.getId()));
        assertEquals(2, res.dismantledCount());
        assertTrue(heroRepo.findById(keep.getId()).isPresent());
        assertTrue(heroRepo.findById(d1.getId()).isEmpty());
        assertTrue(heroRepo.findById(d2.getId()).isEmpty());
    }

    @Test
    void lockedHeroCannotBeUploadedToHeroUploadHall() {
        PlayerProfile p = bootstrapService.getOrCreateDefaultPlayer();
        addHero(p.getId(), 12516L, 5, 1);
        OriginalHeroInstance locked = addHero(p.getId(), 11512L, 5, 1);
        locked.setLocked(true);
        heroRepo.save(locked);

        assertThrows(IllegalStateException.class, () -> uploadService.uploadHeroes(List.of(locked.getId())));
        assertTrue(heroRepo.findById(locked.getId()).isPresent());
        assertTrue(uploadService.getOverview().eligible().stream().noneMatch(e -> e.instanceId() == locked.getId()));
    }
}
