package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalVipCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.WelfareService;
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

/** C4 — Kiểm thử tích hợp Quà VIP gốc (TAB_VipPrivilege / TAB_Vip / TAB_VipShow / recharge_pb). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalVipApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalVipCatalog vipCatalog;
    @Autowired private WelfareService welfareService;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkVipTables() {
        assertEquals(21, vipCatalog.maxVipLevel());
        assertEquals(18, vipCatalog.svipThreshold());
        assertEquals("VIP 0", vipCatalog.displayLabel(0));
        assertEquals("VIP 18", vipCatalog.displayLabel(18));
        assertEquals("SVIP 1", vipCatalog.displayLabel(19));

        var v0 = vipCatalog.get(0);
        assertEquals(0L, v0.vipExp());
        assertEquals(0L, v0.costAmount());
        assertEquals(12, v0.hangUpHours());

        var v1 = vipCatalog.get(1);
        assertEquals(60L, v1.vipExp());
        assertEquals(238L, v1.costAmount());
        assertEquals(888L, v1.originalCost());
        assertEquals(14, v1.hangUpHours());
        assertEquals(10, v1.hangUpPlayerExpBonusPct());
        assertEquals("Nhiều Vàng", v1.title());
        assertFalse(v1.privileges().isEmpty());

        assertEquals(0, vipCatalog.vipLevelForExp(0));
        assertEquals(1, vipCatalog.vipLevelForExp(60));
        assertEquals(2, vipCatalog.vipLevelForExp(300));
        assertTrue(vipCatalog.bannerFor(33, 0).contains("Kakarot"));
    }

    @Test
    void claimVip0FreeAndVip1WithDiamondsAfterVipExpGain() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        long playerId = ((Number) session.getAttribute("ACADEMY_GUEST_PLAYER_ID")).longValue();
        PlayerProfile before = playerRepo.findById(playerId).orElseThrow();
        long goldBefore = before.getGold();
        long gemsBefore = before.getGems();
        int normalTicketsBefore = before.getNormalSummonTickets();
        long stonesBefore = before.getBreakthroughStones();

        // 1. Mặc định VIP 0, hiển thị VIP 0..10 (11 mốc), VIP 0 miễn phí và nhận được ngay
        JsonNode ov = getJson(session, "/api/original/vip");
        assertEquals(0, ov.path("vipLevel").asInt());
        assertEquals("VIP 0", ov.path("displayLabel").asText());
        assertEquals(60L, ov.path("nextVipExp").asLong());
        assertEquals(12, ov.path("hangUpHours").asInt());
        assertEquals(11, ov.path("tiers").size());
        assertTrue(ov.path("tiers").get(0).path("unlocked").asBoolean());
        assertTrue(ov.path("tiers").get(0).path("claimable").asBoolean());
        assertEquals(0L, ov.path("tiers").get(0).path("costAmount").asLong());

        // 2. Chưa đạt VIP 1 → từ chối 409 Conflict
        mockMvc.perform(post("/api/original/vip/claim/1").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 3. Nhận gói VIP 0 miễn phí (0 KC): +30.000 Vàng, +2 Vé Thường, +100 Đá Tiến Bậc
        JsonNode claim0 = postJson(session, "/api/original/vip/claim/0");
        assertEquals(0, claim0.path("claimedVipLevel").asInt());
        assertEquals(0L, claim0.path("gemsSpent").asLong());
        assertEquals(3, claim0.path("award").size());
        PlayerProfile after0 = playerRepo.findById(playerId).orElseThrow();
        assertEquals(goldBefore + 30_000, after0.getGold());
        assertEquals(gemsBefore, after0.getGems());
        assertEquals(normalTicketsBefore + 2, after0.getNormalSummonTickets());
        assertEquals(stonesBefore + 100, after0.getBreakthroughStones());

        // Nhận lại VIP 0 lần 2 → từ chối 409 Conflict
        mockMvc.perform(post("/api/original/vip/claim/0").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 4. Tích đủ 60 EXP VIP → đạt VIP 1 (14h treo máy, +10% EXP), mua gói VIP 1 giá 238 KC (TAB_VipPrivilege)
        welfareService.addVipExp(playerId, 60L);
        JsonNode ov1 = getJson(session, "/api/original/vip");
        assertEquals(1, ov1.path("vipLevel").asInt());
        assertEquals(14, ov1.path("hangUpHours").asInt());
        assertEquals(10, ov1.path("hangUpPlayerExpBonusPct").asInt());
        assertEquals(300L, ov1.path("nextVipExp").asLong());

        // Đảm bảo có đủ 238 KC để kiểm thử trừ KC chuẩn xác
        PlayerProfile p1 = playerRepo.findById(playerId).orElseThrow();
        if (p1.getGems() < 238L) {
            p1.setGems(1_000L);
            playerRepo.save(p1);
        }
        long gemsBeforeVip1 = playerRepo.findById(playerId).orElseThrow().getGems();
        long goldBeforeVip1 = playerRepo.findById(playerId).orElseThrow().getGold();
        int premiumBeforeVip1 = playerRepo.findById(playerId).orElseThrow().getSummonTickets();

        JsonNode claim1 = postJson(session, "/api/original/vip/claim/1");
        assertEquals(1, claim1.path("claimedVipLevel").asInt());
        assertEquals(238L, claim1.path("gemsSpent").asLong());
        PlayerProfile after1 = playerRepo.findById(playerId).orElseThrow();
        assertEquals(gemsBeforeVip1 - 238L, after1.getGems());
        assertEquals(goldBeforeVip1 + 200_000L, after1.getGold());
        assertEquals(premiumBeforeVip1 + 2, after1.getSummonTickets());

        // 5. Đặc quyền VIP 1 áp dụng thật sang Chinh chiến (treo máy 14h) và Phó bản ngày (+1 lượt mua)
        JsonNode chapter = getJson(session, "/api/original/chapter");
        assertEquals(1, chapter.path("vipLevel").asInt());
        assertEquals(14 * 3600L, chapter.path("hangup").path("maxSeconds").asLong());
        JsonNode instances = getJson(session, "/api/original/instances");
        assertTrue(instances.isArray() && instances.size() > 0);
        assertEquals(1, instances.get(0).path("buyLeft").asInt());
    }
}
