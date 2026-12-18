package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalGuildCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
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
        "spring.datasource.url=jdbc:h2:mem:orig_guild_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalGuildApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalGuildCatalog guildCatalog;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    @Test
    void catalogMatchesApkTables() {
        assertEquals(20, guildCatalog.guildLevels().size());
        assertEquals(3, guildCatalog.builds().size());
        assertEquals(8, guildCatalog.activeMissions().size());
        assertEquals(50, guildCatalog.memberLevels().size());
        assertEquals(3, guildCatalog.redEnvelopes().size());
        assertEquals(150, guildCatalog.maxCopyChapter());
        assertEquals(10, guildCatalog.bossLevels().size());
        assertEquals(50, guildCatalog.bossRewards().size());
    }

    @Test
    void fullOriginalGuildLoopWorksEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();
        if (heroRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty()) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(50);
            h.setStars(6);
            h.setBreakthrough(2);
            heroRepo.save(h);
        }

        // 1. Before joining guild -> inGuild=false
        JsonNode pre = getJson(session, "/api/original/guild");
        assertFalse(pre.path("inGuild").asBoolean());

        // 2. Create guild via /api/guild/create (top up resources so test covers build, buff & red envelope)
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setGold(Math.max(profile.getGold(), 500_000L));
        profile.setGems(Math.max(profile.getGems(), 5_000L));
        playerRepo.save(profile);
        postJson(session, "/api/guild/create", Map.of("name", "BangTestC9", "bannerIcon", "🔥", "notice", "Test C9"));

        // 3. GET /api/original/guild -> full overview
        JsonNode ov = getJson(session, "/api/original/guild");
        assertTrue(ov.path("inGuild").asBoolean());
        assertEquals("BangTestC9", ov.path("guildName").asText());
        assertEquals(3, ov.path("builds").size());
        assertEquals(8, ov.path("active").path("missions").size());
        assertEquals(3, ov.path("redTypes").size());
        assertEquals(1, ov.path("copy").path("chapter").asInt());
        assertEquals(50, ov.path("boss").path("milestones").size());
        assertFalse(ov.path("logs").isEmpty());

        // 4. Authentic Build tier 1 (20,000 Gold -> +100 contrib 8007, +50 EXP, completes Active Mission #5)
        JsonNode built = postJson(session, "/api/original/guild/build/1", null);
        assertTrue(built.path("overview").path("buildUsedToday").asBoolean());
        assertTrue(built.path("overview").path("contributionOwned").asLong() >= 100L);
        mockMvc.perform(post("/api/original/guild/build/1").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Claim Active Mission #5 (+5 active points)
        JsonNode m5 = postJson(session, "/api/original/guild/active/missions/5/claim", null);
        assertEquals(5, m5.path("overview").path("active").path("activePoints").asInt());

        // 6. Boost PB Guild buff (+50 active mission #1) -> claim mission #1 -> unlocks Member Active Lv.1 (40 pts) -> claim Level 1 chest!
        postJson(session, "/api/original/guild/copies/buff", null);
        JsonNode m1 = postJson(session, "/api/original/guild/active/missions/1/claim", null);
        assertEquals(55, m1.path("overview").path("active").path("activePoints").asInt());
        assertEquals(1, m1.path("overview").path("active").path("memberLevel").asInt());
        assertTrue(m1.path("overview").path("active").path("canClaimLevelReward").asBoolean());
        JsonNode lvRw = postJson(session, "/api/original/guild/active/level-reward/claim", null);
        assertEquals(1, lvRw.path("overview").path("active").path("claimedLevel").asInt());
        assertTrue(lvRw.path("rewards").size() >= 1);

        // 7. Send Red Envelope #32 (Lì Xì Kiểu Mới) and grab it
        JsonNode sent = postJson(session, "/api/original/guild/red/send/32", null);
        assertFalse(sent.path("overview").path("redEnvelopes").isEmpty());
        String envId = sent.path("overview").path("redEnvelopes").get(0).path("id").asText();
        JsonNode grabbed = postJson(session, "/api/original/guild/red/claim/" + envId, null);
        assertTrue(grabbed.path("overview").path("redEnvelopes").get(0).path("claimedByMe").asBoolean());
        mockMvc.perform(post("/api/original/guild/red/claim/" + envId).session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 8. Challenge PB Guild Copy chapter 1 -> runs real battle & deals damage
        JsonNode copyRes = postJson(session, "/api/original/guild/copies/challenge", null);
        assertTrue(copyRes.path("damageDealt").asLong() > 0);
        assertNotNull(copyRes.path("battle").path("events"));
        assertEquals(2, copyRes.path("overview").path("copy").path("attemptsLeft").asInt());

        // 9. Challenge Thủ Lĩnh Guild -> deals >= 20,000 damage -> claim Boss Reward milestone #1!
        JsonNode bossRes = postJson(session, "/api/original/guild/boss/challenge", null);
        assertTrue(bossRes.path("damageDealt").asLong() >= 20000L);
        assertEquals(1, bossRes.path("overview").path("boss").path("attemptsLeft").asInt());
        JsonNode br1 = postJson(session, "/api/original/guild/boss/rewards/1/claim", null);
        assertTrue(br1.path("rewards").size() >= 1);
        mockMvc.perform(post("/api/original/guild/boss/rewards/1/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
