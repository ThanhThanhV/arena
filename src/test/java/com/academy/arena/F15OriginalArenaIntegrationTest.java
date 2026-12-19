package com.academy.arena;

import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalMailMessage;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.repository.OriginalArenaStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalArenaService;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.util.GameTime;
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

/**
 * F15 — Đấu Trường (P1): kiểm thử đầy đủ tích hợp I1/I3/I4/I5/I7/I9/I10/I11/I12/I13/I14 & Luật 17.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f15_arena_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F15OriginalArenaIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private OriginalArenaStateRepository arenaStateRepo;
    @Autowired private OriginalModeLineupRepository modeLineupRepo;
    @Autowired private OriginalMailMessageRepository mailRepo;
    @Autowired private OriginalItemStackRepository itemStackRepo;
    @Autowired private OriginalHeroFormationService formationService;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void f15IntegrationsDefenseMailRolloverRankVideoShopAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Bootstrap player & ensure at least 2 distinct canonical heroes
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString())
                .path("profile").path("id").asLong();

        List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        while (owned.size() < 2) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(40);
            h.setStars(5);
            h.setBreakthrough(2);
            originalHeroRepo.save(h);
            owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        }
        Long heroA = owned.get(0).getId();
        Long heroB = owned.get(1).getId();

        // Set Campaign (LEVEL = 1) formation to heroA only
        putJson(session, "/api/original-heroes/formation", Map.of(
                "pattern", FormationPattern.APK_RING_WIND.name(),
                "slots", List.of(Map.of("slotIndex", 0, "originalHeroInstanceId", heroA))
        ));

        // 2. Load initial Arena overview
        JsonNode ov = getJson(session, "/api/original/arena");
        assertEquals(1000, ov.path("score").asInt());
        assertEquals(3, ov.path("freeAttemptsLeft").asInt());

        // 3. I4 — Update Arena Defense lineup with heroB & distinct pattern -> must NOT overwrite Campaign formation (LEVEL=1)
        mockMvc.perform(put("/api/original/arena/defense").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "formationPattern", FormationPattern.APK_LINH_DU.name(),
                                "slotHeroIds", List.of()
                        ))))
                .andExpect(status().isConflict());

        JsonNode defRes = putJson(session, "/api/original/arena/defense", Map.of(
                "formationPattern", FormationPattern.APK_LINH_DU.name(),
                "slotHeroIds", List.of(heroB)
        ));
        assertEquals(FormationPattern.APK_LINH_DU.name(), defRes.path("defense").path("formationPattern").asText());
        OriginalModeLineup rankDef = modeLineupRepo.findByPlayerIdAndLineupType(
                playerId, OriginalLineupType.RANKDEF.getCode()).orElseThrow();
        assertEquals(heroB, rankDef.getSlotInstanceId(0));
        assertEquals(FormationPattern.APK_LINH_DU, rankDef.getFormationPattern());

        // Campaign formation must still hold heroA on APK_RING_WIND
        JsonNode mainForm = getJson(session, "/api/original-heroes/formation");
        assertEquals(FormationPattern.APK_RING_WIND.name(), mainForm.path("pattern").asText());
        assertEquals(heroA.longValue(), mainForm.path("slots").get(0).path("originalHeroInstanceId").asLong());

        // 4. I13 — Unloading heroB removes it from RANKDEF (lineupType=6) cleanly
        formationService.unloadHeroFromAllLineups(playerId, heroB);
        OriginalModeLineup afterUnload = modeLineupRepo.findByPlayerIdAndLineupType(
                playerId, OriginalLineupType.RANKDEF.getCode()).orElseThrow();
        assertNull(afterUnload.getSlotInstanceId(0));

        // 5. I1 + I3 + I5 + I14 — Challenge rival -> battle runs, mission updates, video replayable
        String rivalKey = ov.path("rivals").get(0).path("rivalKey").asText();
        JsonNode fight = postJson(session, "/api/original/arena/challenge/" + rivalKey, null);
        assertEquals(2, fight.path("overview").path("freeAttemptsLeft").asInt());
        assertEquals(1, fight.path("overview").path("seasonBattleCount").asInt());
        JsonNode logs = fight.path("overview").path("battleLogs");
        assertTrue(logs.size() >= 1);
        long videoId = logs.get(0).path("videoId").asLong(0);
        assertTrue(videoId > 0, "Trận Đấu Trường phải ghi video phát lại (I14)");
        JsonNode replay = getJson(session, "/api/original/videos/" + videoId + "/replay");
        assertTrue(replay.has("events") || replay.has("battleReport") || replay.has("report"));

        // 6. I11 — Global RankService ARENA board reflects canonical score
        int currentScore = fight.path("overview").path("score").asInt();
        JsonNode arenaRankBoard = getJson(session, "/api/ranks/ARENA");
        assertEquals("ARENA", arenaRankBoard.path("type").asText());
        assertEquals(currentScore + " điểm", arenaRankBoard.path("myScoreLabel").asText());
        assertTrue(arenaRankBoard.path("entries").size() >= 10);

        // 7. I7 + I12 + Luật 17 — Daily rollover mails TAB_Mail[19], Season rollover mails TAB_Mail[20] & soft-resets score to 70% (min 1000)
        OriginalArenaState st = arenaStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setDailyDate(GameTime.today().minusDays(1));
        st.setDailyRewardClaimedDate(null);
        st.setFreeAttacksUsedToday(3);
        st.setPraiseCountToday(5);
        st.setSeasonKey("2020-01-06");
        st.setSeasonRewardClaimedKey(null);
        st.setScore(1600);
        st.setSeasonBattleCount(12);
        st.setSeasonChestMask(1);
        arenaStateRepo.save(st);

        JsonNode afterRollover = getJson(session, "/api/original/arena");
        assertEquals(3, afterRollover.path("freeAttemptsLeft").asInt(), "Qua 0h phải reset 3 lượt miễn phí (I7)");
        assertEquals(10, afterRollover.path("praiseLeftToday").asInt(), "Qua 0h phải reset 10 lượt tán dương (I7)");
        assertEquals(0, afterRollover.path("seasonBattleCount").asInt(), "Qua mùa phải reset số trận mùa");
        assertEquals(1120, afterRollover.path("score").asInt(), "Luật 17: điểm sau tổng kết mùa = 70% hiện tại (1600 -> 1120)");
        assertFalse(afterRollover.path("dailyRewardClaimed").asBoolean());
        assertFalse(afterRollover.path("seasonRewardClaimed").asBoolean());

        List<OriginalMailMessage> mails = mailRepo.findByPlayerIdAndDeletedFalseOrderByCreatedAtDescIdDesc(playerId);
        assertTrue(mails.stream().anyMatch(m -> m.getConfigId() == OriginalArenaService.MAIL_ARENA_DAILY_RANK),
                "I12: thưởng ngày Đấu Trường chưa nhận phải gửi qua Thư TAB_Mail[19]");
        assertTrue(mails.stream().anyMatch(m -> m.getConfigId() == OriginalArenaService.MAIL_ARENA_SEASON_RANK),
                "I12: thưởng mùa Đấu Trường chưa nhận phải gửi qua Thư TAB_Mail[20]");

        // Verify mail endpoint resolves titles & attachments cleanly
        JsonNode mailbox = getJson(session, "/api/original/mail");
        boolean foundDailyMail = false;
        boolean foundSeasonMail = false;
        for (JsonNode m : mailbox.path("mails")) {
            if (m.path("configId").asInt() == 19) {
                foundDailyMail = true;
                assertTrue(m.path("attachments").size() >= 1);
            }
            if (m.path("configId").asInt() == 20) {
                foundSeasonMail = true;
                assertTrue(m.path("attachments").size() >= 1);
            }
        }
        assertTrue(foundDailyMail && foundSeasonMail);

        // 8. Season chest claim at 10 battles + duplicate blocked (409)
        OriginalArenaState stChest = arenaStateRepo.findByPlayerId(playerId).orElseThrow();
        stChest.setSeasonBattleCount(10);
        arenaStateRepo.save(stChest);
        JsonNode chestClaim = postJson(session, "/api/original/arena/season-chests/0/claim", null);
        assertTrue(chestClaim.path("rewards").size() >= 1);
        assertTrue(chestClaim.path("overview").path("seasonChests").get(0).path("claimed").asBoolean());
        mockMvc.perform(post("/api/original/arena/season-chests/0/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 9. I9 — Arena Shop #5 uses currency 8009 (Danh Vọng Đấu Trường)
        final int arenaRepItemId = 8009;
        OriginalItemStack repStack = itemStackRepo.findByPlayerIdAndItemId(playerId, arenaRepItemId)
                .orElseGet(() -> {
                    OriginalItemStack s = new OriginalItemStack();
                    s.setPlayerId(playerId);
                    s.setItemId(arenaRepItemId);
                    s.setCount(0L);
                    return s;
                });
        repStack.setCount(repStack.getCount() + 50_000L);
        itemStackRepo.save(repStack);

        JsonNode shop5 = getJson(session, "/api/original/shop/5");
        assertTrue(shop5.path("goods").size() >= 1);
        int goodsId = shop5.path("goods").get(0).path("goodsId").asInt();
        long repBeforeBuy = itemStackRepo.findByPlayerIdAndItemId(playerId, arenaRepItemId)
                .orElseThrow().getCount();
        postJson(session, "/api/original/shop/5/buy/" + goodsId + "?count=1", null);
        long repAfterBuy = itemStackRepo.findByPlayerIdAndItemId(playerId, arenaRepItemId)
                .orElseThrow().getCount();
        assertTrue(repAfterBuy < repBeforeBuy, "I9: mua vật phẩm Tiệm Đấu Trường #5 phải trừ Danh Vọng 8009");

        // 10. I10 — Guest cleanup purges OriginalArenaState and OriginalModeLineup
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(arenaStateRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId).isEmpty());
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
