package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.ResonanceDtos.ResonanceOverviewDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.ResonanceService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class ResonanceServiceTest {

    @Autowired
    private ResonanceService resonanceService;
    @Autowired
    private PlayerBootstrapService bootstrapService;
    @Autowired
    private com.academy.arena.service.OriginalRewardService rewardService;
    @Autowired
    private PlayerProfileRepository playerRepo;
    @Autowired
    private OriginalHeroInstanceRepository heroRepo;

    @Test
    void computesSixPillarsSyncsAssignedHeroAndRestoresOnRemove() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setGems(2000L);
        playerRepo.save(player);

        // Xóa tướng gốc có sẵn (nếu có) để kiểm tra sạch 7 tướng: 6 trụ + 1 tướng dự bị
        heroRepo.deleteByPlayerId(player.getId());

        long[] heroIds = {11512L, 11513L, 11514L, 21512L, 22513L, 31510L};
        int[] levels = {120, 110, 105, 100, 95, 80};
        for (int i = 0; i < heroIds.length; i++) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(player.getId());
            h.setOriginalHeroId(heroIds[i]);
            h.setLevel(levels[i]);
            h.setBreakthrough(3);
            h.setStars(6);
            h.setShards(0);
            heroRepo.save(h);
        }

        // Tướng thứ 7 cấp 1 (sẽ là ứng viên đặt vào ô Cộng Hưởng)
        OriginalHeroInstance trainee = new OriginalHeroInstance();
        trainee.setPlayerId(player.getId());
        trainee.setOriginalHeroId(31511L);
        trainee.setLevel(1);
        trainee.setBreakthrough(0);
        trainee.setStars(5);
        trainee.setShards(0);
        trainee = heroRepo.save(trainee);

        ResonanceOverviewDto ov = resonanceService.getOverview();
        assertEquals(6, ov.pillarCount());
        assertEquals(80, ov.resonanceLevel(), "Cấp Cộng Hưởng phải bằng cấp thấp nhất trong 6 trụ (80)");
        assertEquals(1, ov.unlockedSlots(), "TAB_Resonance[1] miễn phí, các ô sau mở bằng Đá Cộng Hưởng");
        assertEquals(1, ov.candidates().size());
        assertEquals(trainee.getId(), ov.candidates().get(0).instanceId());

        // Đặt tướng thứ 7 vào ô 0 → đồng bộ cấp lên 80
        ResonanceOverviewDto afterAssign = resonanceService.assignSlot(0, trainee.getId());
        assertEquals(1, afterAssign.usedSlots());
        assertEquals(80, afterAssign.slots().get(0).effectiveLevel());
        OriginalHeroInstance synced = heroRepo.findById(trainee.getId()).orElseThrow();
        assertEquals(80, synced.getLevel());

        // Tháo khỏi ô 0 → hoàn trả đúng cấp gốc 1
        ResonanceOverviewDto afterRemove = resonanceService.removeSlot(0);
        assertEquals(0, afterRemove.usedSlots());
        OriginalHeroInstance restored = heroRepo.findById(trainee.getId()).orElseThrow();
        assertEquals(1, restored.getLevel());
        assertEquals(0, restored.getBreakthrough());

        // Ô 2 cần 40 Đá Cộng Hưởng; không đủ thì không mở được, không trừ Kim Cương
        assertThrows(IllegalStateException.class, () -> resonanceService.unlockNextSlot());
        rewardService.addStack(player.getId(), 1014, 40L);
        ResonanceOverviewDto afterUnlock = resonanceService.unlockNextSlot();
        assertEquals(2, afterUnlock.unlockedSlots());
        assertEquals(0L, afterUnlock.playerResonanceStones());
        assertEquals(2000L, afterUnlock.playerGems());
    }
}
