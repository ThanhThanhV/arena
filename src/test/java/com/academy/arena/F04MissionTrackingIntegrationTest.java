package com.academy.arena;

import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.repository.OriginalArenaStateRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalMissionService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F04 — Nhiệm vụ ngày / thành tựu / nhiệm vụ chính: kiểm chứng ghi tiến độ & reset ngày (I5, I7):
 * - Đọc tiến độ từ OriginalArenaState (Type 19 điểm Đấu Trường, Type 20 Top hạng Đấu Trường).
 * - Ghi tiến độ Thần Khí gốc (Type 76 kích hoạt & Type 77 trang bị), PvP max damage (Type 65),
 *   Tốc chiến (Type 4) và reset bộ đếm ngày về 0 khi sang ngày mới (I7).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F04MissionTrackingIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalMissionService missionService;
    @Autowired private OriginalMissionStateRepository missionStateRepo;
    @Autowired private OriginalArenaStateRepository originalArenaRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getOverview(MockHttpSession session) throws Exception {
        String body = mockMvc.perform(get("/api/original/missions").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(body);
    }

    private JsonNode findByType(JsonNode array, int type) {
        for (JsonNode n : array) {
            if (n.path("type").asInt() == type) return n;
        }
        return null;
    }

    @Test
    void tracksOriginalArenaArtifactPvpAndResetsDailyOnNewDay() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Khởi tạo người chơi + nhận tướng hướng dẫn
        mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()))
                .andExpect(status().isOk());
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();

        // 1. Tốc chiến (Type 4) -> tăng tiến độ nhiệm vụ ngày Type 4 & nhiệm vụ chính Type 4
        mockMvc.perform(post("/api/original/chapter/fast").session(session).with(csrf()))
                .andExpect(status().isOk());
        JsonNode afterFast = getOverview(session);
        JsonNode dailyFast = findByType(afterFast.path("daily"), OriginalMissionService.TYPE_FAST_FIGHT);
        assertNotNull(dailyFast);
        assertTrue(dailyFast.path("progress").asInt() >= 1, "Tốc chiến phải tăng tiến độ daily Type 4");

        // 2. OriginalArenaState -> cập nhật điểm 1500 & hạng Top 3 -> Type 19 và Type 20 đều đạt tiến độ
        OriginalArenaState arenaSt = originalArenaRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalArenaState s = new OriginalArenaState();
            s.setPlayerId(playerId);
            return s;
        });
        arenaSt.setScore(1500);
        arenaSt.setPeakScore(1500);
        originalArenaRepo.save(arenaSt);
        missionService.recordBestRank(playerId, OriginalMissionService.TYPE_ARENA_BEST_RANK, 3);
        missionService.recordMaxProgress(playerId, OriginalMissionService.TYPE_PVP_SINGLE_DMG, 1_250_000);

        JsonNode afterArena = getOverview(session);
        JsonNode ach19 = findByType(afterArena.path("achievements"), 19);
        assertNotNull(ach19);
        assertTrue(ach19.path("progress").asInt() >= 1200, "Type 19 phải đọc điểm từ OriginalArenaState (1500 >= 1200)");
        assertTrue(ach19.path("completed").asBoolean());

        JsonNode ach20 = findByType(afterArena.path("achievements"), OriginalMissionService.TYPE_ARENA_BEST_RANK);
        assertNotNull(ach20);
        assertTrue(ach20.path("completed").asBoolean(), "Type 20 Top 10 phải hoàn thành khi đạt hạng 3");

        JsonNode ach65 = findByType(afterArena.path("achievements"), OriginalMissionService.TYPE_PVP_SINGLE_DMG);
        assertNotNull(ach65);
        assertTrue(ach65.path("completed").asBoolean(), "Type 65 phải hoàn thành khi sát thương đơn PvP đạt 1.250.000");

        // 3. Thần Khí gốc: trang bị Thần Khí 1 (đã mở mặc định) -> ghi tiến độ Type 77
        mockMvc.perform(get("/api/original/artifacts").session(session)).andExpect(status().isOk());
        mockMvc.perform(post("/api/original/artifacts/1/equip").session(session).with(csrf()))
                .andExpect(status().isOk());
        JsonNode afterArt = getOverview(session);
        JsonNode mt77 = findByType(afterArt.path("mainTasks"), OriginalMissionService.TYPE_ARTIFACT_EQUIP);
        assertNotNull(mt77);
        assertTrue(mt77.path("completed").asBoolean(), "Trang bị Thần Khí gốc phải hoàn thành MainTask Type 77");

        // 4. I7 Reset ngày: nhận nhiệm vụ đăng nhập (Type 1, id=1) rồi lùi dailyResetDate về hôm qua -> tự reset sôi nổi & bộ đếm ngày
        mockMvc.perform(post("/api/original/missions/daily/1/claim").session(session).with(csrf()))
                .andExpect(status().isOk());
        JsonNode afterClaim = getOverview(session);
        assertTrue(afterClaim.path("dailyEnliven").asInt() > 0);

        var st = missionStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setDailyResetDate(LocalDate.now().minusDays(1));
        missionStateRepo.save(st);

        JsonNode nextDay = getOverview(session);
        assertEquals(0, nextDay.path("dailyEnliven").asInt(), "Sang ngày mới điểm sôi nổi ngày phải reset về 0.");
        JsonNode dailyLoginNextDay = findByType(nextDay.path("daily"), OriginalMissionService.TYPE_LOGIN);
        assertNotNull(dailyLoginNextDay);
        assertFalse(dailyLoginNextDay.path("claimed").asBoolean(), "Sang ngày mới nhiệm vụ ngày phải mở nhận lại.");
    }
}
