package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalArenaCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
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
        "spring.datasource.url=jdbc:h2:mem:orig_arena_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalArenaApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalArenaCatalog arenaCatalog;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private com.academy.arena.repository.OriginalSupportStateRepository supportRepo;
    @Autowired private com.academy.arena.repository.OriginalDuelDiskStateRepository duelRepo;
    @Autowired private com.academy.arena.domain.catalog.OriginalDuelDiskCatalog duelCatalog;
    @Autowired private com.academy.arena.service.OriginalRewardService rewardService;

    @Test
    void catalogMatchesApkTables() {
        assertEquals(5000, arenaCatalog.fightGround());
        assertEquals(1007, arenaCatalog.ticketItemId());
        assertEquals(8009, arenaCatalog.reputationItemId());
        assertEquals(15, arenaCatalog.ticketBuyCostAmount());
        assertEquals(3, arenaCatalog.freeDailyVip0());
        assertEquals(7, arenaCatalog.timeRewards().size());
        assertEquals(10, arenaCatalog.timeRewards().get(0).battles());
        assertEquals(120, arenaCatalog.timeRewards().get(6).battles());
        assertEquals(12, arenaCatalog.everydayRewards().size());
        assertEquals(12, arenaCatalog.endRewards().size());
        assertEquals(50, arenaCatalog.thumbsup().topNum());
        assertEquals(10, arenaCatalog.thumbsup().limit());
        assertEquals(13901, arenaCatalog.thumbsup().dropId());
    }

    /** Đội thủ của người chơi thật dùng đủ trang bị ngoài tướng, Viện Quân lấy theo đội thủ đã lưu chứ không theo đội chính. */
    @Test
    void realDefenderBringsSupportDuelDiskAndItsOwnReinforcement() throws Exception {
        MockHttpSession defender = new MockHttpSession();
        long defId = getJson(defender, "/api/state").path("profile").path("id").asLong();
        OriginalHeroInstance main = newHero(defId, 12516L);
        OriginalHeroInstance mainRelief = newHero(defId, 11512L);
        OriginalHeroInstance defRelief = newHero(defId, 43501L);
        getJson(defender, "/api/original/arena");
        getJson(defender, "/api/original/support");
        getJson(defender, "/api/original/duel-disk");

        var support = supportRepo.findByPlayerId(defId).orElseThrow();
        support.setHeartensJson("{\"103\":{\"lv\":1,\"exp\":0,\"sealCount\":0,\"skillLv\":1,\"refineLv\":0}}");
        support.setDeployedHeartenId(103);
        support.setReliefOriginalHeroInstanceId(mainRelief.getId());
        supportRepo.save(support);
        rewardService.addStack(defId, duelCatalog.card(1110).itemId(), 1L);
        var disk = duelRepo.findByPlayerId(defId).orElseThrow();
        disk.setSlotsJson("[1110,0,0,0]");
        duelRepo.save(disk);

        MockHttpSession attacker = new MockHttpSession();
        long atkId = getJson(attacker, "/api/state").path("profile").path("id").asLong();
        newHero(atkId, 12516L);
        getJson(attacker, "/api/original/arena");

        // Chưa lưu đội thủ riêng → dùng đội chính và Viện Quân của đội chính
        JsonNode battle = postJson(attacker, "/api/original/arena/challenge/PLAYER_" + defId, null).path("battle");
        assertEquals("ORIGINAL_11512", battle.path("enemyReinforcement").path("templateCode").asText());

        putJson(defender, "/api/original/arena/defense", Map.of("formationPattern", "APK_RING_WIND",
                "slotHeroIds", List.of(main.getId()), "reliefHeroId", defRelief.getId()));
        battle = postJson(attacker, "/api/original/arena/challenge/PLAYER_" + defId, null).path("battle");
        assertEquals("ORIGINAL_43501", battle.path("enemyReinforcement").path("templateCode").asText());
        assertEquals("E_RELIEF", battle.path("enemyReinforcement").path("unitId").asText());
        assertEquals(103, battle.path("enemyLoadout").path("supportId").asInt());
        assertEquals(1110, battle.path("enemyLoadout").path("duelSlots").path(0).path("cardId").asInt());
        boolean enemyDuel = false;
        for (JsonNode e : battle.path("events")) {
            String actor = e.path("actorUnitId").asText("");
            enemyDuel |= actor.startsWith("DUEL_CARD:1110:") && actor.endsWith(":E");
        }
        assertTrue(enemyDuel, "Duel Disk của đội thủ phải thi triển");

        // Đội thủ lưu mà không xếp Viện Quân → không mượn Viện Quân của đội chính
        putJson(defender, "/api/original/arena/defense", Map.of("formationPattern", "APK_RING_WIND",
                "slotHeroIds", List.of(main.getId())));
        battle = postJson(attacker, "/api/original/arena/challenge/PLAYER_" + defId, null).path("battle");
        assertTrue(battle.path("enemyReinforcement").isNull());

        // Bot không có trang bị ngoài tướng
        battle = postJson(attacker, "/api/original/arena/challenge/BOT_12", null).path("battle");
        assertTrue(battle.path("enemyLoadout").isNull());
        assertTrue(battle.path("enemyReinforcement").isNull());
    }

    private OriginalHeroInstance newHero(long playerId, long heroId) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        h.setLevel(40);
        h.setStars(5);
        h.setBreakthrough(2);
        return originalHeroRepo.save(h);
    }

    @Test
    void fullOriginalArenaLoopWorksEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Bootstrap state & ensure canonical formation has at least 1 hero
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();
        List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        if (owned.isEmpty()) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(40);
            h.setStars(5);
            h.setBreakthrough(2);
            originalHeroRepo.save(h);
            owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        }

        // 2. GET /api/original/arena -> overview with 4 rivals, 7 chests, 12 daily & season tiers, 3 free attacks, 5 starter tickets
        JsonNode ov = getJson(session, "/api/original/arena");
        assertEquals(1000, ov.path("score").asInt());
        assertEquals(3, ov.path("freeAttemptsLeft").asInt());
        assertEquals(5, ov.path("ticketsOwned").asLong());
        assertEquals(15, ov.path("ticketBuyCostGems").asInt());
        assertEquals(4, ov.path("rivals").size());
        assertEquals(7, ov.path("seasonChests").size());
        assertEquals(12, ov.path("everydayRewards").size());
        assertEquals(12, ov.path("endRewards").size());
        assertTrue(ov.path("leaderboard").size() >= 10);

        String rivalKey = ov.path("rivals").get(0).path("rivalKey").asText();
        assertFalse(rivalKey.isBlank());

        // 3. Inspect rival lineup
        JsonNode rivalInfo = getJson(session, "/api/original/arena/rivals/" + rivalKey);
        assertEquals(rivalKey, rivalInfo.path("rivalKey").asText());
        assertTrue(rivalInfo.path("heroes").size() >= 2);

        // 4. Buy 2 tickets at 15 KC each
        JsonNode bought = postJson(session, "/api/original/arena/tickets/buy?count=2", null);
        assertEquals(7, bought.path("overview").path("ticketsOwned").asLong());

        // 5. Challenge rival -> consumes 1 free attempt, runs real battle, grants TAB_Drop rewards + reputation 8009
        JsonNode fight = postJson(session, "/api/original/arena/challenge/" + rivalKey, null);
        assertNotNull(fight.path("battle").path("events"));
        assertTrue(fight.path("rewards").size() >= 1);
        assertEquals(2, fight.path("overview").path("freeAttemptsLeft").asInt());
        assertEquals(1, fight.path("overview").path("seasonBattleCount").asInt());
        assertTrue(fight.path("overview").path("reputationOwned").asLong() > 0);
        assertEquals(1, fight.path("overview").path("battleLogs").size());

        // 6. Refresh rivals
        JsonNode refreshed = postJson(session, "/api/original/arena/refresh", null);
        assertEquals(4, refreshed.path("rivals").size());

        // 7. Praise Top-50 ranker -> grants Drop 13901 (3,000 Gold), second praise same target blocked (409)
        String targetKey = null;
        for (JsonNode row : ov.path("leaderboard")) {
            if (!row.path("isSelf").asBoolean()) {
                targetKey = row.path("targetKey").asText();
                break;
            }
        }
        assertNotNull(targetKey);
        JsonNode praised = postJson(session, "/api/original/arena/praise/" + targetKey, null);
        assertEquals(9, praised.path("overview").path("praiseLeftToday").asInt());
        assertTrue(praised.path("rewards").size() >= 1);
        mockMvc.perform(post("/api/original/arena/praise/" + targetKey).session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 8. Claim daily rank reward once, second claim blocked (409)
        JsonNode daily = postJson(session, "/api/original/arena/daily-reward/claim", null);
        assertTrue(daily.path("overview").path("dailyRewardClaimed").asBoolean());
        assertTrue(daily.path("rewards").size() >= 1);
        mockMvc.perform(post("/api/original/arena/daily-reward/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 9. Claim season rank reward once, second claim blocked (409)
        JsonNode season = postJson(session, "/api/original/arena/season-reward/claim", null);
        assertTrue(season.path("overview").path("seasonRewardClaimed").asBoolean());
        mockMvc.perform(post("/api/original/arena/season-reward/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 10. Season chest 0 (10 battles) blocked when only 1 battle done
        mockMvc.perform(post("/api/original/arena/season-chests/0/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 11. Update canonical defense lineup
        JsonNode defRes = putJson(session, "/api/original/arena/defense", Map.of(
                "formationPattern", "APK_RING_WIND",
                "slotHeroIds", List.of(owned.get(0).getId())
        ));
        assertEquals("APK_RING_WIND", defRes.path("defense").path("formationPattern").asText());
        assertFalse(defRes.path("defense").path("heroes").isEmpty());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode putJson(MockHttpSession session, String url, Object body) throws Exception {
        MvcResult r = mockMvc.perform(put(url).session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
