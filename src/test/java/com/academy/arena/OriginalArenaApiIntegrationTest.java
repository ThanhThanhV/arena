package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalArenaCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:orig_arena_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalArenaApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalArenaCatalog arenaCatalog;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;

    @Test
    void catalogMatchesApkTables() {
        assertEquals(5000, arenaCatalog.fightGround());
        assertEquals(1007, arenaCatalog.ticketItemId());
        assertEquals(8009, arenaCatalog.reputationItemId());
        assertEquals(15, arenaCatalog.ticketBuyCostAmount());
        assertEquals(3, arenaCatalog.freeDailyVip0());
        assertEquals(7, arenaCatalog.timeRewards().size());
        assertEquals(10, arenaCatalog.timeRewards().get(0).battles());
        assertEquals(120, arenaCatalog.timeRewards().get(6).battles());
        assertEquals(12, arenaCatalog.everydayRewards().size());
        assertEquals(12, arenaCatalog.endRewards().size());
        assertEquals(50, arenaCatalog.thumbsup().topNum());
        assertEquals(10, arenaCatalog.thumbsup().limit());
        assertEquals(13901, arenaCatalog.thumbsup().dropId());
    }

    @Test
    void fullOriginalArenaLoopWorksEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Bootstrap state & ensure canonical formation has at least 1 hero
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();
        List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        if (owned.isEmpty()) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(40);
            h.setStars(5);
            h.setBreakthrough(2);
            originalHeroRepo.save(h);
            owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        }

        // 2. GET /api/original/arena -> overview with 4 rivals, 7 chests, 12 daily & season tiers, 3 free attacks, 5 starter tickets
        JsonNode ov = getJson(session, "/api/original/arena");
        assertEquals(1000, ov.path("score").asInt());
        assertEquals(3, ov.path("freeAttemptsLeft").asInt());
        assertEquals(5, ov.path("ticketsOwned").asLong());
        assertEquals(15, ov.path("ticketBuyCostGems").asInt());
        assertEquals(4, ov.path("rivals").size());
        assertEquals(7, ov.path("seasonChests").size());
        assertEquals(12, ov.path("everydayRewards").size());
        assertEquals(12, ov.path("endRewards").size());
        assertTrue(ov.path("leaderboard").size() >= 10);

        String rivalKey = ov.path("rivals").get(0).path("rivalKey").asText();
        assertFalse(rivalKey.isBlank());

        // 3. Inspect rival lineup
        JsonNode rivalInfo = getJson(session, "/api/original/arena/rivals/" + rivalKey);
        assertEquals(rivalKey, rivalInfo.path("rivalKey").asText());
        assertTrue(rivalInfo.path("heroes").size() >= 2);

        // 4. Buy 2 tickets at 15 KC each
        JsonNode bought = postJson(session, "/api/original/arena/tickets/buy?count=2", null);
        assertEquals(7, bought.path("overview").path("ticketsOwned").asLong());

        // 5. Challenge rival -> consumes 1 free attempt, runs real battle, grants TAB_Drop rewards + reputation 8009
        JsonNode fight = postJson(session, "/api/original/arena/challenge/" + rivalKey, null);
        assertNotNull(fight.path("battle").path("events"));
        assertTrue(fight.path("rewards").size() >= 1);
        assertEquals(2, fight.path("overview").path("freeAttemptsLeft").asInt());
        assertEquals(1, fight.path("overview").path("seasonBattleCount").asInt());
        assertTrue(fight.path("overview").path("reputationOwned").asLong() > 0);
        assertEquals(1, fight.path("overview").path("battleLogs").size());

        // 6. Refresh rivals
        JsonNode refreshed = postJson(session, "/api/original/arena/refresh", null);
        assertEquals(4, refreshed.path("rivals").size());

        // 7. Praise Top-50 ranker -> grants Drop 13901 (3,000 Gold), second praise same target blocked (409)
        String targetKey = null;
        for (JsonNode row : ov.path("leaderboard")) {
            if (!row.path("isSelf").asBoolean()) {
                targetKey = row.path("targetKey").asText();
                break;
            }
        }
        assertNotNull(targetKey);
        JsonNode praised = postJson(session, "/api/original/arena/praise/" + targetKey, null);
        assertEquals(9, praised.path("overview").path("praiseLeftToday").asInt());
        assertTrue(praised.path("rewards").size() >= 1);
        mockMvc.perform(post("/api/original/arena/praise/" + targetKey).session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 8. Claim daily rank reward once, second claim blocked (409)
        JsonNode daily = postJson(session, "/api/original/arena/daily-reward/claim", null);
        assertTrue(daily.path("overview").path("dailyRewardClaimed").asBoolean());
        assertTrue(daily.path("rewards").size() >= 1);
        mockMvc.perform(post("/api/original/arena/daily-reward/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 9. Claim season rank reward once, second claim blocked (409)
        JsonNode season = postJson(session, "/api/original/arena/season-reward/claim", null);
        assertTrue(season.path("overview").path("seasonRewardClaimed").asBoolean());
        mockMvc.perform(post("/api/original/arena/season-reward/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 10. Season chest 0 (10 battles) blocked when only 1 battle done
        mockMvc.perform(post("/api/original/arena/season-chests/0/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 11. Update canonical defense lineup
        JsonNode defRes = putJson(session, "/api/original/arena/defense", Map.of(
                "formationPattern", "APK_RING_WIND",
                "slotHeroIds", List.of(owned.get(0).getId())
        ));
        assertEquals("APK_RING_WIND", defRes.path("defense").path("formationPattern").asText());
        assertFalse(defRes.path("defense").path("heroes").isEmpty());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode putJson(MockHttpSession session, String url, Object body) throws Exception {
        MvcResult r = mockMvc.perform(put(url).session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
