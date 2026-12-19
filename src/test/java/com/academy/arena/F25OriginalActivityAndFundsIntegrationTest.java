package com.academy.arena;

import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.OriginalActivityState;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalActivityStateRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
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

import java.time.Instant;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f25_activity_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F25OriginalActivityAndFundsIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalActivityStateRepository activityStateRepo;
    @Autowired private OriginalCampaignStateRepository campaignRepo;
    @Autowired private OriginalPveStateRepository pveRepo;
    @Autowired private OriginalMissionStateRepository missionRepo;
    @Autowired private FriendshipRepository friendshipRepo;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void multiFundsHunterHooksRoleHeadsAndGuestCleanupWorkEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();

        // Top up Diamonds & set Campaign/Tower/Hades progress for all 3 Funds
        PlayerProfile me = playerRepo.findById(playerId).orElseThrow();
        me.setGems(10_000L);
        me.setGold(500_000L);
        playerRepo.save(me);

        OriginalCampaignState cs = campaignRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalCampaignState c = new OriginalCampaignState();
            c.setPlayerId(playerId);
            c.setBoxAwardAt(Instant.now());
            return c;
        });
        cs.setLevelId(60); // Reaches Campaign Fund milestones 1 (10), 2 (25), 3 (50)
        campaignRepo.save(cs);

        OriginalPveState pve = pveRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalPveState p = new OriginalPveState();
            p.setPlayerId(playerId);
            return p;
        });
        pve.setTowerFloor(40); // Reaches Tower Fund milestones 1 (15), 2 (35)
        pve.setPurLayer(3);    // Reaches Hades Fund milestones 1, 2, 3
        pveRepo.save(pve);

        // 1. Trigger Hunter I5 hooks: World Chat (104), Gold Buy (114), Shop Diamond Buy (57 + 106), Incoming Friend (80)
        mockMvc.perform(post("/api/chat")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of("channel", "WORLD", "content", "Xin chao F25!"))))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/original/gold/buy/1").session(session).with(csrf()))
                .andExpect(status().isOk());

        JsonNode spiritShop = getJson(session, "/api/original/shop/1");
        int diamondGoodsId = -1;
        long diamondGoodsPrice = 0;
        for (JsonNode g : spiritShop.path("goods")) {
            if (g.path("priceItemId").asInt() == 8002 && !g.path("soldOut").asBoolean()) {
                diamondGoodsId = g.path("goodsId").asInt();
                diamondGoodsPrice = g.path("priceAmount").asLong();
                break;
            }
        }
        assertTrue(diamondGoodsId > 0, "Shop 1 must have a Diamond-priced item");
        mockMvc.perform(post("/api/original/shop/1/buy/" + diamondGoodsId).session(session).with(csrf()))
                .andExpect(status().isOk());

        // Incoming accepted friendship (friendId == playerId) must count for Hunter type 80
        friendshipRepo.save(new Friendship(888888L, playerId, Friendship.ACCEPTED));

        String lifeJson = missionRepo.findByPlayerId(playerId).orElseThrow().getLifetimeCountersJson();
        JsonNode life = mapper.readTree(lifeJson);
        assertTrue(life.path("104").asLong() >= 1, "World chat must increment counter 104");
        assertTrue(life.path("114").asLong() >= 1, "Gold buy must increment counter 114");
        assertTrue(life.path("57").asLong() >= 1, "Shop buy must increment counter 57");
        assertTrue(life.path("106").asLong() >= diamondGoodsPrice, "Shop Diamond spend must increment counter 106");

        // 2. Inspect overview: 3 Fund tracks + Hunter type 80 progress >= 1 + red dots
        JsonNode ov = getJson(session, "/api/original/activity");
        assertEquals(3, ov.path("funds").size());
        assertTrue(ov.path("fundClaimableCount").asInt() >= 8, "3 Campaign + 2 Tower + 3 Hades free milestones claimable");
        assertTrue(ov.path("totalRedDots").asInt() >= 8);
        JsonNode mFriend = null;
        for (JsonNode m : ov.path("hunter").path("currentMissions")) {
            if (m.path("type").asInt() == 80) mFriend = m;
        }
        assertNotNull(mFriend);
        assertTrue(mFriend.path("completed").asBoolean(), "Incoming ACCEPTED friendship must complete Hunter mission type 80");

        // 3. Test Lệnh Bài Hades (Luật 55): free claim, duplicate 409, locked elite 409, unlock elite (980 KC), claim-all
        mockMvc.perform(post("/api/original/activity/funds/HADES/claim/1?track=elite").session(session).with(csrf()))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/original/activity/funds/HADES/claim/4?track=free").session(session).with(csrf()))
                .andExpect(status().isConflict());

        JsonNode hadesFree1 = postJson(session, "/api/original/activity/funds/HADES/claim/1?track=free");
        assertFalse(hadesFree1.path("rewards").isEmpty());
        mockMvc.perform(post("/api/original/activity/funds/HADES/claim/1?track=free").session(session).with(csrf()))
                .andExpect(status().isConflict());

        long gemsBeforeUnlock = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode unlocked = postJson(session, "/api/original/activity/funds/HADES/unlock-elite");
        assertEquals(gemsBeforeUnlock - 980L, playerRepo.findById(playerId).orElseThrow().getGems());
        assertTrue(findFund(unlocked.path("overview"), "HADES").path("eliteUnlocked").asBoolean());

        JsonNode hadesAll = postJson(session, "/api/original/activity/funds/HADES/claim-all");
        assertTrue(hadesAll.path("rewards").size() >= 2);
        assertEquals(0, findFund(hadesAll.path("overview"), "HADES").path("claimableCount").asInt());

        // Claim-all on CAMPAIGN & TOWER free milestones too
        JsonNode campAll = postJson(session, "/api/original/activity/funds/CAMPAIGN/claim-all");
        assertEquals(0, findFund(campAll.path("overview"), "CAMPAIGN").path("claimableCount").asInt());
        JsonNode towerAll = postJson(session, "/api/original/activity/funds/TOWER/claim-all");
        assertEquals(0, findFund(towerAll.path("overview"), "TOWER").path("claimableCount").asInt());

        // Verify TYPE_WAR_PASS_CLAIM (93) recorded in OriginalMissionService (I5)
        JsonNode lifeAfter = mapper.readTree(missionRepo.findByPlayerId(playerId).orElseThrow().getLifetimeCountersJson());
        assertTrue(lifeAfter.path("93").asLong() >= 10, "Fund claims must record TYPE_WAR_PASS_CLAIM (93)");

        // 4. Verify TAB_RoleHead[104, 105, 106] unlocked by Hunter License level (1★ Lv.11, 2★ Lv.21, 3★ Lv.31)
        OriginalActivityState actSt = activityStateRepo.findByPlayerId(playerId).orElseThrow();
        actSt.setHunterLevel(31);
        activityStateRepo.save(actSt);
        JsonNode ovMax = getJson(session, "/api/original/activity");
        assertEquals(3, ovMax.path("unlockedHunterHeads").size());
        assertEquals(104, ovMax.path("unlockedHunterHeads").get(0).asInt());
        assertEquals(105, ovMax.path("unlockedHunterHeads").get(1).asInt());
        assertEquals(106, ovMax.path("unlockedHunterHeads").get(2).asInt());

        // 5. Verify GuestCleanupService purges original_activity_states (I10)
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(activityStateRepo.findByPlayerId(playerId).isEmpty());
    }

    private JsonNode findFund(JsonNode ov, String code) {
        for (JsonNode f : ov.path("funds")) {
            if (code.equals(f.path("code").asText())) return f;
        }
        fail("Fund not found: " + code);
        return null;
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
