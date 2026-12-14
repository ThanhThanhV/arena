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

/** Demo cơ chế: hệ Hỗn Loạn (tướng mẫu CHA_KAOS) và Skin tướng (skin mẫu của Lyra). */
@SpringBootTest
@AutoConfigureMockMvc
class DemoMechanicsApiIntegrationTest {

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

    private static JsonNode heroByCode(JsonNode state, String code) {
        for (JsonNode h : state.get("heroes")) {
            if (code.equals(h.get("templateCode").asText())) return h;
        }
        return null;
    }

    @Test
    void chaosHeroGrantAndCoreOnlySystems() throws Exception {
        MockHttpSession s = new MockHttpSession();
        getJson(s, "/api/state");
        JsonNode pull = postJson(s, "/api/dev/grant-hero/CHA_KAOS");
        assertEquals("CHAOS", pull.get("faction").asText());
        assertNotNull(heroByCode(getJson(s, "/api/state"), "CHA_KAOS"));

        // Hỗn Loạn không có Tháp hệ và không có Triệu hồi hệ
        assertEquals(5, getJson(s, "/api/pve/overview").get("factionTowers").size());
        mockMvc.perform(post("/api/faction-summon?faction=CHAOS&count=1").session(s).with(csrf()))
                .andExpect(status().isBadRequest());
    }

    @Test
    void buyEquipAndRemoveSkin() throws Exception {
        MockHttpSession s = new MockHttpSession();
        getJson(s, "/api/state");
        postJson(s, "/api/dev/grant-hero/MAG_LYRA");
        long heroId = heroByCode(getJson(s, "/api/state"), "MAG_LYRA").get("id").asLong();

        JsonNode list = getJson(s, "/api/heroes/" + heroId + "/skins");
        assertEquals(1, list.get("skins").size());
        String code = list.get("skins").get(0).get("code").asText();
        mockMvc.perform(post("/api/heroes/" + heroId + "/skins/" + code + "/equip").session(s).with(csrf()))
                .andExpect(status().isConflict());

        JsonNode bought = postJson(s, "/api/heroes/" + heroId + "/skins/" + code + "/buy");
        assertTrue(bought.get("skins").get(0).get("owned").asBoolean());
        assertEquals(code, bought.get("equippedCode").asText());
        JsonNode hero = heroByCode(getJson(s, "/api/state"), "MAG_LYRA");
        assertEquals(code, hero.get("skinCode").asText());
        assertFalse(hero.get("skinFilter").asText().isEmpty());
        mockMvc.perform(post("/api/heroes/" + heroId + "/skins/" + code + "/buy").session(s).with(csrf()))
                .andExpect(status().isConflict());

        JsonNode off = postJson(s, "/api/heroes/" + heroId + "/skins/DEFAULT/equip");
        assertTrue(off.get("equippedCode").isNull());
        mockMvc.perform(post("/api/heroes/" + heroId + "/skins/SKIN_KAEL_CRIMSON/buy").session(s).with(csrf()))
                .andExpect(status().isBadRequest());
    }
}
