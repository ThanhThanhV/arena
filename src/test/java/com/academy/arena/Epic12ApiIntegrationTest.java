package com.academy.arena;

import com.academy.arena.domain.entity.ArenaProfile;
import com.academy.arena.repository.ArenaProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Epic 12 (BL-54, BL-56, BL-58): trận treo máy, Tiệm làm mới theo giờ, Đấu Trường (vé, lịch sử, rương mùa, làm mới). */
@SpringBootTest
@AutoConfigureMockMvc
class Epic12ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private ArenaProfileRepository arenaRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void idleBattleIsViewOnlyAndDoesNotChangeProgress() throws Exception {
        MockHttpSession s = new MockHttpSession();
        JsonNode before = getJson(s, "/api/state").get("profile");
        JsonNode report = getJson(s, "/api/campaign/idle-battle");
        assertTrue(report.get("events").size() > 0);
        assertTrue(report.get("initialUnits").size() > 0);
        JsonNode after = getJson(s, "/api/state").get("profile");
        assertEquals(before.get("highestClearedStage").asInt(), after.get("highestClearedStage").asInt());
        assertEquals(before.get("gold").asLong(), after.get("gold").asLong());
    }

    @Test
    void shopFreeRefreshTokensAndDiscountTags() throws Exception {
        MockHttpSession s = new MockHttpSession();
        JsonNode shop = getJson(s, "/api/shop");
        assertEquals(5, shop.get("freeRefreshTokens").asInt());
        assertEquals(100, shop.get("maxDailyRefreshes").asInt());
        assertTrue(shop.get("generalOffers").get(0).has("discountPct"));
        long gems = getJson(s, "/api/state").get("profile").get("gems").asLong();

        JsonNode r = postJson(s, "/api/shop/refresh");
        assertEquals(4, r.get("freeRefreshTokens").asInt());
        assertTrue(r.get("secondsToNextFreeRefresh").asLong() > 0);
        assertEquals(gems, getJson(s, "/api/state").get("profile").get("gems").asLong(), "Lượt miễn phí không trừ Kim Cương");
    }

    @Test
    void arenaTicketsHistorySeasonChestAndRefresh() throws Exception {
        MockHttpSession s = new MockHttpSession();
        JsonNode ov = getJson(s, "/api/arena/overview");
        assertEquals(3, ov.get("dailyAttemptsLimit").asInt());
        assertEquals(0, ov.get("challengeTickets").asInt());
        assertFalse(ov.get("skipUnlocked").asBoolean());
        assertEquals(7, ov.get("seasonChests").size());
        String firstName = ov.get("opponents").get(0).get("name").asText();
        assertTrue(ov.get("opponents").get(0).get("heroAssetKeys").size() > 0);

        JsonNode refreshed = postJson(s, "/api/arena/refresh");
        assertNotEquals(firstName, refreshed.get("opponents").get(0).get("name").asText());

        // Hết 3 lượt miễn phí → cần vé
        for (int i = 0; i < 3; i++) {
            postJson(s, "/api/arena/challenge/0");
        }
        mockMvc.perform(post("/api/arena/challenge/0").session(s).with(csrf())).andExpect(status().isConflict());
        JsonNode bought = postJson(s, "/api/arena/tickets/buy?count=1");
        assertEquals(1, bought.get("challengeTickets").asInt());
        postJson(s, "/api/arena/challenge/1");
        JsonNode afterTicket = getJson(s, "/api/arena/overview");
        assertEquals(0, afterTicket.get("challengeTickets").asInt());
        assertEquals(4, afterTicket.get("history").size());
        assertEquals(4, afterTicket.get("seasonBattles").asInt());

        // Rương mùa đấu: chưa đủ 10 trận → 409; đủ → nhận được 1 lần
        mockMvc.perform(post("/api/arena/season-chest/0/claim").session(s).with(csrf())).andExpect(status().isConflict());
        long pid = getJson(s, "/api/state").get("profile").get("id").asLong();
        ArenaProfile arena = arenaRepo.findByPlayerId(pid).orElseThrow();
        arena.setSeasonBattles(10);
        arenaRepo.save(arena);
        JsonNode claimed = postJson(s, "/api/arena/season-chest/0/claim");
        assertTrue(claimed.get("seasonChests").get(0).get("claimed").asBoolean());
        mockMvc.perform(post("/api/arena/season-chest/0/claim").session(s).with(csrf())).andExpect(status().isConflict());
    }
}
