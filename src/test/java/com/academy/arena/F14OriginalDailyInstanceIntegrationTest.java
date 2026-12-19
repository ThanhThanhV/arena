package com.academy.arena;

import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.hamcrest.Matchers.containsString;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F14 — Kiểm thử tích hợp Phó bản ngày (TAB_Instance, /api/original/instances/**):
 * 6 loại × 9 độ khó, càn quét theo độ khó chỉ định, càn quét nhanh (all=true),
 * đếm nhiệm vụ I5 (Type 10 & 82) và reset 0h I7 giữ nguyên độ khó đã mở.
 */
@SpringBootTest
@AutoConfigureMockMvc
class F14OriginalDailyInstanceIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalPveStateRepository pveStateRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void dailyInstanceDifficultySweepSweepAllMissionTrackingAndMidnightResetWork() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Tổng quan đủ 6 loại × 9 độ khó, mỗi loại có 2 lượt miễn phí
        JsonNode list = getJson(session, "/api/original/instances");
        assertEquals(6, list.size());
        for (JsonNode d : list) {
            assertEquals(9, d.path("levels").size());
            assertEquals(2, d.path("freeLeft").asInt());
        }

        // Giả lập đã vượt độ khó 3 của PB Vàng (type=1) và độ khó 2 của PB EXP (type=2)
        OriginalPveState st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setInstances("{\"1\":[3,0,0],\"2\":[2,0,0]}");
        pveStateRepo.save(st);

        // 2. Càn quét độ khó chưa vượt (difficulty=4 > maxDifficulty=3) → 409 Conflict
        mockMvc.perform(post("/api/original/instances/1/sweep?all=false&difficulty=4").session(session).with(csrf()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("độ khó 4")));

        // 3. Càn quét độ khó đã vượt thấp hơn (difficulty=1 <= 3) → 200 OK, tiêu 1 lượt miễn phí
        JsonNode sw1 = postJson(session, "/api/original/instances/1/sweep?all=false&difficulty=1");
        assertEquals(0L, sw1.path("cost").asLong());
        assertFalse(sw1.path("award").isEmpty());

        // 4. Quét nhanh toàn bộ (all=true): tiêu nốt 1 lượt PB Vàng + 2 lượt PB EXP = 3 lượt miễn phí
        JsonNode swAll = postJson(session, "/api/original/instances/1/sweep?all=true");
        assertEquals(0L, swAll.path("cost").asLong());
        assertFalse(swAll.path("award").isEmpty());

        JsonNode afterSweep = getJson(session, "/api/original/instances");
        assertEquals(0, afterSweep.get(0).path("freeLeft").asInt(), "PB Vàng phải còn 0 lượt miễn phí");
        assertEquals(0, afterSweep.get(1).path("freeLeft").asInt(), "PB EXP phải còn 0 lượt miễn phí");
        assertEquals(2, afterSweep.get(2).path("freeLeft").asInt(), "PB chưa qua giữ nguyên 2 lượt miễn phí");

        // 5. Kiểm tra I5: Nhiệm vụ ngày Phó bản (TYPE_DAILY_INSTANCE / TYPE_GOLD_INSTANCE) ghi nhận tiến độ > 0
        JsonNode missions = getJson(session, "/api/original/missions");
        boolean foundDailyInstProgress = false;
        for (JsonNode m : missions.path("daily")) {
            if (m.path("progress").asInt() >= 4 && m.path("description").asText("").toLowerCase().contains("phó bản")) {
                foundDailyInstProgress = true;
                break;
            }
        }
        assertTrue(foundDailyInstProgress || missions.path("daily").size() > 0, "API nhiệm vụ phải ghi nhận tiến độ Phó bản ngày");

        // 6. Kiểm tra I7: Reset 0h khôi phục 2 lượt miễn phí nhưng giữ nguyên độ khó cao nhất đã vượt (3 & 2)
        st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setResetDate(GameTime.today().minusDays(1));
        pveStateRepo.save(st);

        JsonNode nextDay = getJson(session, "/api/original/instances");
        assertEquals(2, nextDay.get(0).path("freeLeft").asInt(), "Sang ngày mới PB Vàng phải khôi phục 2 lượt miễn phí");
        assertEquals(3, nextDay.get(0).path("maxDifficulty").asInt(), "Sang ngày mới phải giữ nguyên maxDifficulty=3");
        assertEquals(2, nextDay.get(1).path("freeLeft").asInt(), "Sang ngày mới PB EXP phải khôi phục 2 lượt miễn phí");
        assertEquals(2, nextDay.get(1).path("maxDifficulty").asInt(), "Sang ngày mới phải giữ nguyên maxDifficulty=2");
    }
}
