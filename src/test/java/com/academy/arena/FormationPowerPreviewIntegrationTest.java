package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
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

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Lực chiến màn Bày Trận (preview) phải trùng totalTeamPower ở màn hình chính. */
@SpringBootTest
@AutoConfigureMockMvc
class FormationPowerPreviewIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;

    private JsonNode json(org.springframework.test.web.servlet.ResultActions r) throws Exception {
        return objectMapper.readTree(r.andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    @Test
    void previewPowerEqualsMainScreenTeamPowerForSameLineup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long hero1 = json(mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf())))
                .path("instanceId").asLong();
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        OriginalHeroInstance second = new OriginalHeroInstance();
        second.setPlayerId(playerId);
        second.setOriginalHeroId(41514L);
        second.setLevel(30);
        second.setStars(6);
        second.setBreakthrough(1);
        second.setShards(0);
        long hero2 = originalHeroRepo.save(second).getId();

        OriginalHeroInstance relief = new OriginalHeroInstance();
        relief.setPlayerId(playerId);
        relief.setOriginalHeroId(11512L);
        relief.setLevel(25);
        relief.setStars(5);
        relief.setBreakthrough(0);
        relief.setShards(0);
        long reliefId = originalHeroRepo.save(relief).getId();

        // Màn Bày Trận luôn nạp Tiếp Ứng trước khi xem lực chiến; lần nạp đầu tạo sẵn Tiếp Ứng 101 cho tài khoản mới
        json(mockMvc.perform(get("/api/original/support").session(session)));

        String payload = """
                {"pattern":"APK_RING_WIND","slots":[
                  {"slotIndex":0,"originalHeroInstanceId":%d},
                  {"slotIndex":3,"originalHeroInstanceId":%d}],
                 "reliefOriginalHeroInstanceId":%d}
                """.formatted(hero2, hero1, reliefId);

        JsonNode preview = json(mockMvc.perform(post("/api/original-heroes/formation/preview-power")
                .session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON).content(payload)));
        long previewPower = preview.path("totalPower").asLong();
        assertTrue(previewPower > 0);
        assertEquals(2, preview.path("slots").size());
        assertTrue(preview.path("reliefCombatPower").asLong() > 0,
                "Viện Quân phải được tính lực chiến riêng trong preview");
        long sum = 0;
        for (JsonNode s : preview.path("slots")) sum += s.path("combatPower").asLong();
        assertEquals(previewPower, sum + preview.path("reliefCombatPower").asLong(),
                "Tổng lực chiến preview phải gồm cả tướng Viện Quân");

        json(mockMvc.perform(put("/api/original-heroes/formation").session(session).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(payload)));
        long mainPower = json(mockMvc.perform(get("/api/state").session(session))).path("totalTeamPower").asLong();
        assertEquals(mainPower, previewPower, "Màn bày trận và màn hình chính phải cùng một lực chiến");
    }

    /** UILine.lua haveSameConfig: Viện Quân không được là bản sao của tướng đang ra trận. */
    @Test
    void reliefWithSameHeroAsMainTeamIsRejected() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long hero1 = json(mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf())))
                .path("instanceId").asLong();
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        OriginalHeroInstance copy = new OriginalHeroInstance();
        copy.setPlayerId(playerId);
        copy.setOriginalHeroId(originalHeroRepo.findById(hero1).orElseThrow().getOriginalHeroId());
        copy.setLevel(1);
        copy.setStars(5);
        copy.setBreakthrough(0);
        copy.setShards(0);
        long copyId = originalHeroRepo.save(copy).getId();
        mockMvc.perform(put("/api/original-heroes/formation").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content("""
                        {"pattern":"APK_RING_WIND","slots":[{"slotIndex":2,"originalHeroInstanceId":%d}],
                         "reliefOriginalHeroInstanceId":%d}
                        """.formatted(hero1, copyId)))
                .andExpect(status().is4xxClientError());
    }
}
