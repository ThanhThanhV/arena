package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalMissionCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalMissionDtos.MissionClaimResultDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionOverviewDto;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalMissionService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalMissionServiceTest {

    @Autowired
    private OriginalMissionCatalog catalog;
    @Autowired
    private OriginalMissionService missionService;
    @Autowired
    private PlayerBootstrapService bootstrapService;
    @Autowired
    private PlayerProfileRepository playerRepo;

    @Test
    void loadsCanonicalMissionTables() {
        assertEquals(13, catalog.daily().size());
        assertEquals(4, catalog.dailyActive().size());
        assertEquals(356, catalog.achievements().size());
        assertEquals(57, catalog.mainTasks().size());
        assertEquals(38, catalog.achievementsByGroup().size());
    }

    @Test
    void claimsDailyMissionActiveChestAndLevelAchievement() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setPlayerLevel(15);
        playerRepo.save(player);

        // Nhiệm vụ ngày #1 (Đăng nhập) luôn sẵn sàng; tăng thêm lượt triệu hồi (#2) & tốc chiến (#4) để đủ mốc 25 sôi nổi
        missionService.recordDailyProgress(player.getId(), 2, 3);
        missionService.recordDailyProgress(player.getId(), 4, 5);

        MissionOverviewDto ov = missionService.getOverview();
        assertEquals(13, ov.daily().size());
        assertEquals(4, ov.dailyActive().size());
        assertEquals(38, ov.achievements().size());

        // Nhận nhiệm vụ #1 (+5), #2 (+10), #4 (+15) => 30 điểm sôi nổi >= mốc 25
        MissionClaimResultDto c1 = missionService.claimDaily(1);
        assertEquals(5, c1.dailyEnliven());
        assertFalse(c1.award().isEmpty());
        assertThrows(IllegalStateException.class, () -> missionService.claimDaily(1));

        missionService.claimDaily(2);
        MissionClaimResultDto c4 = missionService.claimDaily(4);
        assertEquals(30, c4.dailyEnliven());

        // Mở rương sôi nổi mốc 25 (id=1)
        MissionClaimResultDto chest = missionService.claimDailyActive(1);
        assertFalse(chest.award().isEmpty());
        assertThrows(IllegalStateException.class, () -> missionService.claimDailyActive(1));

        // Thành tựu cấp Lv10 (id=1, group=1) sẵn sàng vì playerLevel=15
        MissionClaimResultDto ach1 = missionService.claimAchievement(1);
        assertFalse(ach1.award().isEmpty());

        // Sau khi nhận id=1, group 1 tự chuyển sang mốc kế tiếp (id=2: đạt Lv15)
        MissionOverviewDto after = missionService.getOverview();
        var group1 = after.achievements().stream().filter(a -> a.groupId() == 1).findFirst().orElseThrow();
        assertEquals(2, group1.id());
        assertTrue(group1.claimable());
    }
}
