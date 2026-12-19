package com.academy.arena;

import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.PlayerBootstrapService;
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

/**
 * F03 — Ra Trận / ải / treo máy:
 * - Lực chiến quái trên UIHook khớp tuyệt đối tổng combatPower phe địch trên màn VS (UIFight).
 * - Trả đủ 10 mốc Quà Vượt Ải (UIHookPassReward: 2 đợt × 5 mốc) và nhận thưởng tuần tự.
 * - Đồng bộ highestClearedStage (I5) & Bảng Xếp Hạng Ải GET /api/ranks/CAMPAIGN (I11).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F03CampaignHookIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalCampaignStateRepository campaignStateRepo;

    @Test
    void enemyPowerMatchesBetweenHookAndVsScreenAndSyncsRankAndExtraAwardMilestones() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Nhận tướng hướng dẫn 12516 (tự xếp vào đội Ra Trận)
        mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()))
                .andExpect(status().isOk());

        // 1. Kiểm tra GET /api/original/chapter: có đủ 10 mốc extraAwards và lực chiến quái ải 1
        JsonNode state = objectMapper.readTree(mockMvc.perform(get("/api/original/chapter").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());

        long hookEnemyFightValue = state.path("nextLevel").path("fightValue").asLong();
        assertTrue(hookEnemyFightValue > 0, "Lực chiến quái ải 1 trên UIHook phải > 0");
        assertEquals(10, state.path("extraAwards").size(),
                "TAB_Level ExtraDropid phải trả đủ 10 mốc (2 đợt × 5 mốc cho UIHookPassReward).");
        assertEquals(10, state.path("extraAwards").get(0).path("levelId").asInt());
        assertEquals(180, state.path("extraAwards").get(9).path("levelId").asInt());
        assertFalse(state.path("extraAwards").get(0).path("claimable").asBoolean());

        // 2. Khiêu chiến ải 1 -> kiểm tra tổng combatPower phe địch trên màn VS khớp tuyệt đối hookEnemyFightValue
        JsonNode fight = objectMapper.readTree(mockMvc.perform(post("/api/original/chapter/challenge/1")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        long vsEnemyPower = 0L;
        for (JsonNode u : fight.path("battle").path("initialUnits")) {
            if (!u.path("playerSide").asBoolean()) {
                vsEnemyPower += u.path("combatPower").asLong();
            }
        }
        assertEquals(hookEnemyFightValue, vsEnemyPower,
                "Lực chiến quái trên UIHook và màn VS (UIFight) phải khớp tuyệt đối 1-1 theo TAB_Monster.MonsterFightValue.");

        // 3. Nếu thắng ải 1 -> đồng bộ PlayerProfile.highestClearedStage & Bảng Xếp Hạng Ải (I11)
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        if (fight.path("victory").asBoolean()) {
            assertEquals(1, playerRepo.findById(playerId).orElseThrow().getHighestClearedStage());
            JsonNode rank = objectMapper.readTree(mockMvc.perform(get("/api/ranks/CAMPAIGN").session(session))
                    .andExpect(status().isOk())
                    .andReturn().getResponse().getContentAsString());
            assertEquals("Ải 1", rank.path("myScoreLabel").asText());
        }

        // 4. Đạt mốc ải 10 -> mốc đầu tiên trong extraAwards chuyển sang claimable=true và nhận được thưởng
        var campState = campaignStateRepo.findByPlayerId(playerId).orElseThrow();
        campState.setLevelId(10);
        campaignStateRepo.save(campState);

        JsonNode stateAt10 = objectMapper.readTree(mockMvc.perform(get("/api/original/chapter").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertTrue(stateAt10.path("extraAwards").get(0).path("claimable").asBoolean());
        assertFalse(stateAt10.path("extraAwards").get(0).path("claimed").asBoolean());

        mockMvc.perform(post("/api/original/chapter/extra-award").session(session).with(csrf()))
                .andExpect(status().isOk());

        JsonNode afterClaim = objectMapper.readTree(mockMvc.perform(get("/api/original/chapter").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertEquals(10, afterClaim.path("extraAwardLevelId").asInt());
        assertTrue(afterClaim.path("extraAwards").get(0).path("claimed").asBoolean());
        assertEquals(15, afterClaim.path("extraAward").path("levelId").asInt());
    }
}
