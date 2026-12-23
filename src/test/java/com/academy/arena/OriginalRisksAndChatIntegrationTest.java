package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalRisksCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.service.OriginalDropService;
import com.academy.arena.service.OriginalRisksService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * C8 (Thám Hiểm / Phái Cử gốc: TAB_AdventureMission + TAB_AdventureType) &
 * G9 (Trò chuyện kênh Thế giới / Bang hội) — kiểm thử tích hợp API & quy tắc nghiệp vụ.
 */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalRisksAndChatIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalRisksCatalog risksCatalog;
    @Autowired private OriginalDropService dropService;
    @Autowired private OriginalHeroCatalog heroCatalog;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalItemStackRepository itemStackRepo;
    @Autowired private com.academy.arena.repository.OriginalRisksStateRepository risksStateRepo;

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

    private JsonNode mainTask20(MockHttpSession s) throws Exception {
        for (JsonNode t : getJson(s, "/api/original/missions").path("mainTasks")) {
            if (t.path("id").asInt() == 20) return t;
        }
        throw new AssertionError("Thiếu Nhiệm Vụ Chính 20");
    }

    private OriginalHeroInstance grantHeroWithRace(long playerId, int targetRace, int stars) {
        for (JsonNode h : heroCatalog.getAllHeroes()) {
            if (h.path("playable").asBoolean(false) && h.path("race").asInt(0) == targetRace) {
                OriginalHeroInstance inst = new OriginalHeroInstance();
                inst.setPlayerId(playerId);
                inst.setOriginalHeroId(h.path("id").asLong());
                inst.setLevel(80);
                inst.setBreakthrough(2);
                inst.setStars(stars);
                inst.setShards(0);
                return heroRepo.save(inst);
            }
        }
        throw new IllegalStateException("No playable hero found for race " + targetRace);
    }

    @Test
    void catalogHasAll69Missions7RandTypesAndZeroMissingDrops() {
        assertEquals(69, risksCatalog.missionCount());
        assertEquals(7, risksCatalog.randTypeCount());
        for (var m : risksCatalog.allMissions()) {
            assertTrue(m.rewardDropId() > 0, "Mission " + m.id() + " must have rewardDropId");
            assertTrue(dropService.exists(m.rewardDropId()),
                    "DropID " + m.rewardDropId() + " for mission " + m.id() + " must exist in original-drops.json");
            assertFalse(dropService.preview(m.rewardDropId()).isEmpty(),
                    "DropID " + m.rewardDropId() + " preview must not be empty");
        }
    }

    /** TAB_GuideTask 5110 → 5111: phái đi xong là hoàn thành "Nhận 1 lần nhiệm vụ Lịch Luyện", không đợi nhận thưởng. */
    @Test
    void mainTask20CompletesAsSoonAsAMissionIsDispatched() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        getJson(session, "/api/original/risks");
        assertFalse(mainTask20(session).path("claimable").asBoolean());

        var st = risksStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setMissionsJson(st.getMissionsJson().replaceFirst("\"IDLE\"", "\"IN_PROGRESS\""));
        risksStateRepo.save(st);
        assertTrue(mainTask20(session).path("claimable").asBoolean());
    }

    @Test
    void risksFullFlowDispatchGuardsChaosWildcardRefreshSpeedUpAndClaimAll() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Overview lần đầu: 6 nhiệm vụ, >= 10.000 Điểm Lịch Luyện, 2 lượt làm mới miễn phí, phí KC = 30
        JsonNode ov = getJson(session, "/api/original/risks");
        assertEquals(6, ov.path("missions").size());
        assertTrue(ov.path("riskValue").asLong() >= 10_000L);
        assertEquals(OriginalRisksService.riskValueLimitForLevel(1), ov.path("riskValueMax").asLong());
        assertEquals(2, ov.path("freeRefreshLeft").asInt());
        assertEquals(30, ov.path("refreshGemCost").asInt());
        assertEquals(1006, ov.path("refreshTicketItemId").asInt());
        assertEquals(0, OriginalRisksService.computeSpeedUpGemCost(59));
        assertEquals(20, OriginalRisksService.computeSpeedUpGemCost(120));
        assertEquals(30, OriginalRisksService.computeSpeedUpGemCost(180));
        assertEquals(40, OriginalRisksService.computeSpeedUpGemCost(240));
        assertEquals(50, OriginalRisksService.computeSpeedUpGemCost(480));

        // Cấp đội hình đủ hệ (1..5 + 2 tướng Hỗn Loạn 7) ở 6★ để test điều kiện & wildcard
        Map<Integer, List<Long>> byRace = new HashMap<>();
        for (int r = 1; r <= 5; r++) {
            byRace.put(r, List.of(
                    grantHeroWithRace(playerId, r, 6).getId(),
                    grantHeroWithRace(playerId, r, 6).getId()
            ));
        }
        long chaos1 = grantHeroWithRace(playerId, 7, 6).getId();
        long chaos2 = grantHeroWithRace(playerId, 7, 6).getId();
        long lowStarHero = grantHeroWithRace(playerId, 1, 1).getId();

        // 2. Chọn nhiệm vụ đầu tiên, kiểm tra chặn thiếu số lượng tướng
        JsonNode m0 = ov.path("missions").get(0);
        int slot0 = m0.path("slotId").asInt();
        int need0 = m0.path("needHero").asInt();
        long riskBefore = ov.path("riskValue").asLong();
        int cost0 = m0.path("costAmount").asInt();

        mockMvc.perform(post("/api/original/risks/" + slot0 + "/dispatch")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("heroInstanceIds", List.of(lowStarHero)))))
                .andExpect(status().isBadRequest());

        // 3. Phái cử nhiệm vụ 0 bằng tướng Hỗn Loạn (wildcard cho mọi hệ) + tướng khác
        List<Long> pick0 = new ArrayList<>();
        pick0.add(chaos1);
        if (need0 >= 2) pick0.add(chaos2);
        for (int r = 1; pick0.size() < need0 && r <= 5; r++) {
            pick0.add(byRace.get(r).get(0));
        }
        JsonNode disp0 = postJson(session, "/api/original/risks/" + slot0 + "/dispatch", Map.of("heroInstanceIds", pick0));
        assertEquals(riskBefore - cost0, disp0.path("overview").path("riskValue").asLong());
        assertTrue(disp0.path("overview").path("busyHeroInstanceIds").size() >= need0);

        // 4. Chặn dùng lại anh hùng đang bận cho nhiệm vụ khác
        // Kiểm tra thứ tự sắp xếp chuẩn APK: IDLE đứng trước IN_PROGRESS
        assertEquals("IDLE", disp0.path("overview").path("missions").get(0).path("status").asText());
        assertEquals("IN_PROGRESS", disp0.path("overview").path("missions").get(5).path("status").asText());
        JsonNode m1 = disp0.path("overview").path("missions").get(0);
        int slot1 = m1.path("slotId").asInt();
        int need1 = m1.path("needHero").asInt();
        List<Long> overlapPick = new ArrayList<>();
        overlapPick.add(chaos1); // đang bận ở slot0!
        for (int r = 1; overlapPick.size() < need1 && r <= 5; r++) {
            overlapPick.add(byRace.get(r).get(1));
        }
        mockMvc.perform(post("/api/original/risks/" + slot1 + "/dispatch")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("heroInstanceIds", overlapPick))))
                .andExpect(status().isConflict());

        // 5. Làm mới: 2 lượt miễn phí giữ nguyên nhiệm vụ đang phái cử (slot0), lượt 3 ưu tiên Vé 1006 rồi mới trừ 30 KC
        JsonNode ref1 = postJson(session, "/api/original/risks/refresh", null);
        assertEquals(1, ref1.path("overview").path("freeRefreshLeft").asInt());
        JsonNode ref = postJson(session, "/api/original/risks/refresh", null);
        assertEquals(0, ref.path("overview").path("freeRefreshLeft").asInt());
        boolean keptSlot0 = false;
        for (JsonNode m : ref.path("overview").path("missions")) {
            if (m.path("slotId").asInt() == slot0 && "IN_PROGRESS".equals(m.path("status").asText())) {
                keptSlot0 = true;
            }
        }
        assertTrue(keptSlot0, "Free refresh must preserve IN_PROGRESS missions");

        // Cấp 1 Vé Làm Mới Lịch Luyện (1006) → lượt tiếp theo tiêu vé, KHÔNG trừ Kim Cương
        itemStackRepo.findByPlayerIdAndItemId(playerId, 1006).ifPresentOrElse(
                st -> { st.setCount(1); itemStackRepo.save(st); },
                () -> itemStackRepo.save(new OriginalItemStack(playerId, 1006, 1))
        );
        long gemsBeforeTicket = ref.path("overview").path("gems").asLong();
        JsonNode refTicket = postJson(session, "/api/original/risks/refresh", null);
        assertEquals(0L, refTicket.path("overview").path("refreshTicketCount").asLong());
        assertEquals(gemsBeforeTicket, refTicket.path("overview").path("gems").asLong(), "Ticket refresh must not spend gems");

        // Hết vé → lượt tiếp theo trừ đúng 30 KC (TAB_GlobleValue[10036])
        JsonNode refGem = postJson(session, "/api/original/risks/refresh", null);
        assertEquals(gemsBeforeTicket - 30L, refGem.path("overview").path("gems").asLong(), "Gem refresh must cost 30 KC");

        // 6. Tăng tốc slot0 → chuyển sang COMPLETED → Claim nhận thưởng thật
        long gemsBeforeSpeed = refGem.path("overview").path("gems").asLong();
        JsonNode sped = postJson(session, "/api/original/risks/" + slot0 + "/speed-up", null);
        assertTrue(sped.path("overview").path("gems").asLong() < gemsBeforeSpeed);
        assertEquals(1, sped.path("overview").path("claimableCount").asInt());

        JsonNode claimed = postJson(session, "/api/original/risks/" + slot0 + "/claim", null);
        assertFalse(claimed.path("rewards").isEmpty(), "Claimed mission must grant real drop rewards");
        assertEquals(1, claimed.path("overview").path("totalCompleted").asInt());
        assertEquals(0, claimed.path("overview").path("claimableCount").asInt());

        // 7. Phái cử 1 nhiệm vụ nữa, tăng tốc và dùng Nhận nhanh (claim-all)
        JsonNode nextIdle = claimed.path("overview").path("missions").get(0);
        int slotNext = nextIdle.path("slotId").asInt();
        int needNext = nextIdle.path("needHero").asInt();
        List<Long> pickNext = new ArrayList<>();
        pickNext.add(chaos1);
        if (needNext >= 2) pickNext.add(chaos2);
        for (int r = 1; pickNext.size() < needNext && r <= 5; r++) {
            pickNext.add(byRace.get(r).get(0));
        }
        postJson(session, "/api/original/risks/" + slotNext + "/dispatch", Map.of("heroInstanceIds", pickNext));
        postJson(session, "/api/original/risks/" + slotNext + "/speed-up", null);
        JsonNode claimedAll = postJson(session, "/api/original/risks/claim-all", null);
        assertFalse(claimedAll.path("rewards").isEmpty());
        assertEquals(2, claimedAll.path("overview").path("totalCompleted").asInt());
    }

    @Test
    void chatWorldAndGuildApiWorksEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");

        // 1. Kênh Thế giới gửi & đọc lại được tin nhắn
        String text = "Xin chao Hoc Vien Ba Vuong C8!";
        JsonNode sent = postJson(session, "/api/chat", Map.of("channel", "WORLD", "content", text));
        assertEquals("WORLD", sent.path("channel").asText());
        boolean found = false;
        for (JsonNode m : sent.path("messages")) {
            if (text.equals(m.path("content").asText()) && m.path("mine").asBoolean(false)) {
                found = true;
            }
        }
        assertTrue(found, "World chat feed should contain newly sent message");

        // 2. Kênh Bang hội trả về guildAvailable=false khi chưa vào Bang
        JsonNode guildFeed = getJson(session, "/api/chat?channel=GUILD&afterId=0");
        assertEquals("GUILD", guildFeed.path("channel").asText());
        assertFalse(guildFeed.path("guildAvailable").asBoolean());
        assertEquals(0, guildFeed.path("messages").size());
    }
}
