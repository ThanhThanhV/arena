package com.academy.arena;

import com.academy.arena.domain.entity.OriginalBattleVideo;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoActionDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.VideoFeedDto;
import com.academy.arena.repository.OriginalBattleVideoRepository;
import com.academy.arena.repository.OriginalVideoUserStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroAcquisitionService;
import com.academy.arena.service.OriginalPveService;
import com.academy.arena.service.OriginalVideoService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F37 — Video phát lại trận (P2):
 * kiểm chứng TAB_ReVideo (3/3000/30/20/20), tự ghi replay Phó Bản Ngày (INSTANCE — I14),
 * lọc nearLevel (±30), cooldown chia sẻ 10s + chặn GUILD khi chưa có Guild (TAB_Describe[435/1424]),
 * chấm đỏ hasRedDot (I8) và dọn sạch dữ liệu Guest (I10).
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f37_video_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=60",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F37OriginalVideoIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private OriginalHeroAcquisitionService acquisitionService;
    @Autowired private OriginalPveService pveService;
    @Autowired private OriginalVideoService videoService;
    @Autowired private OriginalBattleVideoRepository videoRepo;
    @Autowired private OriginalVideoUserStateRepository userStateRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void f37DailyInstanceRecordsReplayAndEnforcesFiltersShareCooldownAndRedDot() throws Exception {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        acquisitionService.grantTutorialFirstSummon();

        // 1. Khiêu chiến Phó Bản Ngày (type=1, difficulty=1) → tự lưu replay category="INSTANCE" (I14)
        pveService.instanceChallenge(1, 1);

        VideoFeedDto instFeed = videoService.getFeed("INSTANCE", false);
        assertThat(instFeed.videos()).isNotEmpty();
        assertThat(instFeed.videos().get(0).category()).isEqualTo("INSTANCE");
        assertThat(instFeed.videos().get(0).categoryLabel()).isEqualTo("Phó Bản");
        assertThat(instFeed.reportLevelRange()).isEqualTo(30);
        assertThat(instFeed.hasRedDot()).isTrue();
        assertThat(instFeed.hasGuild()).isFalse();

        Long vid = instFeed.videos().get(0).id();

        // 2. Lọc nearLevel=true (±30 cấp chuẩn TAB_ReVideo.Reportlevel=30) hoạt động qua REST API
        mockMvc.perform(get("/api/original/videos").param("tab", "ALL").param("nearLevel", "true"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.reportLevelRange").value(30))
                .andExpect(jsonPath("$.hasRedDot").value(true))
                .andExpect(jsonPath("$.videos[0].id").value(vid));

        // 3. Chưa có Guild → chia sẻ lên GUILD bị chặn đúng thông báo TAB_Describe[435]
        assertThatThrownBy(() -> videoService.shareVideo(vid, "GUILD"))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("Chưa có Guild");

        // 4. Chia sẻ WORLD thành công, bấm liên tiếp trong 10s bị chặn cooldown TAB_Describe[1424]
        VideoActionDto shared = videoService.shareVideo(vid, "WORLD");
        assertThat(shared.video().sharesCount()).isEqualTo(1);
        assertThatThrownBy(() -> videoService.shareVideo(vid, "WORLD"))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("Chia sẻ quá nhiều lần");

        // 5. Thích trận duy nhất → nhận +3.000 Vàng và tắt chấm đỏ hasRedDot (không còn trận chưa thích)
        VideoActionDto liked = videoService.likeVideo(vid);
        assertThat(liked.goldRewarded()).isEqualTo(3000L);
        VideoFeedDto afterLike = videoService.getFeed("ALL", false);
        assertThat(afterLike.hasRedDot()).isFalse();
    }

    @Test
    void f37GuestCleanupPurgesVideoTables() {
        MockHttpSession session = new MockHttpSession();
        PlayerProfile guest = bootstrapService.createNewPlayerProfile("GuestVideoCleanup");
        Long guestId = guest.getId();

        OriginalBattleVideo v = new OriginalBattleVideo();
        v.setOwnerPlayerId(guestId);
        v.setOwnerName("GuestVideoCleanup");
        v.setOwnerLevel(10);
        v.setEnemyName("Bot");
        v.setCategory("ARENA");
        v.setModeTitle("Đấu Trường");
        v.setVictory(true);
        v.setTotalRounds(2);
        v.setAtkTeamJson("[]");
        v.setDefTeamJson("[]");
        v.setReportJson("{}");
        videoRepo.save(v);

        assertThat(videoRepo.findTop30ByOwnerPlayerIdOrderByIdDesc(guestId)).hasSize(1);
        assertThat(guestCleanupService.purgeOrphanGuest(guestId)).isTrue();
        assertThat(videoRepo.findTop30ByOwnerPlayerIdOrderByIdDesc(guestId)).isEmpty();
        assertThat(userStateRepo.findByPlayerId(guestId)).isEmpty();
        assertThat(playerRepo.findById(guestId)).isEmpty();
        assertThat(session.isInvalid()).isFalse();
    }
}
