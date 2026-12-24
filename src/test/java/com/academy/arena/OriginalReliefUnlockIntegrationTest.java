package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalMissionService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.OriginalSupportVehicleService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Mở khóa Viện Quân: cấp 90 + 4 nhiệm vụ TAB_SupportTask; cường hóa Chiến Xa từ cấp 130 (TAB_GlobleValue[10353]). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalReliefUnlockIntegrationTest {

    private static final String API = "/api/original/support-vehicle";

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository players;
    @Autowired private OriginalHeroInstanceRepository heroes;
    @Autowired private OriginalSupportStateRepository states;
    @Autowired private OriginalPveStateRepository pveStates;
    @Autowired private OriginalMissionService missions;
    @Autowired private OriginalRewardService rewards;
    @Autowired private OriginalSupportVehicleService vehicles;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    private ResultActions send(MockHttpServletRequestBuilder r) throws Exception {
        return mvc.perform(r.session(session).with(csrf()));
    }

    private JsonNode ok(MockHttpServletRequestBuilder r) throws Exception {
        return mapper.readTree(send(r).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private void edit(java.util.function.Consumer<PlayerProfile> change) {
        PlayerProfile p = players.findById(playerId).orElseThrow();
        change.accept(p);
        players.save(p);
    }

    private long hero(long originalId) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(originalId);
        h.setLevel(20);
        h.setStars(5);
        h.setBreakthrough(0);
        h.setShards(0);
        return heroes.save(h).getId();
    }

    private MockHttpServletRequestBuilder lineup(long main, Long relief) {
        return put("/api/original-heroes/formation").contentType(MediaType.APPLICATION_JSON).content("""
                {"pattern":"APK_RING_WIND","slots":[{"slotIndex":0,"originalHeroInstanceId":%d}],"reliefOriginalHeroInstanceId":%s}
                """.formatted(main, relief));
    }

    @BeforeEach
    void newPlayer() throws Exception {
        playerId = ok(get("/api/state")).path("profile").path("id").asLong();
    }

    @Test
    void fourTasksAtLevel90OpenTheReliefSlot() throws Exception {
        long main = hero(12516L);
        long relief = hero(11512L);

        // Dưới cấp 90: chưa hiện nhiệm vụ, không nhận thưởng, không xếp được Viện Quân
        edit(p -> p.setPlayerLevel(89));
        JsonNode low = ok(get(API + "/relief-unlock"));
        assertFalse(low.path("unlocked").asBoolean());
        assertEquals(90, low.path("needLevel").asInt());
        assertTrue(low.path("tasks").isEmpty());
        send(post(API + "/relief-unlock/1/claim")).andExpect(status().isConflict());
        send(lineup(main, relief)).andExpect(status().isConflict());
        ok(lineup(main, null));
        assertNull(vehicles.buildCombatSpec(playerId), "chưa mở khóa thì trong trận không có Chiến Xa");

        // Cấp 90: đủ 4 nhiệm vụ, chưa cái nào xong
        edit(p -> p.setPlayerLevel(90));
        JsonNode tasks = ok(get(API + "/relief-unlock")).path("tasks");
        assertEquals(4, tasks.size());
        int[] targets = {100, 300, 305, 10};
        for (int i = 0; i < 4; i++) {
            assertEquals(targets[i], tasks.get(i).path("target").asInt());
            assertFalse(tasks.get(i).path("claimable").asBoolean());
            assertEquals(8002, tasks.get(i).path("rewardItemId").asInt());
            assertEquals(50, tasks.get(i).path("rewardCount").asInt());
            send(post(API + "/relief-unlock/" + (i + 1) + "/claim")).andExpect(status().isConflict());
        }
        send(post(API + "/relief-unlock/5/claim")).andExpect(status().is4xxClientError());

        edit(p -> { p.setPlayerLevel(100); p.setHighestClearedStage(305); });
        OriginalPveState pve = pveStates.findByPlayerId(playerId).orElseGet(() -> { var s = new OriginalPveState(); s.setPlayerId(playerId); return s; });
        pve.setTowerFloor(300);
        pveStates.save(pve);
        missions.recordProgress(playerId, OriginalMissionService.TYPE_FACTION_SUMMON, 10);
        long gems = players.findById(playerId).orElseThrow().getGems();
        for (int id = 1; id <= 4; id++) {
            JsonNode r = ok(post(API + "/relief-unlock/" + id + "/claim"));
            assertEquals(id == 4, r.path("opened").asBoolean());
            assertEquals(gems + 50L * id, players.findById(playerId).orElseThrow().getGems());
            assertEquals(50, r.path("award").get(0).path("count").asInt());
            send(post(API + "/relief-unlock/" + id + "/claim")).andExpect(status().isConflict()); // không nhận hai lần
            if (id < 4) send(lineup(main, relief)).andExpect(status().isConflict());
        }
        assertTrue(ok(get(API)).path("reliefUnlocked").asBoolean());
        assertEquals(relief, ok(lineup(main, relief)).path("reliefOriginalHeroInstanceId").asLong());
        assertNotNull(vehicles.buildCombatSpec(playerId));
    }

    @Test
    void vehicleNeedsLevel130AndAnOpenSlot() throws Exception {
        ok(get(API));
        rewards.addStack(playerId, OriginalSupportVehicleService.ITEM_HARMONY_STONE, 5_000);
        edit(p -> { p.setPlayerLevel(130); p.setGold(100_000_000L); });
        send(post(API + "/strengthen")).andExpect(status().isConflict()); // đủ cấp nhưng chưa mở khóa

        OriginalSupportState st = states.findByPlayerId(playerId).orElseThrow();
        st.unlockRelief();
        states.save(st);
        edit(p -> p.setPlayerLevel(129));
        assertFalse(ok(get(API)).path("canStrengthen").asBoolean());
        String body = send(post(API + "/strengthen")).andExpect(status().isConflict()).andReturn().getResponse()
                .getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
        assertTrue(body.contains("Cấp 130 có thể cường hóa"), body);
        send(post(API + "/reform")).andExpect(status().isConflict());

        edit(p -> p.setPlayerLevel(130));
        assertEquals(1, ok(post(API + "/strengthen")).path("strengLevel").asInt());
    }

    /** Tài khoản đã xếp Viện Quân từ trước vẫn mở, kể cả sau khi rút tướng ra. */
    @Test
    void accountsAlreadyUsingReliefStayOpen() throws Exception {
        long main = hero(12516L);
        long relief = hero(11512L);
        ok(get(API));
        OriginalSupportState st = states.findByPlayerId(playerId).orElseThrow();
        st.setReliefOriginalHeroInstanceId(relief);
        states.save(st);
        assertTrue(ok(get(API)).path("reliefUnlocked").asBoolean());
        ok(lineup(main, null));
        assertNull(states.findByPlayerId(playerId).orElseThrow().getReliefOriginalHeroInstanceId());
        assertTrue(ok(get(API)).path("reliefUnlocked").asBoolean());
        ok(lineup(main, relief));
    }
}
