package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Epic 11 (BL-51, BL-52): Triệu Hồi 3 banner, điểm triệu hồi, Tốc chiến 1 miễn phí + Kim Cương, vật phẩm rơi treo máy. */
@SpringBootTest
@AutoConfigureMockMvc
class Epic11ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private PlayerProfileRepository playerRepo;

    private JsonNode json(String body) throws Exception {
        return objectMapper.readTree(body);
    }

    private long playerId(MockHttpSession s) throws Exception {
        return json(mockMvc.perform(get("/api/state").session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString()).get("profile").get("id").asLong();
    }

    @Test
    void summonBannersFreeDailyPullsAndPointsRedeem() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long pid = playerId(s);

        JsonNode info = json(mockMvc.perform(get("/api/summon/info").session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertTrue(info.get("freeNormalAvailable").asBoolean());
        assertTrue(info.get("freePremiumAvailable").asBoolean());
        assertEquals(1000, info.get("summonPointsGoal").asInt());
        int ticketsBefore = info.get("premiumTickets").asInt();
        long gemsBefore = info.get("gems").asLong();

        // Lượt miễn phí Cao cấp: không trừ vé/kim cương, +20 điểm
        JsonNode r1 = json(mockMvc.perform(post("/api/summon").param("count", "1").param("banner", "PREMIUM")
                .session(s).with(csrf())).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertTrue(r1.get("usedFreePull").asBoolean());
        assertEquals(ticketsBefore, r1.get("info").get("premiumTickets").asInt());
        assertEquals(gemsBefore, r1.get("info").get("gems").asLong());
        assertFalse(r1.get("info").get("freePremiumAvailable").asBoolean());
        assertEquals(20, r1.get("info").get("summonPoints").asInt());

        // Lượt miễn phí Thường: +1 điểm; lượt Thường thứ 2 không có vé → 409
        JsonNode r2 = json(mockMvc.perform(post("/api/summon").param("count", "1").param("banner", "NORMAL")
                .session(s).with(csrf())).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertTrue(r2.get("usedFreePull").asBoolean());
        assertEquals(21, r2.get("info").get("summonPoints").asInt());
        mockMvc.perform(post("/api/summon").param("count", "1").param("banner", "NORMAL").session(s).with(csrf()))
                .andExpect(status().isConflict());

        // Tình bạn: thiếu điểm → 409; có 20 điểm → x1 trừ 10, +2 điểm triệu hồi
        mockMvc.perform(post("/api/summon").param("count", "1").param("banner", "FRIENDSHIP").session(s).with(csrf()))
                .andExpect(status().isConflict());
        PlayerProfile p = playerRepo.findById(pid).orElseThrow();
        p.setFriendshipPoints(20);
        p.setSummonPoints(998);
        playerRepo.save(p);
        JsonNode r3 = json(mockMvc.perform(post("/api/summon").param("count", "1").param("banner", "FRIENDSHIP")
                .session(s).with(csrf())).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(10, r3.get("info").get("friendshipPoints").asInt());
        assertEquals(1000, r3.get("info").get("summonPoints").asInt());

        // Đủ 1000 điểm → đổi 1 tướng 5★ (SSR)
        JsonNode r4 = json(mockMvc.perform(post("/api/summon/points/redeem").session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals("SSR", r4.get("pulls").get(0).get("rarity").asText());
        assertEquals(0, r4.get("info").get("summonPoints").asInt());
        mockMvc.perform(post("/api/summon/points/redeem").session(s).with(csrf()))
                .andExpect(status().isConflict());

        // API cũ (không truyền banner) vẫn là Cao cấp; hết lượt miễn phí nên trừ vé
        JsonNode r5 = json(mockMvc.perform(post("/api/summon").param("count", "1").session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals("PREMIUM", r5.get("banner").asText());
        assertFalse(r5.get("usedFreePull").asBoolean());
    }

    @Test
    void quickBattleFirstFreeThenCostsGemsAndAfkDropsTickets() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long pid = playerId(s);
        PlayerProfile p = playerRepo.findById(pid).orElseThrow();
        p.setGems(1000);
        p.setLastAfkClaimAt(Instant.now().minusSeconds(6 * 3600));
        playerRepo.save(p);

        JsonNode afk = json(mockMvc.perform(get("/api/state").session(s)).andReturn().getResponse().getContentAsString()).get("afkStatus");
        assertEquals(0L, afk.get("nextQuickBattleGemCost").asLong());
        assertEquals(3, afk.get("accruedNormalTickets").asInt());        // 6h / 120 phút
        assertEquals(12, afk.get("accruedFriendshipPoints").asInt());    // 6h / 30 phút

        JsonNode claim = json(mockMvc.perform(post("/api/afk/claim").session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(3, claim.get("normalTicketsGained").asInt());
        assertEquals(12, claim.get("friendshipPointsGained").asInt());

        JsonNode q1 = json(mockMvc.perform(post("/api/afk/quick-battle").session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(0L, q1.get("gemsSpent").asLong());
        JsonNode q2 = json(mockMvc.perform(post("/api/afk/quick-battle").session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(50L, q2.get("gemsSpent").asLong());
        assertEquals(950L, playerRepo.findById(pid).orElseThrow().getGems());
    }
}
