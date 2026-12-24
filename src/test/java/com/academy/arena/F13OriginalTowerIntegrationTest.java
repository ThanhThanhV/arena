package com.academy.arena;

import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.OriginalRaceTowerState;
import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalBattleVideoRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.OriginalRaceTowerStateRepository;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.hamcrest.Matchers.containsString;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F13 — Kiểm thử tích hợp 3 Tháp gốc:
 * Tháp Vô Tận (TOWER_*), 5 Tháp Hệ (RACETOWER_* + I4 + I11), Cung Hades (TOWER_PURGATORY_* + Luật 54 + I14 + UITowerPurShop Shop 21/22),
 * reset 0h (I7) và dọn Guest (I10).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F13OriginalTowerIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private com.academy.arena.repository.OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalPveStateRepository pveStateRepo;
    @Autowired private OriginalRaceTowerStateRepository raceTowerStateRepo;
    @Autowired private OriginalShopExtrasStateRepository shopExtrasStateRepo;
    @Autowired private OriginalBattleVideoRepository videoRepo;
    @Autowired private GuestCleanupService guestCleanupService;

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
    void purgatory3StarSweepGuardIncompleteLayersReplayAndRanksWork() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        ensureTutorialLineup(session);

        // Mở Cung Hades tại tầng 400 Tháp Vô Tận, mô phỏng đã vượt 10 tầng với tầng 1 đạt 1★, tầng 2 đạt 2★, tầng 10 chỉ đạt 2★
        getJson(session, "/api/original/tower");
        OriginalPveState st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setTowerFloor(400);
        st.setPurLayer(10);
        st.setPurStars("{\"1\":1,\"2\":2,\"3\":3,\"4\":3,\"5\":3,\"6\":3,\"7\":3,\"8\":3,\"9\":3,\"10\":2}");
        pveStateRepo.save(st);

        // 1. incompleteLayers phải chứa đủ tầng 1 (1★), tầng 2 (2★) dù tầng hiện tại là 10 (ngoài cửa sổ [cur-2..cur+3])
        JsonNode pur = getJson(session, "/api/original/purgatory");
        assertTrue(pur.path("open").asBoolean());
        assertEquals(26, pur.path("totalStars").asInt());
        JsonNode incomplete = pur.path("incompleteLayers");
        assertEquals(3, incomplete.size(), "Phải trả đủ 3 tầng chưa đạt 3 sao (1, 2, 10)");
        assertEquals(1, incomplete.get(0).path("layer").asInt());
        assertEquals(1, incomplete.get(0).path("stars").asInt());
        assertEquals(2, incomplete.get(1).path("layer").asInt());
        assertEquals(2, incomplete.get(1).path("stars").asInt());
        assertEquals(10, incomplete.get(2).path("layer").asInt());

        // 2. Luật 54 #3: tầng cao nhất (10) chỉ đạt 2★ → chặn càn quét 409
        mockMvc.perform(post("/api/original/purgatory/sweep").session(session).with(csrf()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("3 sao")));

        // Nâng tầng 10 lên 3★ → càn quét thành công
        st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setPurStars("{\"1\":1,\"2\":2,\"3\":3,\"4\":3,\"5\":3,\"6\":3,\"7\":3,\"8\":3,\"9\":3,\"10\":3}");
        pveStateRepo.save(st);
        JsonNode sweepRes = postJson(session, "/api/original/purgatory/sweep");
        assertFalse(sweepRes.path("award").isEmpty());

        // 3. Khiêu chiến lại tầng 1 → lưu video replay (I14)
        long beforeVideos = videoRepo.count();
        postJson(session, "/api/original/purgatory/challenge/1");
        assertTrue(videoRepo.count() > beforeVideos, "Cung Hades phải lưu video phát lại trận (I14)");

        // 4. BXH Cung Hades riêng (I11): /api/original/purgatory/rank & /api/ranks/PURGATORY
        JsonNode purRank = getJson(session, "/api/original/purgatory/rank");
        assertEquals("PURGATORY", purRank.path("type").asText());
        assertTrue(purRank.path("myRank").asInt() >= 1);
        assertTrue(purRank.path("myScoreLabel").asText().contains("Tầng 10"));

        JsonNode purRank2 = getJson(session, "/api/ranks/PURGATORY");
        assertEquals("PURGATORY", purRank2.path("type").asText());
    }

    /** Một người chơi có tướng hỏng dữ liệu không được làm sập bảng xếp hạng của mọi người. */
    @Test
    void ranksSurviveAPlayerWithABrokenHero() throws Exception {
        MockHttpSession broken = new MockHttpSession();
        long brokenId = getJson(broken, "/api/state").path("profile").path("id").asLong();
        ensureTutorialLineup(broken);
        heroRepo.findByPlayerIdOrderByIdAsc(brokenId).forEach(h -> { h.setStars(99); heroRepo.save(h); });
        MockHttpSession me = new MockHttpSession();
        getJson(me, "/api/state");
        ensureTutorialLineup(me);
        // Hạng cao để chắc chắn được tính lực chiến đầy đủ
        PlayerProfile p = playerRepo.findById(brokenId).orElseThrow();
        p.setPlayerLevel(200);
        playerRepo.save(p);
        assertEquals("PURGATORY", getJson(me, "/api/ranks/PURGATORY").path("type").asText());
        assertEquals("PURGATORY", getJson(broken, "/api/ranks/PURGATORY").path("type").asText());
    }

    @Test
    void purgatoryShop21LifetimeAndShop22DailyEnforceStarGateAndResetRules() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        getJson(session, "/api/original/tower");

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        p.setGems(50_000L);
        playerRepo.save(p);

        // Chỉ có 10 sao Cung Hades
        OriginalPveState st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setTowerFloor(400);
        st.setPurLayer(4);
        st.setPurStars("{\"1\":3,\"2\":3,\"3\":3,\"4\":1}");
        pveStateRepo.save(st);

        // Shop 22 (Hạn mua ngày — 11 mặt hàng): item 220101 yêu cầu 1★ (mở), item 220201 yêu cầu 30★ (khóa)
        JsonNode shop22 = getJson(session, "/api/original/shop/22");
        assertEquals(11, shop22.path("goods").size());
        JsonNode g220101 = null;
        JsonNode g220201 = null;
        for (JsonNode g : shop22.path("goods")) {
            if (g.path("goodsId").asInt() == 220101) g220101 = g;
            if (g.path("goodsId").asInt() == 220201) g220201 = g;
        }
        assertNotNull(g220101);
        assertNotNull(g220201);
        assertTrue(g220101.path("starUnlocked").asBoolean());
        assertFalse(g220201.path("starUnlocked").asBoolean());

        // Chưa đủ 30★ mua 220201 → 409
        mockMvc.perform(post("/api/original/shop/22/buy/220201?count=1").session(session).with(csrf()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("30 sao")));

        // Đủ 1★ mua 220101 → 200 OK
        JsonNode buyDaily = postJson(session, "/api/original/shop/22/buy/220101?count=1");
        assertFalse(buyDaily.path("award").isEmpty());

        // Shop 21 (Hạn mua trọn đời — 100 mặt hàng): 210101 yêu cầu 15★ → đang có 10★ bị chặn 409
        JsonNode shop21 = getJson(session, "/api/original/shop/21");
        assertEquals(100, shop21.path("goods").size());
        mockMvc.perform(post("/api/original/shop/21/buy/210101?count=1").session(session).with(csrf()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("15 sao")));

        // Tăng lên 15★ → mua 210101 thành công
        st = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setPurStars("{\"1\":3,\"2\":3,\"3\":3,\"4\":3,\"5\":3}");
        pveStateRepo.save(st);
        JsonNode buyLife = postJson(session, "/api/original/shop/21/buy/210101?count=1");
        assertFalse(buyLife.path("award").isEmpty());

        // Sang ngày mới (I7): Shop 22 reset boughtCount về 0, Shop 21 (trọn đời) giữ nguyên boughtCount = 1
        OriginalShopExtrasState sst = shopExtrasStateRepo.findByPlayerId(playerId).orElseThrow();
        sst.setResetDate(GameTime.today().minusDays(1));
        shopExtrasStateRepo.save(sst);

        JsonNode shop22NextDay = getJson(session, "/api/original/shop/22");
        for (JsonNode g : shop22NextDay.path("goods")) {
            if (g.path("goodsId").asInt() == 220101) {
                assertEquals(0, g.path("boughtCount").asInt(), "Shop 22 (hạn mua ngày) phải reset về 0 lúc 0h");
            }
        }
        JsonNode shop21NextDay = getJson(session, "/api/original/shop/21");
        for (JsonNode g : shop21NextDay.path("goods")) {
            if (g.path("goodsId").asInt() == 210101) {
                assertEquals(1, g.path("boughtCount").asInt(), "Shop 21 (hạn mua trọn đời) phải giữ nguyên lượt đã mua qua ngày mới");
            }
        }
    }

    @Test
    void raceTowerDedicatedRankingAndGuestCleanupWork() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        ensureTutorialLineup(session);

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(140);
        playerRepo.save(p);

        getJson(session, "/api/original/race-towers/2");
        OriginalRaceTowerState rt = raceTowerStateRepo.findByPlayerId(playerId).orElseThrow();
        rt.setFloorsJson("{\"2\":25,\"3\":12}");
        raceTowerStateRepo.save(rt);

        // I11: BXH riêng từng Tháp Hệ (RACETOWER_RANK)
        JsonNode r2 = getJson(session, "/api/original/race-towers/2/rank");
        assertEquals("RACE_TOWER_2", r2.path("type").asText());
        assertTrue(r2.path("myRank").asInt() >= 1);
        assertEquals("Tầng 25", r2.path("myScoreLabel").asText());

        JsonNode r3 = getJson(session, "/api/ranks/RACE_TOWER_3");
        assertEquals("RACE_TOWER_3", r3.path("type").asText());
        assertEquals("Tầng 12", r3.path("myScoreLabel").asText());

        // Tháp không hợp lệ → 400
        mockMvc.perform(get("/api/original/race-towers/9/rank").session(session))
                .andExpect(status().isBadRequest());

        // I10: Guest cleanup xóa sạch original_pve_states và original_race_tower_states
        getJson(session, "/api/original/tower");
        assertTrue(pveStateRepo.findByPlayerId(playerId).isPresent());
        assertTrue(raceTowerStateRepo.findByPlayerId(playerId).isPresent());

        assertTrue(guestCleanupService.purgeOrphanGuest(playerId), "Guest cleanup phải xóa hồ sơ Guest");
        assertTrue(pveStateRepo.findByPlayerId(playerId).isEmpty(), "Guest cleanup phải xóa original_pve_states");
        assertTrue(raceTowerStateRepo.findByPlayerId(playerId).isEmpty(), "Guest cleanup phải xóa original_race_tower_states");
    }
}
