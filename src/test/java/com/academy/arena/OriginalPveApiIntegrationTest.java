package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalPveCatalog;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.repository.OriginalPveStateRepository;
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

/** Tháp Vô Tận (TAB_ClimbTower) và Phó bản ngày (TAB_Instance) gốc. */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalPveApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalPveCatalog pve;
    @Autowired private OriginalPveStateRepository stateRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private void ensureTutorialLineup(MockHttpSession session) throws Exception {
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");
    }

    @Test
    void catalogMatchesOriginalTables() {
        assertEquals(1500, pve.maxFloor());
        assertEquals(200001, pve.floor(1).firstDrop());
        assertEquals(210001, pve.floor(1).resDrop());
        assertEquals(20011, pve.floor(1).monsters().get(0).monsterId());
        assertEquals(6, pve.instanceTypes().size());
        assertEquals(9, pve.instances(1).size());
        assertEquals(261001, pve.instances(1).get(0).resDrop());
        assertEquals(2, pve.vip0().towerFreeSweep());
        assertEquals(3, pve.vip0().towerBuySweep());
        assertEquals(java.util.List.of(20, 30, 30, 40, 40, 50), pve.towerSweepPrice());
        assertEquals(2, pve.vip0().instanceFree());
    }

    @Test
    void pveBattleModesRejectAnEmptyCanonicalLineup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").get("profile").get("id").asLong();
        getJson(session, "/api/original/tower");
        mockMvc.perform(post("/api/original/tower/challenge").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.message")
                        .value("Chưa bày trận"));
        mockMvc.perform(post("/api/original/instances/1/challenge/1").session(session).with(csrf()))
                .andExpect(status().isBadRequest());
        OriginalPveState state = stateRepo.findByPlayerId(playerId).orElseThrow();
        state.setTowerFloor(400);
        stateRepo.save(state);
        mockMvc.perform(post("/api/original/purgatory/challenge/1").session(session).with(csrf()))
                .andExpect(status().isBadRequest());
    }

    @Test
    void towerSweepAndInstanceFlow() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long playerId = getJson(s, "/api/state").get("profile").get("id").asLong();
        ensureTutorialLineup(s);
        JsonNode t = getJson(s, "/api/original/tower");
        assertEquals(0, t.get("floor").asInt());
        assertEquals(2, t.get("freeSweepLeft").asInt());
        mockMvc.perform(post("/api/original/tower/sweep").session(s).with(csrf())).andExpect(status().isConflict());

        JsonNode r = postJson(s, "/api/original/tower/challenge");
        assertNotNull(r.get("battle").get("events"));

        // giả lập đã qua 10 tầng: 2 lần càn quét miễn phí rồi mất 20 KC
        OriginalPveState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setTowerFloor(10);
        stateRepo.save(st);
        assertEquals(0, postJson(s, "/api/original/tower/sweep").get("cost").asLong());
        assertEquals(0, postJson(s, "/api/original/tower/sweep").get("cost").asLong());
        JsonNode t2 = getJson(s, "/api/original/tower");
        assertEquals(20, t2.get("nextSweepCost").asLong());
        assertTrue(t2.get("stageClear").get(0).get("claimable").asBoolean() || t2.get("stageClear").get(0).get("param").asInt() > 10);

        JsonNode inst = getJson(s, "/api/original/instances");
        assertEquals(6, inst.size());
        assertEquals(2, inst.get(0).get("freeLeft").asInt());
        mockMvc.perform(post("/api/original/instances/1/challenge/3").session(s).with(csrf())).andExpect(status().isConflict());
        mockMvc.perform(post("/api/original/instances/1/sweep").session(s).with(csrf())).andExpect(status().isConflict());
        JsonNode ic = postJson(s, "/api/original/instances/1/challenge/1");
        if (ic.get("victory").asBoolean()) {
            assertFalse(ic.get("award").isEmpty());
            JsonNode sw = postJson(s, "/api/original/instances/1/sweep");
            assertFalse(sw.get("award").isEmpty());
            mockMvc.perform(post("/api/original/instances/1/sweep").session(s).with(csrf())).andExpect(status().isConflict());
        }
    }

    @Test
    void purgatoryGateStarsSweepAndBuy() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long playerId = getJson(s, "/api/state").get("profile").get("id").asLong();
        ensureTutorialLineup(s);
        JsonNode pg = getJson(s, "/api/original/purgatory");
        assertFalse(pg.get("open").asBoolean());
        assertEquals(400, pg.get("openTowerFloor").asInt());
        assertEquals(600, pg.get("maxLayer").asInt());
        mockMvc.perform(post("/api/original/purgatory/challenge/1").session(s).with(csrf())).andExpect(status().isConflict());

        OriginalPveState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setTowerFloor(400);
        stateRepo.save(st);
        JsonNode r = postJson(s, "/api/original/purgatory/challenge/1");
        assertEquals(3, r.get("starResults").size());
        mockMvc.perform(post("/api/original/purgatory/challenge/5").session(s).with(csrf())).andExpect(status().isConflict());

        st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setPurLayer(3);
        st.setPurStars("{\"1\":3,\"2\":3,\"3\":3,\"4\":1}");
        stateRepo.save(st);
        assertEquals(2, getJson(s, "/api/original/purgatory").get("count").asInt());
        postJson(s, "/api/original/purgatory/sweep");
        postJson(s, "/api/original/purgatory/sweep");
        mockMvc.perform(post("/api/original/purgatory/sweep").session(s).with(csrf())).andExpect(status().isConflict());
        assertEquals(20, postJson(s, "/api/original/purgatory/buy").get("cost").asLong());
        postJson(s, "/api/original/purgatory/sweep");

        JsonNode after = getJson(s, "/api/original/purgatory");
        assertEquals(10, after.get("totalStars").asInt());
        JsonNode star = postJson(s, "/api/original/purgatory/star-reward/1/1");
        assertFalse(star.get("award").isEmpty());
        mockMvc.perform(post("/api/original/purgatory/star-reward/1/1").session(s).with(csrf())).andExpect(status().isConflict());
        mockMvc.perform(post("/api/original/purgatory/star-reward/1/2").session(s).with(csrf())).andExpect(status().isConflict());
    }
}
