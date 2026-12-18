package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalBossCatalog;
import com.academy.arena.domain.entity.OriginalBossState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalBossStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** C2 — Kiểm thử tích hợp Săn Boss gốc (Tấn Công Thứ Nguyên / TAB_BossLevel / TAB_BossLevelReward). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalBossApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalBossCatalog bossCatalog;
    @Autowired private OriginalBossStateRepository bossStateRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalItemStackRepository itemStackRepo;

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
    void catalogMatchesOriginalApkBossTables() {
        assertEquals(6, bossCatalog.brackets().size());
        assertEquals(11, bossCatalog.milestones().size());
        assertEquals(2, bossCatalog.freeAttempts());
        assertEquals(2, bossCatalog.buyAttempts());
        assertEquals(List.of(100, 200), bossCatalog.buyPrices());
        assertEquals(8, bossCatalog.openHour());
        assertEquals(22, bossCatalog.closeHour());

        var b1 = bossCatalog.bracketForLevel(50);
        assertEquals(1, b1.id());
        assertEquals(30010, b1.everyReward());
        assertEquals(56001L, b1.monsters().get(0).monsterId());
        assertEquals("Kurumi", bossCatalog.monster(56001L).name());
        assertEquals(425091L, bossCatalog.monster(56001L).shapeId());

        assertEquals(2, bossCatalog.bracketForLevel(110).id());
        assertEquals(6, bossCatalog.bracketForLevel(200).id());

        assertEquals(2000L, bossCatalog.milestones().get(0).damageThreshold());
        assertEquals(30011, bossCatalog.milestones().get(0).rewardDropId());
        assertEquals(230000L, bossCatalog.milestones().get(10).damageThreshold());
        assertEquals(30009, bossCatalog.milestones().get(10).rewardDropId());
    }

    @Test
    void bossFlowGuardsEmptyFormationDealsDamageBuysAttemptsAndClaimsMilestone() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Overview ban đầu: 2 lượt miễn phí, 2 lượt mua (100/200 KC), 11 mốc sát thương
        JsonNode ov = getJson(session, "/api/original/boss");
        assertEquals("Kurumi", ov.path("bossName").asText());
        assertEquals(425091L, ov.path("shapeId").asLong());
        assertEquals(2, ov.path("attemptsLeft").asInt());
        assertEquals(2, ov.path("freeAttemptsTotal").asInt());
        assertEquals(0, ov.path("buyUsed").asInt());
        assertEquals(2, ov.path("buyLimit").asInt());
        assertEquals(100L, ov.path("nextBuyCost").asLong());
        assertEquals(11, ov.path("milestones").size());
        assertEquals(2, ov.path("everyReward").size());

        // 2. Đội hình canonical trống → 400 "Chưa bày trận" và không trừ lượt
        mockMvc.perform(post("/api/original/boss/challenge").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Chưa bày trận"));
        assertEquals(2, getJson(session, "/api/original/boss").path("attemptsLeft").asInt());

        // 3. Có đội hình gốc → khiêu chiến thành công, đánh với Kurumi (sanim_425091), nhận EveryReward (8037×50 + Vàng 50k)
        ensureTutorialLineup(session);
        PlayerProfile beforeBattle = playerRepo.findById(playerId).orElseThrow();
        long goldBefore = beforeBattle.getGold();
        long attackPtsBefore = itemStackRepo.findByPlayerIdAndItemId(playerId, 8037)
                .map(s -> s.getCount()).orElse(0L);

        JsonNode ch = postJson(session, "/api/original/boss/challenge");
        assertTrue(ch.path("battle").path("events").isArray());
        boolean hasKurumi = false;
        for (JsonNode u : ch.path("battle").path("initialUnits")) {
            if ("sanim_425091".equals(u.path("assetKey").asText())) {
                hasKurumi = true;
                break;
            }
        }
        assertTrue(hasKurumi, "Trận Boss phải chứa Kurumi (sanim_425091)");
        assertEquals(1, ch.path("overview").path("attemptsLeft").asInt());
        assertTrue(ch.path("damageDealt").asLong() >= 0L);
        assertEquals(2, ch.path("award").size());

        PlayerProfile afterBattle = playerRepo.findById(playerId).orElseThrow();
        assertEquals(goldBefore + 50_000L, afterBattle.getGold());
        long attackPtsAfter = itemStackRepo.findByPlayerIdAndItemId(playerId, 8037)
                .map(s -> s.getCount()).orElse(0L);
        assertEquals(attackPtsBefore + 50L, attackPtsAfter);

        // 4. Mua lượt theo TAB_PurchaseTimes[12]: lần 1 = 100 KC, lần 2 = 200 KC, lần 3 → 409 Conflict
        afterBattle.setGems(Math.max(afterBattle.getGems(), 1000L));
        playerRepo.save(afterBattle);
        long gemsBeforeBuy = playerRepo.findById(playerId).orElseThrow().getGems();

        JsonNode buy1 = postJson(session, "/api/original/boss/buy");
        assertEquals(100L, buy1.path("gemsSpent").asLong());
        assertEquals(gemsBeforeBuy - 100L, buy1.path("gemsRemaining").asLong());
        assertEquals(2, buy1.path("overview").path("attemptsLeft").asInt());
        assertEquals(1, buy1.path("overview").path("buyUsed").asInt());
        assertEquals(200L, buy1.path("overview").path("nextBuyCost").asLong());

        JsonNode buy2 = postJson(session, "/api/original/boss/buy");
        assertEquals(200L, buy2.path("gemsSpent").asLong());
        assertEquals(gemsBeforeBuy - 300L, buy2.path("gemsRemaining").asLong());
        assertEquals(3, buy2.path("overview").path("attemptsLeft").asInt());
        assertEquals(2, buy2.path("overview").path("buyUsed").asInt());
        assertEquals(-1L, buy2.path("overview").path("nextBuyCost").asLong());

        mockMvc.perform(post("/api/original/boss/buy").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Nhận mốc sát thương TAB_BossLevelReward: chưa đạt 230.000 → 409; đạt 2.000 → nhận Drop 30011 (8037×200 + Vàng 50k)
        mockMvc.perform(post("/api/original/boss/milestones/230000/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/original/boss/milestones/999999/claim").session(session).with(csrf()))
                .andExpect(status().isBadRequest());

        OriginalBossState st = bossStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setDailyDamage(Math.max(st.getDailyDamage(), 5_000L));
        bossStateRepo.save(st);

        long goldBeforeClaim = playerRepo.findById(playerId).orElseThrow().getGold();
        long ptsBeforeClaim = itemStackRepo.findByPlayerIdAndItemId(playerId, 8037)
                .map(s -> s.getCount()).orElse(0L);

        JsonNode claim = postJson(session, "/api/original/boss/milestones/2000/claim");
        assertEquals(2000L, claim.path("damageThreshold").asLong());
        assertEquals(2, claim.path("award").size());
        assertTrue(claim.path("overview").path("milestones").get(0).path("claimed").asBoolean());
        assertFalse(claim.path("overview").path("milestones").get(0).path("claimable").asBoolean());

        assertEquals(goldBeforeClaim + 50_000L, playerRepo.findById(playerId).orElseThrow().getGold());
        assertEquals(ptsBeforeClaim + 200L,
                itemStackRepo.findByPlayerIdAndItemId(playerId, 8037).map(s -> s.getCount()).orElse(0L));

        // Nhận lại mốc 2000 → 409 Conflict
        mockMvc.perform(post("/api/original/boss/milestones/2000/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());
    }
}
