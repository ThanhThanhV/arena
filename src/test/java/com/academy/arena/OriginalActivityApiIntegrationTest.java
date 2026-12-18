package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalActivityCatalog;
import com.academy.arena.domain.entity.OriginalActivityState;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalMissionState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalActivityStateRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:orig_activity_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalActivityApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalActivityCatalog activityCatalog;
    @Autowired private OriginalActivityStateRepository activityStateRepo;
    @Autowired private OriginalCampaignStateRepository campaignRepo;
    @Autowired private OriginalPveStateRepository pveRepo;
    @Autowired private OriginalMissionStateRepository missionRepo;
    @Autowired private FriendshipRepository friendshipRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    @Test
    void catalogMatchesApkTables() {
        assertEquals(32, activityCatalog.hunterTiers().size());
        assertEquals(125, activityCatalog.hunterMissions().size());
        assertEquals(8, activityCatalog.eightDays().size());
        assertEquals(30, activityCatalog.warPass().tiers().size());
        assertEquals(31514L, activityCatalog.eightDay(2).heroId());
        assertEquals(24511L, activityCatalog.eightDay(8).heroId());
    }

    @Test
    void hunterLicenseEightDaysAndWarPassWorkEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();

        // Top up gems for War Pass Elite & buy-level
        PlayerProfile me = playerRepo.findById(playerId).orElseThrow();
        me.setGems(Math.max(me.getGems(), 5_000L));
        playerRepo.save(me);

        // 1. GET /api/original/activity -> initial overview
        JsonNode ov = getJson(session, "/api/original/activity");
        assertEquals(1, ov.path("hunter").path("level").asInt());
        assertEquals("Sơ Tâm Giả", ov.path("hunter").path("title").asText());
        assertEquals(4, ov.path("hunter").path("currentMissions").size());
        assertEquals(1, ov.path("eightDays").path("daysUnlocked").asInt());
        assertEquals(30, ov.path("warPass").path("tiers").size());

        // 2. Claim 8-Day Login Day 1 (+100 War Pass EXP -> reaches Lv.1), Day 2 locked -> 409
        JsonNode d1 = postJson(session, "/api/original/activity/eight-days/1/claim");
        assertTrue(d1.path("rewards").size() >= 1);
        assertEquals(1, d1.path("overview").path("warPass").path("level").asInt());
        mockMvc.perform(post("/api/original/activity/eight-days/2/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Advance startDate by 1 day -> unlock Day 2 (Asuna 5★, heroId=31514) & claim
        OriginalActivityState st = activityStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setEightDaysStartDate(GameTime.today().minusDays(1));
        activityStateRepo.save(st);
        long heroesBefore = heroRepo.findByPlayerIdOrderByIdAsc(playerId).size();
        JsonNode d2 = postJson(session, "/api/original/activity/eight-days/2/claim");
        assertEquals("Asuna", d2.path("grantedHeroName").asText());
        assertEquals(heroesBefore + 1, heroRepo.findByPlayerIdOrderByIdAsc(playerId).size());

        // 3. Complete all 4 Tier-1 Hunter License missions (10011 stage 76, 10012 risks 3, 10013 friend 1, 10024 tower 25)
        OriginalCampaignState cs = campaignRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalCampaignState c = new OriginalCampaignState();
            c.setPlayerId(playerId);
            c.setBoxAwardAt(java.time.Instant.now());
            return c;
        });
        cs.setLevelId(80);
        campaignRepo.save(cs);

        OriginalPveState pve = pveRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalPveState p = new OriginalPveState();
            p.setPlayerId(playerId);
            return p;
        });
        pve.setTowerFloor(30);
        pveRepo.save(pve);

        OriginalMissionState ms = missionRepo.findByPlayerId(playerId).orElseGet(() -> new OriginalMissionState(playerId));
        ms.setLifetimeCountersJson("{\"9\":3}");
        missionRepo.save(ms);

        friendshipRepo.save(new Friendship(playerId, 999999L, Friendship.ACCEPTED));

        for (int mid : new int[]{10011, 10012, 10013, 10024}) {
            JsonNode mr = postJson(session, "/api/original/activity/hunter/missions/" + mid + "/claim");
            assertTrue(mr.path("rewards").size() >= 1);
        }

        // Level up Hunter License 1 -> 2 (+150 Diamonds from TAB_MainQuest[1])
        JsonNode lvUp = postJson(session, "/api/original/activity/hunter/level-up");
        assertEquals(2, lvUp.path("overview").path("hunter").path("level").asInt());
        assertEquals(1, lvUp.path("rewards").size());

        // 4. War Pass: unlock Elite (1280 KC, +200 EXP), buy +1 level (100 KC), claim-all!
        JsonNode elite = postJson(session, "/api/original/activity/war-pass/unlock-elite");
        assertTrue(elite.path("overview").path("warPass").path("eliteUnlocked").asBoolean());
        int lvBeforeBuy = elite.path("overview").path("warPass").path("level").asInt();
        JsonNode bought = postJson(session, "/api/original/activity/war-pass/buy-level");
        assertEquals(lvBeforeBuy + 1, bought.path("overview").path("warPass").path("level").asInt());
        JsonNode claimedAll = postJson(session, "/api/original/activity/war-pass/claim-all");
        assertTrue(claimedAll.path("rewards").size() >= 2);
        assertEquals(0, claimedAll.path("overview").path("warPass").path("claimableCount").asInt());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(post(url).session(session).with(csrf())).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
