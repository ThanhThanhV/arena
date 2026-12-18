package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog;
import com.academy.arena.domain.entity.OriginalMissionState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.OriginalMissionDtos.MissionClaimResultDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionItemDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionOverviewDto;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalCampaignService;
import com.academy.arena.service.OriginalHeroCollectionService;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalHeroSummonService;
import com.academy.arena.service.OriginalMissionService;
import com.academy.arena.service.OriginalPveService;
import com.academy.arena.service.OriginalShopExtrasService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.util.GameTime;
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
    @Autowired
    private OriginalMissionStateRepository missionStateRepo;
    @Autowired
    private OriginalPveStateRepository originalPveStateRepo;
    @Autowired
    private OriginalCampaignService campaignService;
    @Autowired
    private OriginalHeroCollectionService collectionService;
    @Autowired
    private OriginalHeroFormationService formationService;
    @Autowired
    private OriginalHeroLoadoutService loadoutService;
    @Autowired
    private com.academy.arena.repository.OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired
    private OriginalHeroSummonService summonService;
    @Autowired
    private OriginalShopExtrasService shopExtrasService;
    @Autowired
    private OriginalPveService pveService;
    @Autowired
    private OriginalEquipmentCatalog equipmentCatalog;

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
        // Đồng thời nhiệm vụ chính tuyến #23 (type=78: Nhận 1 lần thưởng Thành tựu) phải mở khóa
        MissionOverviewDto after = missionService.getOverview();
        var group1 = after.achievements().stream().filter(a -> a.groupId() == 1).findFirst().orElseThrow();
        assertEquals(2, group1.id());
        assertTrue(group1.claimable());
        var claimAchMain = after.mainTasks().stream().filter(m -> m.id() == 23).findFirst().orElseThrow();
        assertTrue(claimAchMain.claimable());
    }

    @Test
    void gameplayActionsAdvanceOriginalMissionsAndLifetimeSurvivesDailyReset() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setGold(10_000_000L);
        player.setGems(100_000L);
        player.setSummonTickets(20);
        playerRepo.save(player);

        // Đảm bảo có đội hình canonical (Angewomon) đủ cấp thắng chắc ải 1 (không phụ thuộc RNG bạo kích khi không có aura Duel Disk legacy)
        collectionService.getCollection();
        formationService.getFormation();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(player.getId()).forEach(h -> {
            if (h.getLevel() < 15) {
                h.setLevel(15);
                originalHeroRepo.save(h);
            }
        });

        // 1. Đánh ải 1 chính tuyến -> nhiệm vụ chính tuyến #1 (type=68: Vượt ải 1) hoàn thành & nhận thưởng đúng Dropid
        var stageRes = campaignService.challenge(1);
        assertTrue(stageRes.victory());
        MissionOverviewDto afterStage = missionService.getOverview();
        MissionItemDto mtStage1 = afterStage.mainTasks().stream().filter(m -> m.id() == 1).findFirst().orElseThrow();
        assertTrue(mtStage1.claimable());
        MissionClaimResultDto stageClaim = missionService.claimMainTask(1);
        assertFalse(stageClaim.award().isEmpty());

        // 2. Tốc chiến -> Daily #4 (type=4) +1 và MainTask #10 (type=4: Tác chiến nhanh 1 lần) hoàn thành
        campaignService.fast();

        // 3. Chế tạo 1 trang bị -> Daily #11 (type=21) hoàn thành & nhận thưởng được ngay
        int equipConfigId = equipmentCatalog.getAll().get(0).configId();
        loadoutService.craftEquipment(equipConfigId);

        // 4. Làm mới Tiệm gốc -> Daily #13 (type=58) +1
        shopExtrasService.refreshShop(1);

        // 5. Triệu hồi cao cấp 1 lần -> Daily #2 (type=2) +1 và MainTask #3 (type=67) hoàn thành
        summonService.summon(SummonBanner.PREMIUM, 1);

        // 6. Càn quét Tháp Vô Tận gốc (towerFloor=10) -> Achievement #50 (type=46) sẵn sàng & Daily #5 (type=5) +1
        OriginalPveState pveState = originalPveStateRepo.findByPlayerId(player.getId())
                .orElseGet(() -> {
                    OriginalPveState s = new OriginalPveState();
                    s.setPlayerId(player.getId());
                    return s;
                });
        pveState.setTowerFloor(10);
        originalPveStateRepo.save(pveState);
        pveService.towerSweep();

        MissionOverviewDto ov = missionService.getOverview();
        assertEquals(1, ov.daily().stream().filter(d -> d.id() == 2).findFirst().orElseThrow().progress());
        assertEquals(1, ov.daily().stream().filter(d -> d.id() == 4).findFirst().orElseThrow().progress());
        assertEquals(1, ov.daily().stream().filter(d -> d.id() == 5).findFirst().orElseThrow().progress());
        assertTrue(ov.daily().stream().filter(d -> d.id() == 11).findFirst().orElseThrow().claimable());
        assertEquals(1, ov.daily().stream().filter(d -> d.id() == 13).findFirst().orElseThrow().progress());
        assertTrue(ov.mainTasks().stream().filter(m -> m.id() == 3).findFirst().orElseThrow().claimable());
        assertTrue(ov.mainTasks().stream().filter(m -> m.id() == 10).findFirst().orElseThrow().claimable());
        assertTrue(ov.mainTasks().stream().filter(m -> m.id() == 13).findFirst().orElseThrow().claimable());
        assertTrue(ov.achievements().stream().filter(a -> a.id() == 50).findFirst().orElseThrow().claimable());

        // Nhận thưởng Daily #11 (Ghép trang bị)
        assertFalse(missionService.claimDaily(11).award().isEmpty());

        // 7. Giả lập qua ngày mới: daily counter reset về 0, nhưng lifetime counter cho MainTask vẫn giữ nguyên
        OriginalMissionState st = missionStateRepo.findByPlayerId(player.getId()).orElseThrow();
        st.setDailyResetDate(GameTime.today().minusDays(1));
        missionStateRepo.save(st);

        MissionOverviewDto nextDay = missionService.getOverview();
        assertEquals(0, nextDay.daily().stream().filter(d -> d.id() == 11).findFirst().orElseThrow().progress());
        assertFalse(nextDay.daily().stream().filter(d -> d.id() == 11).findFirst().orElseThrow().claimed());
        assertTrue(nextDay.mainTasks().stream().filter(m -> m.id() == 13).findFirst().orElseThrow().claimable());
    }
}
