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

import static org.hamcrest.Matchers.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class GameApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void fullCoreLoopEndpointsWork() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Thymeleaf root page
        mockMvc.perform(get("/").session(session))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("battleCanvas")));

        // 2. Initial state on isolated guest session
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.profile.username").value("Học Viên #01"))
                .andExpect(jsonPath("$.heroes", hasSize(greaterThanOrEqualTo(4))))
                .andExpect(jsonPath("$.formationSlots", hasSize(5)))
                .andExpect(jsonPath("$.formationPatterns", hasSize(6)))
                .andExpect(jsonPath("$.stages", hasSize(15)))
                .andExpect(jsonPath("$.equipments", hasSize(greaterThanOrEqualTo(6))))
                .andExpect(jsonPath("$.artifacts", hasSize(3)))
                .andReturn();

        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long firstHeroId = stateJson.get("heroes").get(0).get("id").asLong();
        int startShards = stateJson.get("heroes").get(0).get("shards").asInt();
        long eq0Id = stateJson.get("equipments").get(0).get("id").asLong();
        long eq1Id = stateJson.get("equipments").get(1).get("id").asLong();
        long eq2Id = stateJson.get("equipments").get(2).get("id").asLong();

        // 3. Claim AFK rewards
        mockMvc.perform(post("/api/afk/claim").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.goldGained", greaterThan(0)));

        // 4. Level up hero & buy shards + star up
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/level-up").param("times", "2").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level", greaterThanOrEqualTo(7)));

        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/buy-shards").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shards").value(startShards + 25));
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/buy-shards").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shards").value(startShards + 50));
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/star-up").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars", greaterThanOrEqualTo(4)));

        // 5. Equipment equip, enhance, unequip-safe forge (+0 prioritized over +2 unequipped)
        mockMvc.perform(post("/api/equipment/" + eq0Id + "/equip").param("heroId", String.valueOf(firstHeroId)).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equippedHeroId").value(firstHeroId));
        mockMvc.perform(post("/api/equipment/" + eq2Id + "/enhance").param("times", "2").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.enhanceLevel").value(2));
        mockMvc.perform(post("/api/equipment/" + eq1Id + "/forge").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.grade").value("BLUE"));
        mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equipments[?(@.id==" + eq2Id + ")].enhanceLevel", hasItem(2)));

        // 6. Artifacts unlock, equip, upgrade
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/unlock").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unlocked").value(true));
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/equip").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equipped").value(true));
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/upgrade").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value(2));

        // 7. Update formation (5-slot 3x3 geometric ARROW 1-2-2 formation with only firstHeroId deployed)
        String formationBody = """
                {
                  "pattern": "ARROW",
                  "slots": [
                    {"slotIndex": 0, "heroInstanceId": %d},
                    {"slotIndex": 1, "heroInstanceId": null},
                    {"slotIndex": 2, "heroInstanceId": null},
                    {"slotIndex": 3, "heroInstanceId": null},
                    {"slotIndex": 4, "heroInstanceId": null}
                  ]
                }
                """.formatted(firstHeroId);
        MvcResult formRes = mockMvc.perform(put("/api/formation")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(formationBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.profile.formationPattern").value("ARROW"))
                .andExpect(jsonPath("$.formationSlots[0].gridCell").value(1))
                .andReturn();

        JsonNode afterFormJson = objectMapper.readTree(formRes.getResponse().getContentAsString());
        long undeployedHeroId = -1;
        for (JsonNode h : afterFormJson.get("heroes")) {
            if (h.get("id").asLong() != firstHeroId) {
                undeployedHeroId = h.get("id").asLong();
                break;
            }
        }
        mockMvc.perform(post("/api/heroes/" + undeployedHeroId + "/dismantle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.soulCoinsGained", greaterThan(0)));

        // 8. Summon x10
        mockMvc.perform(post("/api/summon").param("count", "10").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pulls", hasSize(10)));

        // 9. Battle Stage 1 & malformed JSON error handler
        mockMvc.perform(post("/api/campaign/battle/1").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageNumber").value(1))
                .andExpect(jsonPath("$.events", hasSize(greaterThan(0))));

        mockMvc.perform(put("/api/formation")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{invalid-json"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message", not(emptyString())));
    }

    @Test
    void heroBreakthroughAndResetRefundInvestmentFlowWorks() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode initialState = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session))
                        .andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        );
        long heroId = initialState.get("heroes").get(0).get("id").asLong();

        // Reach the Tier 1 level cap, then advance one tier.
        mockMvc.perform(post("/api/heroes/" + heroId + "/level-up")
                        .param("times", "20").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value(20));

        mockMvc.perform(post("/api/heroes/" + heroId + "/breakthrough").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tier").value(2));

        JsonNode beforeReset = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session))
                        .andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        ).get("profile");

        mockMvc.perform(post("/api/heroes/" + heroId + "/reset").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value(1))
                .andExpect(jsonPath("$.tier").value(1));

        JsonNode afterReset = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session))
                        .andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        ).get("profile");

        org.junit.jupiter.api.Assertions.assertTrue(afterReset.get("gold").asLong() > beforeReset.get("gold").asLong());
        org.junit.jupiter.api.Assertions.assertTrue(afterReset.get("heroExp").asLong() > beforeReset.get("heroExp").asLong());
        org.junit.jupiter.api.Assertions.assertTrue(afterReset.get("breakthroughStones").asLong()
                > beforeReset.get("breakthroughStones").asLong());
    }

    @Test
    void heroCodexReturnsAll16HeroesAndClaimsFirstTimeGemRewards() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.codex", hasSize(16)))
                .andReturn();

        JsonNode root = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long gemsBefore = root.get("profile").get("gems").asLong();
        String claimableCode = null;
        long expectedReward = 0L;
        String unownedCode = null;
        for (JsonNode c : root.get("codex")) {
            if (c.get("canClaimReward").asBoolean() && claimableCode == null) {
                claimableCode = c.get("templateCode").asText();
                expectedReward = c.get("rewardGems").asLong();
            }
            if (!c.get("owned").asBoolean() && unownedCode == null) {
                unownedCode = c.get("templateCode").asText();
            }
        }
        org.junit.jupiter.api.Assertions.assertNotNull(claimableCode, "Starter profile must have claimable codex entry");
        org.junit.jupiter.api.Assertions.assertNotNull(unownedCode, "Starter profile must have unowned codex entries");

        // Claim first-time reward for owned hero
        mockMvc.perform(post("/api/codex/claim/" + claimableCode).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.templateCode").value(claimableCode))
                .andExpect(jsonPath("$.gemsGained").value(expectedReward))
                .andExpect(jsonPath("$.totalGems").value(gemsBefore + expectedReward));

        // Duplicate claim must be rejected (IllegalStateException -> 409 Conflict)
        mockMvc.perform(post("/api/codex/claim/" + claimableCode).session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Claiming unowned hero must be rejected (IllegalStateException -> 409 Conflict)
        mockMvc.perform(post("/api/codex/claim/" + unownedCode).session(session).with(csrf()))
                .andExpect(status().isConflict());
    }
}
