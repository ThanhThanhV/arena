package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalRisksState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalRisksStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.OriginalRisksService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.containsString;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F16 — Kiểm thử tích hợp Thám Hiểm / Phái Cử gốc (adventure_pb / UIRisks / UIRisksDispatch):
 * - Bảng 6 nhiệm vụ từ TAB_AdventureMission, tiêu Điểm Lịch Luyện 8003 (I1) & chặn vượt RiskValueLimit khi treo máy (Luật 14 #6)
 * - Phái cử, chặn dùng trùng tướng đang bận, giải phóng tham chiếu khi unequipEverythingFromHero (I13)
 * - Tăng tốc động (u_SpeedUp), nhận lẻ & nhận nhanh, đếm nhiệm vụ ngày TYPE_RISKS (I5)
 * - Làm mới (2 miễn phí → vé 1006 → 30 KC), reset 0h giữ nhiệm vụ đang phái/đã xong (I7) và dọn Guest (I10).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F16OriginalRisksIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalHeroCatalog heroCatalog;
    @Autowired private OriginalItemStackRepository stackRepo;
    @Autowired private OriginalRisksStateRepository risksRepo;
    @Autowired private OriginalCampaignStateRepository campaignRepo;
    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url, Object body) throws Exception {
        var req = post(url).session(s).with(csrf());
        if (body != null) {
            req = req.contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(body));
        }
        return objectMapper.readTree(mockMvc.perform(req).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private OriginalHeroInstance grantHighChaosHero(long playerId, int stars) {
        // Tìm tướng hệ Hỗn Loạn (race=7)
        long heroId = 0L;
        for (JsonNode meta : heroCatalog.getAllHeroes()) {
            if (meta.path("playable").asBoolean(false) && meta.path("race").asInt(0) == 7) {
                heroId = meta.path("id").asLong(0L);
                break;
            }
        }
        assertTrue(heroId > 0L, "Catalog phải có ít nhất 1 tướng hệ Hỗn Loạn (race=7)");
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(playerId);
        inst.setOriginalHeroId(heroId);
        inst.setLevel(100);
        inst.setStars(stars);
        inst.setBreakthrough(5);
        inst.setShards(0);
        return heroRepo.save(inst);
    }

    @Test
    void risksFullLifecycleDispatchBusyHeroReleaseSpeedUpClaimRefreshAndReset() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(20);
        p.setGems(10_000L);
        playerRepo.save(p);

        // Cấp 8 tướng Hỗn Loạn 10★ để đáp ứng mọi yêu cầu sao & hệ (multiset race=7 bù 1-1)
        List<Long> chaosIds = new ArrayList<>();
        for (int i = 0; i < 8; i++) {
            chaosIds.add(grantHighChaosHero(playerId, 10).getId());
        }

        // 1. Khởi tạo bảng 6 nhiệm vụ, hồi sàn 10.000 Điểm Lịch Luyện (8003) & riskValueMax = 22.000 (Lv20)
        JsonNode ov = getJson(session, "/api/original/risks");
        assertEquals(6, ov.path("missions").size());
        assertEquals(22_000L, ov.path("riskValueMax").asLong());
        assertTrue(ov.path("riskValue").asLong() >= 10_000L);
        assertEquals(2, ov.path("freeRefreshLeft").asInt());

        JsonNode m0 = ov.path("missions").get(0);
        int slot0 = m0.path("slotId").asInt();
        int needHero0 = m0.path("needHero").asInt();
        long cost0 = m0.path("costAmount").asLong();
        long riskBefore = ov.path("riskValue").asLong();

        List<Long> picked0 = chaosIds.subList(0, needHero0);
        JsonNode disp0 = postJson(session, "/api/original/risks/" + slot0 + "/dispatch", Map.of("heroInstanceIds", picked0));
        assertEquals(riskBefore - cost0, disp0.path("overview").path("riskValue").asLong(), "Phái cử phải trừ đúng Điểm Lịch Luyện 8003");
        assertEquals(needHero0, disp0.path("overview").path("busyHeroInstanceIds").size());

        // 2. Chặn dùng lại anh hùng đang bận cho nhiệm vụ thứ 2 → 409 Conflict
        JsonNode m1 = null;
        for (JsonNode m : disp0.path("overview").path("missions")) {
            if ("IDLE".equals(m.path("status").asText())) { m1 = m; break; }
        }
        assertNotNull(m1);
        int slot1 = m1.path("slotId").asInt();
        int needHero1 = m1.path("needHero").asInt();
        List<Long> overlapPick = new ArrayList<>();
        overlapPick.add(picked0.get(0));
        for (int i = 0; overlapPick.size() < needHero1; i++) {
            overlapPick.add(chaosIds.get(4 + i));
        }
        mockMvc.perform(post("/api/original/risks/" + slot1 + "/dispatch")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("heroInstanceIds", overlapPick))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message", containsString("đang thực hiện")));

        // 3. I13: unequipEverythingFromHero gỡ sạch tham chiếu tướng bị tiêu hao khỏi danh sách busyHeroInstanceIds
        loadoutService.unequipEverythingFromHero(playerId, picked0.get(0));
        JsonNode afterRelease = getJson(session, "/api/original/risks");
        boolean stillBusy = false;
        for (JsonNode idNode : afterRelease.path("busyHeroInstanceIds")) {
            if (idNode.asLong() == picked0.get(0)) stillBusy = true;
        }
        assertFalse(stillBusy, "unequipEverythingFromHero phải giải phóng heroId khỏi OriginalRisksState (I13)");

        // 4. Tăng tốc nhiệm vụ 0 → COMPLETED, rồi Nhận thưởng → cộng totalCompleted & ghi tiến độ nhiệm vụ (I5)
        JsonNode sp = postJson(session, "/api/original/risks/" + slot0 + "/speed-up", null);
        assertEquals(1, sp.path("overview").path("claimableCount").asInt());

        JsonNode cl = postJson(session, "/api/original/risks/" + slot0 + "/claim", null);
        assertFalse(cl.path("rewards").isEmpty(), "Nhận thưởng nhiệm vụ Phái Cử phải trao vật phẩm thật (I1)");
        assertEquals(1, cl.path("overview").path("totalCompleted").asInt());

        // 5. Làm mới: 2 miễn phí → dùng Vé 1006 → dùng 30 KC
        postJson(session, "/api/original/risks/refresh", null);
        postJson(session, "/api/original/risks/refresh", null);
        JsonNode afterFree = getJson(session, "/api/original/risks");
        assertEquals(0, afterFree.path("freeRefreshLeft").asInt());

        // Cấp 1 Vé làm mới (1006) → làm mới dùng vé, không trừ Kim Cương
        stackRepo.save(new OriginalItemStack(playerId, OriginalRisksService.REFRESH_TICKET_ITEM_ID, 1L));
        long gemsBeforeTicket = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode ticketRef = postJson(session, "/api/original/risks/refresh", null);
        assertTrue(ticketRef.path("message").asText().contains("Vé Làm Mới"));
        assertEquals(gemsBeforeTicket, playerRepo.findById(playerId).orElseThrow().getGems());

        // Hết vé → tốn 30 KC
        postJson(session, "/api/original/risks/refresh", null);
        assertEquals(gemsBeforeTicket - 30L, playerRepo.findById(playerId).orElseThrow().getGems());

        // 6. Reset 0h (I7): khôi phục 2 lượt làm mới miễn phí & giữ nguyên nhiệm vụ đang chạy
        JsonNode idleSlot = getJson(session, "/api/original/risks").path("missions").get(0);
        int pinnedSlotId = idleSlot.path("slotId").asInt();
        int pinnedNeed = idleSlot.path("needHero").asInt();
        postJson(session, "/api/original/risks/" + pinnedSlotId + "/dispatch",
                Map.of("heroInstanceIds", chaosIds.subList(0, pinnedNeed)));

        OriginalRisksState rst = risksRepo.findByPlayerId(playerId).orElseThrow();
        rst.setDailyResetDate(GameTime.today().minusDays(1));
        risksRepo.save(rst);

        JsonNode nextDay = getJson(session, "/api/original/risks");
        assertEquals(2, nextDay.path("freeRefreshLeft").asInt(), "Qua ngày mới phải hồi 2 lượt làm mới miễn phí");
        boolean keptRunning = false;
        for (JsonNode m : nextDay.path("missions")) {
            if (m.path("slotId").asInt() == pinnedSlotId && "IN_PROGRESS".equals(m.path("status").asText())) {
                keptRunning = true;
            }
        }
        assertTrue(keptRunning, "Reset 0h phải giữ nguyên nhiệm vụ đang phái cử");

        // 7. I10: Guest cleanup xóa sạch original_risks_states
        assertTrue(risksRepo.findByPlayerId(playerId).isPresent());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(risksRepo.findByPlayerId(playerId).isEmpty(), "Guest cleanup phải xóa original_risks_states");
    }

    @Test
    void hangupClampsAdventurePointAtRoleExpRiskValueLimit() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // Lv.1 → RiskValueLimit = 6.000 (TAB_RoleExp)
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(1);
        playerRepo.save(p);

        getJson(session, "/api/original/chapter");
        OriginalCampaignState cst = campaignRepo.findByPlayerId(playerId).orElseThrow();
        cst.setBoxAwardAt(Instant.now().minus(6, ChronoUnit.HOURS));
        campaignRepo.save(cst);

        // Đặt 8003 đang sát trần: 5.950 / 6.000
        OriginalItemStack st = stackRepo.findByPlayerIdAndItemId(playerId, OriginalRewardService.ADVENTURE_POINT)
                .orElseGet(() -> new OriginalItemStack(playerId, OriginalRewardService.ADVENTURE_POINT, 0L));
        st.setCount(5_950L);
        stackRepo.save(st);

        postJson(session, "/api/original/chapter/hangup/claim", null);

        long after8003 = stackRepo.findByPlayerIdAndItemId(playerId, OriginalRewardService.ADVENTURE_POINT)
                .map(OriginalItemStack::getCount).orElse(0L);
        assertTrue(after8003 <= 6_000L,
                "Chuẩn Luật 14 #6 & TAB_RoleExp.RiskValueLimit: treo máy offline không được tích lũy 8003 vượt 6.000 (nhận được " + after8003 + ")");
    }
}
