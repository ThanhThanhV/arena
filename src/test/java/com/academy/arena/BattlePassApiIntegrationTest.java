package com.academy.arena;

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

/** BL-64: Chiến Lệnh — mua cấp, nhận thưởng Thường/Cao cấp, XP từ trận chiến. */
@SpringBootTest
@AutoConfigureMockMvc
class BattlePassApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void buyLevelClaimFreeAndPremiumAndBattleXp() throws Exception {
        MockHttpSession s = new MockHttpSession();
        getJson(s, "/api/state");

        JsonNode p = getJson(s, "/api/battle-pass");
        assertEquals(0, p.get("level").asInt());
        assertEquals(30, p.get("levels").size());
        assertFalse(p.get("premium").asBoolean());
        mockMvc.perform(post("/api/battle-pass/claim/1").session(s).with(csrf())).andExpect(status().isConflict());

        JsonNode bought = postJson(s, "/api/battle-pass/buy-level").get("pass");
        assertEquals(1, bought.get("level").asInt());
        assertEquals(1, bought.get("claimable").asInt());

        long goldBefore = getJson(s, "/api/state").get("profile").get("gold").asLong();
        JsonNode claimed = postJson(s, "/api/battle-pass/claim/1").get("pass");
        assertTrue(claimed.get("levels").get(0).get("freeClaimed").asBoolean());
        assertTrue(getJson(s, "/api/state").get("profile").get("gold").asLong() > goldBefore, "Cấp 1 Thường thưởng Vàng");
        mockMvc.perform(post("/api/battle-pass/claim/1").session(s).with(csrf())).andExpect(status().isConflict());
        mockMvc.perform(post("/api/battle-pass/claim/1?premium=true").session(s).with(csrf())).andExpect(status().isConflict());

        JsonNode prem = postJson(s, "/api/battle-pass/unlock-premium").get("pass");
        assertTrue(prem.get("premium").asBoolean());
        assertEquals(1, prem.get("claimable").asInt());
        JsonNode all = postJson(s, "/api/battle-pass/claim-all").get("pass");
        assertEquals(0, all.get("claimable").asInt());
        assertTrue(all.get("levels").get(0).get("premiumClaimed").asBoolean());
        mockMvc.perform(post("/api/battle-pass/claim-all").session(s).with(csrf())).andExpect(status().isConflict());

        postJson(s, "/api/campaign/battle/1");
        JsonNode after = getJson(s, "/api/battle-pass");
        assertEquals(2, after.get("battleXpToday").asInt());
        assertEquals(102, after.get("totalXp").asInt());
    }
}
