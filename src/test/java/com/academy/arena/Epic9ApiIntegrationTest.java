package com.academy.arena;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.Map;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class Epic9ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void questsWelfareVipGiftcodesAndMultiAccountIsolationWorkEndToEnd() throws Exception {
        long suffix = System.nanoTime() % 1_000_000L;
        String userA = "heroA_" + suffix;
        String userB = "heroB_" + suffix;

        // 1. Register Account A on its own session -> check status, logout, wrong password, re-login
        MockHttpSession sessionA = new MockHttpSession();
        MvcResult regARes = mockMvc.perform(post("/api/auth/register")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "username", userA,
                                "password", "secret123",
                                "displayName", "Chiến Binh A " + suffix
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(true))
                .andExpect(jsonPath("$.username").value(userA))
                .andReturn();
        long playerIdA = objectMapper.readTree(regARes.getResponse().getContentAsString()).get("playerId").asLong();

        mockMvc.perform(post("/api/auth/logout").session(sessionA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(false))
                .andExpect(jsonPath("$.guest").value(true));

        MockHttpSession loginFailSession = new MockHttpSession();
        mockMvc.perform(post("/api/auth/login")
                        .session(loginFailSession)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("username", userA, "password", "wrongpass"))))
                .andExpect(status().isBadRequest());

        sessionA = new MockHttpSession();
        mockMvc.perform(post("/api/auth/login")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("username", userA, "password", "secret123"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(true))
                .andExpect(jsonPath("$.playerId").value(playerIdA));

        // 2. Register Account B on a separate session -> verify isolated playerId
        MockHttpSession sessionB = new MockHttpSession();
        MvcResult regBRes = mockMvc.perform(post("/api/auth/register")
                        .session(sessionB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "username", userB,
                                "password", "secret123",
                                "displayName", "Chiến Binh B " + suffix
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(true))
                .andReturn();
        long playerIdB = objectMapper.readTree(regBRes.getResponse().getContentAsString()).get("playerId").asLong();
        assertNotEquals(playerIdA, playerIdB);

        // 3. Account A: 7-Day Newbie Check-in (1x/day -> 2nd fails 409)
        mockMvc.perform(post("/api/welfare/check-in").session(sessionA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.vipExpGained").value(40));
        mockMvc.perform(post("/api/welfare/check-in").session(sessionA))
                .andExpect(status().isConflict());

        // 4. Account A: Giftcode (case-insensitive, duplicate 409, invalid 400) -> reaches VIP 1 (40 + 50 + 120 = 210 >= 100)
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("code", "tanthu2026"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.gems").value(500));
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("code", "TANTHU2026"))))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("code", "BAD_CODE_999"))))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(sessionA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("code", "BAVUONGVIP"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.newVipLevel", greaterThanOrEqualTo(1)));

        // Claim VIP 1 gift once (2nd call 409)
        mockMvc.perform(post("/api/welfare/vip/claim/1").session(sessionA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.gems").value(200));
        mockMvc.perform(post("/api/welfare/vip/claim/1").session(sessionA))
                .andExpect(status().isConflict());

        // Verify VIP 1 +10% AFK bonus gives Account A more quick-battle gold than VIP 0 Account B
        long quickGoldB = objectMapper.readTree(
                mockMvc.perform(post("/api/afk/quick-battle").session(sessionB))
                        .andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        ).get("goldGained").asLong();
        long quickGoldA = objectMapper.readTree(
                mockMvc.perform(post("/api/afk/quick-battle").session(sessionA))
                        .andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        ).get("goldGained").asLong();
        assertTrue(quickGoldA > quickGoldB, "VIP 1 AFK bonus should yield more gold: " + quickGoldA + " vs " + quickGoldB);

        // Verify AFK per-minute rate in /api/state reflects VIP bonus too (goldPerMinA > goldPerMinB)
        long rateB = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(sessionB)).andReturn().getResponse().getContentAsString()
        ).get("afkStatus").get("goldPerMin").asLong();
        long rateA = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(sessionA)).andReturn().getResponse().getContentAsString()
        ).get("afkStatus").get("goldPerMin").asLong();
        assertTrue(rateA > rateB, "VIP 1 goldPerMin in AfkStatusDto should reflect bonus: " + rateA + " vs " + rateB);

        // Verify unauthenticated Guest uses its own profile separate from registered accounts A & B
        long guestPlayerId = objectMapper.readTree(
                mockMvc.perform(get("/api/auth/me")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
        ).get("playerId").asLong();
        assertNotEquals(playerIdA, guestPlayerId);
        assertNotEquals(playerIdB, guestPlayerId);

        // 5. Account A: Quests auto-track AFK, Summon, Battle & allow claiming once
        mockMvc.perform(post("/api/summon").param("count", "1").session(sessionA))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/campaign/battle/1").session(sessionA))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/quests/overview").session(sessionA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.daily", hasSize(6)))
                .andExpect(jsonPath("$.weekly", hasSize(5)))
                .andExpect(jsonPath("$.achievements", hasSize(6)))
                .andExpect(jsonPath("$.daily[?(@.code=='D_AFK')].completed").value(contains(true)))
                .andExpect(jsonPath("$.daily[?(@.code=='D_SUMMON')].completed").value(contains(true)));

        mockMvc.perform(post("/api/quests/claim/D_AFK").session(sessionA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value("D_AFK"))
                .andExpect(jsonPath("$.vipExpGained").value(15));
        mockMvc.perform(post("/api/quests/claim/D_AFK").session(sessionA))
                .andExpect(status().isConflict());

        // Account B's Giftcode & Quests remain isolated (B still untouched on TANTHU2026)
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(sessionB)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("code", "TANTHU2026"))))
                .andExpect(status().isOk());

        // 6. Both Account A & Account B appear together on the shared Arena Leaderboard
        mockMvc.perform(post("/api/arena/challenge/0").session(sessionA))
                .andExpect(status().isOk());
        MvcResult lbResB = mockMvc.perform(get("/api/arena/overview").session(sessionB))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode lbB = objectMapper.readTree(lbResB.getResponse().getContentAsString()).get("leaderboard");
        boolean foundA = false;
        boolean foundB = false;
        for (JsonNode entry : lbB) {
            String name = entry.get("name").asText();
            if (name.contains("Chiến Binh A " + suffix)) foundA = true;
            if (name.contains("Chiến Binh B " + suffix) && entry.get("isPlayer").asBoolean()) foundB = true;
        }
        assertTrue(foundA, "Account A should be visible on Account B's Arena leaderboard");
        assertTrue(foundB, "Account B should be marked isPlayer=true on its own leaderboard");
    }
}
