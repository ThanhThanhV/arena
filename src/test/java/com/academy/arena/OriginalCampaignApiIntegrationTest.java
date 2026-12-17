package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.service.OriginalDropService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Duration;
import java.time.Instant;
import java.util.Random;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Chinh chiến gốc (TAB_Level/TAB_Drop/TAB_StageClear/TAB_Vip) qua /api/original/chapter. */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalCampaignApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private OriginalCampaignStateRepository stateRepo;
    @Autowired
    private OriginalCampaignCatalog campaign;
    @Autowired
    private OriginalDropService drops;
    @Autowired
    private com.academy.arena.service.OriginalMonsterBattleService monsterBattle;

    private void ensureTutorialLineup(MockHttpSession session) throws Exception {
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");
    }

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalTables() {
        assertEquals(600, campaign.maxLevelId());
        var l1 = campaign.level(1);
        assertEquals("Tokyo 1", l1.name());
        assertEquals(120001, l1.firstClearDrop());
        assertEquals(110001, l1.hangUpDrop());
        assertEquals(10011, l1.monsters().get(0).monsterId());
        assertEquals(2, l1.monsters().get(0).position());
        assertEquals(616L, campaign.monster(10011).attributes().get(2));
        assertEquals(806L, campaign.monster(10011).fightValue(),
                "TAB_Monster.MonsterFightValue is the battlepower used by the original VS screen.");
        assertEquals(12, campaign.vip().hangUpHours().get(0));
        assertEquals(1, campaign.vip().fastFreeBase().get(0));
        assertEquals(50, campaign.vip().fastFightPrice().get(0));
        assertEquals(120L, campaign.expToNext(1));
        assertEquals(java.util.List.of(2, 4, 6, 7, 9), campaign.arrangementPositions(1));
    }

    @Test
    void dropTypesFollowTabDrop() {
        // 120001 = thưởng qua ải 1: 5 dòng DropType 2 chắc chắn
        var first = drops.roll(120001, new Random(1));
        assertTrue(first.stream().anyMatch(s -> s.itemId() == 8001 && s.count() == 200_000));
        assertTrue(first.stream().anyMatch(s -> s.itemId() == 1001 && s.count() == 1));
        // 130001 nhóm 3 là DropType 1: mỗi lần tung đúng một vật phẩm của nhóm
        int picks = 0;
        for (int i = 0; i < 200; i++) {
            picks += (int) drops.roll(130001, new Random(i)).stream()
                    .filter(s -> s.itemId() >= 1400101 && s.itemId() <= 1400401 || s.itemId() == 8001).count();
        }
        assertEquals(200, picks);
        // phần treo máy theo phút: 110001 vàng 200/phút
        var perMin = drops.rollPerMinute(110001, 120, new Random(3));
        assertTrue(perMin.stream().anyMatch(s -> s.itemId() == 8001 && s.count() == 200L * 120));
    }

    @Test
    void uiHookAndVsPowerMatchAcrossFirstFiveStages() {
        for (var level : campaign.levelsOfChapter(1).stream().limit(5).toList()) {
            long uiHookPower = level.monsters().stream()
                    .mapToLong(spawn -> campaign.monster(spawn.monsterId()).fightValue()).sum();
            long vsPower = level.monsters().stream()
                    .mapToLong(spawn -> monsterBattle.monsterUnit(
                            campaign.monster(spawn.monsterId()), spawn.position(), false, campaign::skill)
                            .toSnapshot().combatPower())
                    .sum();
            assertEquals(uiHookPower, vsPower,
                    "UIHook and VS power must match source MonsterFightValue at level " + level.id());
        }
    }

    @Test
    void challengeRejectsAnEmptyCanonicalLineup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        getJson(session, "/api/original/chapter");
        mockMvc.perform(post("/api/original/chapter/challenge/1").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath("$.message")
                        .value("Chưa bày trận"));
    }

    @Test
    void stateChallengeHangupFastAndStageClear() throws Exception {
        MockHttpSession s = new MockHttpSession();
        getJson(s, "/api/state");
        ensureTutorialLineup(s);
        JsonNode st = getJson(s, "/api/original/chapter");
        assertEquals(0, st.get("levelId").asInt());
        assertEquals(600, st.get("maxLevelId").asInt());
        assertEquals(1, st.get("nextLevel").get("id").asInt());
        assertEquals("Tokyo 1", st.get("nextLevel").get("name").asText());
        assertEquals(806L, st.get("nextLevel").get("fightValue").asLong(),
                "UIHook must display the sum of source MonsterFightValue.");
        assertEquals(43200, st.get("hangup").get("maxSeconds").asLong());
        assertEquals(1, st.get("fast").get("freeLeft").asInt());
        assertEquals(0, st.get("fast").get("nextCost").asLong());

        // chỉ được đánh ải kế tiếp
        mockMvc.perform(post("/api/original/chapter/challenge/5").session(s).with(csrf())).andExpect(status().isConflict());

        // khiêu chiến ải 1 (đội hiện có) — thắng thì qua ải + nhận FirstClearReward
        boolean won = false;
        for (int i = 0; i < 6 && !won; i++) {
            JsonNode r = postJson(s, "/api/original/chapter/challenge/1");
            assertNotNull(r.get("battle").get("events"));
            assertTrue(r.get("battle").get("initialUnits").findValues("assetKey").stream()
                    .anyMatch(n -> n.asText().equals("sanim_125161")),
                    "Tướng hướng dẫn 12516 Angewomon phải là đơn vị người chơi trong trận đầu.");
            assertTrue(r.get("battle").get("initialUnits").findValues("assetKey").stream()
                    .anyMatch(n -> n.asText().equals("sanim_525101")), "quái Kuroki Gai dùng RoleShapesID gốc");
            JsonNode enemyUnit = null;
            for (JsonNode unit : r.get("battle").get("initialUnits")) {
                if ("sanim_525101".equals(unit.path("assetKey").asText())) {
                    enemyUnit = unit;
                    break;
                }
            }
            assertNotNull(enemyUnit, "Battle report must include the source monster.");
            assertEquals(st.get("nextLevel").get("fightValue").asLong(),
                    enemyUnit.path("combatPower").asLong(),
                    "UIHook and VS must use the same source MonsterFightValue.");
            won = r.get("victory").asBoolean();
            if (won) {
                assertEquals(1, r.get("levelId").asInt());
                assertTrue(r.get("award").findValues("itemId").stream().anyMatch(n -> n.asInt() == 8001));
            }
        }
        if (won) {
            JsonNode sc = postJson(s, "/api/original/chapter/stage-clear/claim");
            assertFalse(sc.get("award").isEmpty());
            mockMvc.perform(post("/api/original/chapter/stage-clear/claim").session(s).with(csrf())).andExpect(status().isConflict());
        }

        // treo máy 2 giờ → vàng theo HangUpReward của ải hiện tại × 120 phút
        Long playerId = stateRepo.findAll().stream().map(OriginalCampaignState::getPlayerId).reduce((a, b) -> b).orElseThrow();
        OriginalCampaignState cs = stateRepo.findByPlayerId(playerId).orElseThrow();
        cs.setBoxAwardAt(Instant.now().minus(Duration.ofMinutes(120)));
        stateRepo.save(cs);
        int levelId = cs.getLevelId();
        long perMin = drops.perMinuteRates(campaign.level(levelId).hangUpDrop()).get(8001);
        JsonNode hang = postJson(s, "/api/original/chapter/hangup/claim");
        long gold = 0;
        for (JsonNode g : hang.get("award")) if (g.get("itemId").asInt() == 8001) gold += g.get("count").asLong();
        assertTrue(gold >= perMin * 119, "vàng treo máy ~" + perMin + "/phút");
        mockMvc.perform(post("/api/original/chapter/hangup/claim").session(s).with(csrf())).andExpect(status().isConflict());

        // Tốc chiến: 1 miễn phí rồi mua theo TAB_PurchaseTimes[2] = 50
        assertEquals(0, postJson(s, "/api/original/chapter/fast").get("cost").asLong());
        JsonNode st2 = getJson(s, "/api/original/chapter");
        assertEquals(0, st2.get("fast").get("freeLeft").asInt());
        assertEquals(50, st2.get("fast").get("nextCost").asLong());

        assertEquals(40, getJson(s, "/api/original/chapter/1/levels").size()); // TAB_Level ChapterId 1 = ải 1..40 (ải 0 là "Khởi đầu mới")
    }
}
