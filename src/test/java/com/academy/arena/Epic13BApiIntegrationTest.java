package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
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

/** Epic 13 phần B (BL-63): cấu hình client, thưởng online, nhiệm vụ chính, hộp thư, thông tin cá nhân. */
@SpringBootTest
@AutoConfigureMockMvc
class Epic13BApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void clientConfigOnlineMailMainQuestAndProfile() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long id = getJson(s, "/api/state").get("profile").get("id").asLong();

        JsonNode cfg = getJson(s, "/api/client-config");
        assertTrue(cfg.get("testMode").asBoolean(), "Bộ test chạy test-mode");
        assertTrue(cfg.get("unlocks").size() >= 5);

        // Thưởng online: chưa đủ 5 phút → 409; đặt 6 phút → nhận mốc 0
        JsonNode on = postJson(s, "/api/online/heartbeat");
        assertEquals(5, on.get("tiers").size());
        mockMvc.perform(post("/api/online/claim/0").session(s).with(csrf())).andExpect(status().isConflict());
        PlayerProfile p = playerRepo.findById(id).orElseThrow();
        p.setOnlineDate(LocalDate.now());
        p.setOnlineSeconds(6 * 60);
        playerRepo.save(p);
        JsonNode claimed = postJson(s, "/api/online/claim/0");
        assertTrue(claimed.get("tiers").get(0).get("claimed").asBoolean());

        // Hộp thư: 3 thư, nhận tất cả → không còn thư chưa nhận
        JsonNode mail = getJson(s, "/api/mail");
        assertEquals(3, mail.get("mails").size());
        long gems = getJson(s, "/api/state").get("profile").get("gems").asLong();
        JsonNode all = postJson(s, "/api/mail/claim-all");
        assertEquals(0, all.get("unclaimed").asInt());
        assertEquals(gems + 700, getJson(s, "/api/state").get("profile").get("gems").asLong());
        mockMvc.perform(post("/api/mail/WELCOME/claim").session(s).with(csrf())).andExpect(status().isConflict());

        // Nhiệm vụ chính 1: vượt ải 1-1
        JsonNode mq = getJson(s, "/api/main-quest");
        assertEquals(0, mq.get("index").asInt());
        mockMvc.perform(post("/api/main-quest/claim").session(s).with(csrf())).andExpect(status().isConflict());
        p = playerRepo.findById(id).orElseThrow();
        p.setHighestClearedStage(1);
        playerRepo.save(p);
        JsonNode next = postJson(s, "/api/main-quest/claim");
        assertEquals(1, next.get("index").asInt());

        // Thông tin cá nhân & tôn hiệu (cấp tướng hướng dẫn gốc 12516 trước khi mở thẻ cá nhân)
        getJson(s, "/api/original-heroes/collection");
        JsonNode card = getJson(s, "/api/profile-card");
        assertEquals("NEWBIE", card.get("titleCode").asText());
        assertTrue(card.get("showcase").size() > 0);
        mockMvc.perform(post("/api/profile-card/title/OVERLORD").session(s).with(csrf())).andExpect(status().isConflict());
    }
}
