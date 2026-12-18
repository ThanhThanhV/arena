package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalRaceTowerCatalog;
import com.academy.arena.domain.entity.OriginalRaceTowerState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalRaceTowerStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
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

/** C5 — Kiểm thử tích hợp Tháp Hệ gốc (TAB_RaceTowerOpen, TAB_ClimbTower Type 2..6, TAB_MonsterEX, TAB_StageClear Type 12..16). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalRaceTowerApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalRaceTowerCatalog raceTowerCatalog;
    @Autowired private OriginalCampaignCatalog campaignCatalog;
    @Autowired private OriginalRaceTowerStateRepository raceTowerStateRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private void ensureTutorialHero(MockHttpSession session) throws Exception {
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");
    }

    @Test
    void catalogMatchesOriginalApkRaceTowerTables() {
        assertEquals(5, raceTowerCatalog.towers().size());
        int totalFloors = 0;
        for (int raceType = 2; raceType <= 6; raceType++) {
            var spec = raceTowerCatalog.tower(raceType);
            assertNotNull(spec, "Thiếu cấu hình Tháp Hệ raceType=" + raceType);
            assertEquals(raceType - 1, spec.heroRace());
            assertEquals(140, spec.openLevel());
            assertEquals(15, spec.dailyLimit());
            assertEquals(10 + raceType, spec.stageClearType());
            assertEquals(1000, raceTowerCatalog.maxFloor(raceType));
            assertEquals(20, campaignCatalog.stageClear(spec.stageClearType()).size());

            var f1 = raceTowerCatalog.floor(raceType, 1);
            assertNotNull(f1);
            assertFalse(f1.monsters().isEmpty());
            assertNotNull(raceTowerCatalog.monster(f1.monsters().get(0).monsterId()),
                    "Quái tầng 1 phải tồn tại trong TAB_MonsterEX");
            totalFloors += raceTowerCatalog.maxFloor(raceType);
        }
        assertEquals(5000, totalFloors);
    }

    @Test
    void raceTowerFlowEnforcesLevelGateFactionEligibilityBattleAndStageClear() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Overview gồm đủ 5 tháp hệ (raceType 2..6), cấp mặc định < 140 nên đang khóa
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setPlayerLevel(50);
        playerRepo.save(profile);

        JsonNode list = getJson(session, "/api/original/race-towers");
        assertEquals(5, list.size());
        assertEquals(2, list.get(0).path("raceType").asInt());
        assertFalse(list.get(0).path("unlocked").asBoolean());

        // Cấp < 140 khiêu chiến → 409 Conflict
        mockMvc.perform(post("/api/original/race-towers/2/challenge").session(session).with(csrf()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("140")));

        // 2. Nâng cấp lên 140 + có tướng khởi đầu (Angewomon thuộc hệ Thần Minh = HeroRace 4)
        profile = playerRepo.findById(playerId).orElseThrow();
        profile.setPlayerLevel(140);
        playerRepo.save(profile);
        ensureTutorialHero(session);

        JsonNode detail2 = getJson(session, "/api/original/race-towers/2");
        assertTrue(detail2.path("info").path("unlocked").asBoolean());
        assertFalse(detail2.path("floors").isEmpty());
        assertEquals(20, detail2.path("stageClear").size());

        // 3. Tháp Thần Minh (raceType=5, yêu cầu HeroRace=4 hoặc Hỗn Loạn 7) — người chơi chỉ có Angewomon (HeroRace=1) → 400
        mockMvc.perform(post("/api/original/race-towers/5/challenge").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message", containsString("Thần Minh")));

        // 4. Tháp Khoa Học (raceType=2, yêu cầu HeroRace=1 hoặc Hỗn Loạn 7) — có Angewomon (sanim_125161) → 200 kèm BattleReportDto thật
        JsonNode ch = postJson(session, "/api/original/race-towers/2/challenge");
        assertTrue(ch.path("battle").path("events").isArray());
        boolean hasAngewomon = false;
        boolean hasEnemy = false;
        for (JsonNode u : ch.path("battle").path("initialUnits")) {
            if ("sanim_125161".equals(u.path("assetKey").asText())) {
                hasAngewomon = true;
            }
            if ("ENEMY".equals(u.path("team").asText()) || u.path("unitId").asText().startsWith("E_")) {
                hasEnemy = true;
            }
        }
        assertTrue(hasAngewomon, "Trận Tháp Khoa Học phải tự xuất trận Angewomon (sanim_125161)");
        assertTrue(hasEnemy, "Trận Tháp Khoa Học phải có quái từ TAB_MonsterEX");
        assertEquals(15, ch.path("dailyLimit").asInt());

        // Tháp không hợp lệ → 400
        mockMvc.perform(get("/api/original/race-towers/99").session(session))
                .andExpect(status().isBadRequest());

        // 5. Thưởng mốc TAB_StageClear Type 12 (mốc đầu = tầng 50): chưa đạt tầng 50 → 409
        mockMvc.perform(post("/api/original/race-towers/2/stage-clear/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Đặt tiến độ tầng 50 ở Tháp Khoa Học → nhận mốc 1 thành công, nhận lại lần 2 → 409 (chưa đủ tầng 100)
        OriginalRaceTowerState st = raceTowerStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setFloorsJson("{\"2\":50}");
        raceTowerStateRepo.save(st);

        JsonNode claim = postJson(session, "/api/original/race-towers/2/stage-clear/claim");
        assertFalse(claim.path("award").isEmpty(), "Mốc 50 Tháp Khoa Học phải trả vật phẩm từ TAB_StageClear Type 12");

        mockMvc.perform(post("/api/original/race-towers/2/stage-clear/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());
    }
}
