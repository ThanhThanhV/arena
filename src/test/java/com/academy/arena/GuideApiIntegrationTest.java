package com.academy.arena;

import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuideService;
import com.academy.arena.service.GuideService.GuideStateDto;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class GuideApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode putJson(MockHttpSession session, String url, Object body) throws Exception {
        return objectMapper.readTree(mockMvc.perform(put(url)
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void guideApiLifecycleToggleCompleteResetAndValidation() throws Exception {
        MockHttpSession sessionA = new MockHttpSession();
        MockHttpSession sessionB = new MockHttpSession();

        // 1. Trạng thái mặc định trên phiên mới
        JsonNode init = getJson(sessionA, "/api/guide");
        assertTrue(init.path("serverEnabled").asBoolean());
        assertTrue(init.path("playerEnabled").asBoolean());
        assertTrue(init.path("effectiveEnabled").asBoolean());
        assertEquals(0, init.path("completedFeatures").size());

        // 2. Đánh dấu hoàn thành từng chức năng (chuẩn hóa chữ thường + idempotent)
        JsonNode c1 = postJson(sessionA, "/api/guide/complete/City");
        assertEquals(1, c1.path("completedFeatures").size());
        assertEquals("city", c1.path("completedFeatures").get(0).asText());

        JsonNode c2 = postJson(sessionA, "/api/guide/complete/hero_bag");
        assertEquals(2, c2.path("completedFeatures").size());
        assertEquals("hero_bag", c2.path("completedFeatures").get(1).asText());

        JsonNode cDup = postJson(sessionA, "/api/guide/complete/CITY");
        assertEquals(2, cDup.path("completedFeatures").size(), "Lặp lại cùng featureKey không được tạo trùng");

        // 3. Từ chối featureKey không hợp lệ -> HTTP 400
        mockMvc.perform(post("/api/guide/complete/bad!key").session(sessionA).with(csrf()))
                .andExpect(status().isBadRequest());
        String tooLong = "a".repeat(41);
        mockMvc.perform(post("/api/guide/complete/" + tooLong).session(sessionA).with(csrf()))
                .andExpect(status().isBadRequest());

        // 4. Tắt hướng dẫn của người chơi -> effectiveEnabled = false, giữ nguyên danh sách đã hoàn thành
        JsonNode disabled = putJson(sessionA, "/api/guide/enabled", Map.of("enabled", false));
        assertTrue(disabled.path("serverEnabled").asBoolean());
        assertFalse(disabled.path("playerEnabled").asBoolean());
        assertFalse(disabled.path("effectiveEnabled").asBoolean());
        assertEquals(2, disabled.path("completedFeatures").size());

        // Thiếu trường enabled -> HTTP 400
        mockMvc.perform(put("/api/guide/enabled")
                        .session(sessionA)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isBadRequest());

        // 5. Cô lập giữa hai phiên người chơi
        JsonNode otherInit = getJson(sessionB, "/api/guide");
        assertTrue(otherInit.path("playerEnabled").asBoolean());
        assertEquals(0, otherInit.path("completedFeatures").size());

        // 6. Bật lại + Reset xem lại từ đầu
        JsonNode reEnabled = putJson(sessionA, "/api/guide/enabled", Map.of("enabled", true));
        assertTrue(reEnabled.path("effectiveEnabled").asBoolean());

        JsonNode afterReset = postJson(sessionA, "/api/guide/reset");
        assertTrue(afterReset.path("playerEnabled").asBoolean());
        assertTrue(afterReset.path("effectiveEnabled").asBoolean());
        assertEquals(0, afterReset.path("completedFeatures").size());

        // Xác nhận bền vững qua lần GET sau
        JsonNode reloaded = getJson(sessionA, "/api/guide");
        assertTrue(reloaded.path("effectiveEnabled").asBoolean());
        assertEquals(0, reloaded.path("completedFeatures").size());
    }

    @Test
    @Transactional
    void serverDisabledSwitchOverridesPlayerPreference() {
        GuideService serverOffGuide = new GuideService(bootstrapService, playerRepo, false);
        GuideStateDto enabledByPlayer = serverOffGuide.setPlayerEnabled(true);
        assertFalse(enabledByPlayer.serverEnabled());
        assertTrue(enabledByPlayer.playerEnabled());
        assertFalse(enabledByPlayer.effectiveEnabled(),
                "Khi academy.guide.enabled=false trên server, effectiveEnabled phải luôn false");

        GuideStateDto marked = serverOffGuide.markCompleted("summon");
        assertFalse(marked.effectiveEnabled());
        assertTrue(marked.completedFeatures().contains("summon"));

        GuideStateDto reset = serverOffGuide.resetCompleted();
        assertEquals(List.of(), reset.completedFeatures());
    }
}
