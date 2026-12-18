package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog;
import com.academy.arena.domain.entity.OriginalDuelDiskState;
import com.academy.arena.repository.OriginalDuelDiskStateRepository;
import com.academy.arena.service.OriginalDuelDiskService;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** E4 — Kiểm thử tích hợp Duel Disk + Thẻ Quyết Đấu gốc (dueldisk_pb + card_pb). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalDuelDiskApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalDuelDiskCatalog catalog;
    @Autowired private OriginalDuelDiskStateRepository stateRepo;
    @Autowired private OriginalRewardService rewards;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkDuelDiskTables() {
        assertEquals(8, catalog.grades().size());
        assertEquals(240, catalog.maxLevel());
        assertEquals(4, catalog.holes().size());
        assertEquals(145, catalog.cards().size());
        assertEquals(19, catalog.families().size());
        assertEquals(3, catalog.packs().size());

        var g1 = catalog.grade(1);
        assertEquals(30, g1.maxLevel());
        assertEquals(2000, g1.attRatio());
        assertEquals(8, catalog.grade(8).grade());
        assertEquals(240, catalog.grade(8).maxLevel());
        assertEquals(5000, catalog.grade(8).attRatio());

        var redEyes = catalog.card(1110);
        assertNotNull(redEyes);
        assertEquals("Hắc Long Mắt Đỏ", redEyes.name());
        assertEquals(1710101, redEyes.itemId());
        assertEquals(1120, catalog.nextStarCard(redEyes).id());

        var uriaMax = catalog.card(4055);
        assertNotNull(uriaMax);
        assertEquals("Uria", uriaMax.name());
        assertEquals(5, uriaMax.evoLevel());
    }

    @Test
    void fullOriginalDuelDiskFlowLevelBreakthroughIdentifyEquipStarUpResolve() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Overview ban đầu: Lv.1, Bậc 1, 4 ô (chỉ ô 1 mở & MẶC ĐỊNH TRỐNG — không tự gắn thẻ vào ô), 19 dòng Sổ Tay
        JsonNode ov = getJson(session, "/api/original/duel-disk");
        assertEquals(1, ov.path("level").asInt());
        assertEquals(1, ov.path("grade").asInt());
        assertEquals(30, ov.path("maxLevelForGrade").asInt());
        assertEquals(20, ov.path("inheritPct").asInt());
        assertEquals(4, ov.path("holes").size());
        assertTrue(ov.path("holes").get(0).path("unlocked").asBoolean());
        assertFalse(ov.path("holes").get(1).path("unlocked").asBoolean());
        assertTrue(ov.path("holes").get(0).path("card").isNull() || ov.path("holes").get(0).path("card").isMissingNode(),
                "Mặc định cả 4 ô phải trống để không tự thi triển khi chưa cài Duel Disk");
        assertEquals(19, ov.path("handbook").size());

        // Người chơi chủ động gắn thẻ khởi đầu 1110 (Hắc Long Mắt Đỏ) vào Ô #1
        JsonNode eq1 = postJson(session, "/api/original/duel-disk/slots/1?cardConfigId=1110");
        assertEquals(1110, eq1.path("overview").path("holes").get(0).path("card").path("id").asInt());

        // 2. Tăng cấp 1 lần tiêu hao Thiên Niên Nhãn (1105) + Vàng (8001)
        long eyeBefore = rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE);
        JsonNode lvUp = postJson(session, "/api/original/duel-disk/level-up?times=1");
        assertEquals(2, lvUp.path("overview").path("level").asInt());
        assertEquals(eyeBefore - 5L, rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE));

        // Chưa đạt Lv.30 thì Tiến Bậc → 409 Conflict
        mockMvc.perform(post("/api/original/duel-disk/breakthrough").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Đặt Lv.30 → Tiến Bậc lên Bậc 2 thành công (mở Ô thẻ #2, trần Lv.60)
        OriginalDuelDiskState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setLevel(30);
        stateRepo.save(st);

        JsonNode brk = postJson(session, "/api/original/duel-disk/breakthrough");
        assertEquals(2, brk.path("overview").path("grade").asInt());
        assertEquals(60, brk.path("overview").path("maxLevelForGrade").asInt());
        assertTrue(brk.path("overview").path("holes").get(1).path("unlocked").asBoolean());

        // 3. Giám định gói thẻ 3503 (Thẻ Atem Thất Truyền) → nhận thẻ thật từ TAB_DuelCard
        JsonNode idRes = postJson(session, "/api/original/duel-disk/identify?seatIndex=3&packItemId=3503");
        int rolledCardId = idRes.path("resultCard").path("id").asInt();
        assertTrue(rolledCardId > 0);
        assertFalse(idRes.path("rewards").isEmpty());

        // 4. Gắn thẻ vừa giám định vào Ô #2 & sắp xếp lại thứ tự kỹ năng
        JsonNode eq = postJson(session, "/api/original/duel-disk/slots/2?cardConfigId=" + rolledCardId);
        assertEquals(rolledCardId, eq.path("overview").path("holes").get(1).path("card").path("id").asInt());

        JsonNode reord = objectMapper.readTree(mockMvc.perform(
                        post("/api/original/duel-disk/slots/reorder")
                                .session(session).with(csrf())
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"order\":[2,1,3,4]}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertEquals(rolledCardId, reord.path("overview").path("holes").get(0).path("card").path("id").asInt());
        assertEquals(1110, reord.path("overview").path("holes").get(1).path("card").path("id").asInt());

        // 5. Nâng sao Hắc Long Mắt Đỏ 1★ (1110) → 2★ (1120): cấp thêm 1 bản thể 1710101 + đủ 1105
        rewards.addStack(playerId, 1710101, 2);
        JsonNode starUp = postJson(session, "/api/original/duel-disk/cards/1110/star-up");
        assertEquals(1120, starUp.path("resultCard").path("id").asInt());
        assertEquals(2, starUp.path("resultCard").path("star").asInt());
        assertEquals(2, starUp.path("resultCard").path("equippedHole").asInt(),
                "resultCard phải giữ đúng equippedHole=2 khi thẻ đang gắn ở Ô #2");
        // Ô #2 đang gắn 1110 phải tự cập nhật lên 1120
        assertEquals(1120, starUp.path("overview").path("holes").get(1).path("card").path("id").asInt());

        // 6. Phân giải thẻ dư 1110 → nhận 15× Thiên Niên Nhãn (1105)
        long eyePreRes = rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE);
        JsonNode resCard = postJson(session, "/api/original/duel-disk/cards/1110/resolve?count=1");
        assertFalse(resCard.path("rewards").isEmpty());
        assertEquals(eyePreRes + 15L, rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE));

        // 7. Túi Đồ Đạo Cụ (/api/original/bag) KHÔNG được lẫn thẻ Duel Disk (itemType=12001) — thẻ hiển thị riêng ở tab Duel Disk
        JsonNode bagJson = getJson(session, "/api/original/bag");
        for (JsonNode it : bagJson.path("items")) {
            assertNotEquals(12001, it.path("itemType").asInt(),
                    "Thẻ Quyết Đấu (12001) phải tách sang tab riêng Duel Disk, không lẫn vào Đạo Cụ");
        }

        // 8. Phân tách nhanh hàng loạt (UIBagSellDuelCard): thêm 2 thẻ 1110 (phẩm chất 2) và phân tách theo phẩm chất [2], giữ nguyên bản thể đang gắn (1120 ở Ô #2)
        rewards.addStack(playerId, 1710101, 2);
        long eyePreBulk = rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE);
        JsonNode bulkRes = objectMapper.readTree(mockMvc.perform(
                        post("/api/original/duel-disk/cards/resolve-bulk")
                                .session(session).with(csrf())
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"qualities\":[2]}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertFalse(bulkRes.path("rewards").isEmpty());
        assertTrue(rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_EYE) >= eyePreBulk + 30L);
        assertEquals(1120, bulkRes.path("overview").path("holes").get(1).path("card").path("id").asInt(),
                "Phân tách nhanh phải bảo vệ thẻ đang gắn trên Duel Disk");

        // 9. Tiến hóa Kính Toái (3150 -> 3151) phải kiểm tra next.evoNeedLevel (Lv.120), không dùng cur.evoNeedLevel (0)
        rewards.addStack(playerId, 1730105, 1);
        mockMvc.perform(post("/api/original/duel-disk/cards/3150/evolve").session(session).with(csrf()))
                .andExpect(status().isConflict());
    }

    @Test
    void duelDiskDoesNotAutoCastWhenUnequippedAndRespectsHoleRoundSchedule() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        // Khởi tạo đội hình tướng gốc mặc định (bày trận 1 tướng)
        JsonNode col = getJson(session, "/api/original-heroes/collection");
        long heroInstanceId = 0L;
        for (JsonNode h : col.path("heroes")) {
            if (h.path("owned").asBoolean() && h.path("instances").size() > 0) {
                heroInstanceId = h.path("instances").get(0).path("instanceId").asLong();
                break;
            }
        }
        assertTrue(heroInstanceId > 0, "Phiên tân thủ phải có ít nhất 1 tướng gốc");
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + heroInstanceId + "},"
                                + "{\"slotIndex\":1,\"originalHeroInstanceId\":null},{\"slotIndex\":2,\"originalHeroInstanceId\":null},"
                                + "{\"slotIndex\":3,\"originalHeroInstanceId\":null},{\"slotIndex\":4,\"originalHeroInstanceId\":null}]}"))
                .andExpect(status().isOk());

        // 1. Chưa cài bất kỳ thẻ Duel Disk nào -> vào ải 1 phải có 0 sự kiện DUEL_DISK_SKILL (tuyệt đối không fallback sang prototype cũ)
        JsonNode ch0 = postJson(session, "/api/original/chapter/challenge/1");
        JsonNode evs0 = ch0.path("battle").path("events");
        assertTrue(evs0.isArray() && evs0.size() > 0, "Trận đánh ải 1 phải có events");
        int duelCount0 = 0;
        for (JsonNode ev : evs0) {
            if ("DUEL_DISK_SKILL".equals(ev.path("type").asText())) duelCount0++;
        }
        assertEquals(0, duelCount0, "Chưa cài thẻ Duel Disk thì vào ải không được tự thi triển");

        // 2. Mở Duel Disk & chủ động gắn thẻ 1110 vào Ô #1 -> vào ải 2 phải thi triển đúng thẻ 1110 ở hiệp (round - 1) % 4 == 0 (Hiệp 1, 5, 9, 13)
        getJson(session, "/api/original/duel-disk");
        postJson(session, "/api/original/duel-disk/slots/1?cardConfigId=1110");

        int nextStage1 = ch0.path("victory").asBoolean() ? 2 : 1;
        JsonNode ch1 = postJson(session, "/api/original/chapter/challenge/" + nextStage1);
        JsonNode evs1 = ch1.path("battle").path("events");
        assertTrue(evs1.isArray() && evs1.size() > 0, "Trận đánh khi đã gắn thẻ phải có events");
        int duelCount1 = 0;
        for (JsonNode ev : evs1) {
            if ("DUEL_DISK_SKILL".equals(ev.path("type").asText())) {
                duelCount1++;
                int r = ev.path("round").asInt();
                assertEquals(0, (r - 1) % 4, "Ô #1 chỉ được kích hoạt ở hiệp 1/5/9/13, nhưng lại kích ở hiệp " + r);
                assertTrue(ev.path("actorUnitId").asText().startsWith("DUEL_CARD:1110:"),
                        "Phải gửi đúng actorUnitId DUEL_CARD:1110:<quality>:<slotIndex>");
            }
        }
        assertTrue(duelCount1 > 0, "Đã gắn thẻ vào Ô #1 thì phải thi triển ở hiệp 1");

        // 3. Tháo sạch thẻ khỏi Ô #1 (cardConfigId=0) -> vào ải kế lại có 0 sự kiện DUEL_DISK_SKILL
        postJson(session, "/api/original/duel-disk/slots/1?cardConfigId=0");
        int nextStage2 = ch1.path("victory").asBoolean() ? nextStage1 + 1 : nextStage1;
        JsonNode ch2 = postJson(session, "/api/original/chapter/challenge/" + nextStage2);
        JsonNode evs2 = ch2.path("battle").path("events");
        assertTrue(evs2.isArray() && evs2.size() > 0, "Trận đánh sau khi tháo thẻ phải có events");
        int duelCount2 = 0;
        for (JsonNode ev : evs2) {
            if ("DUEL_DISK_SKILL".equals(ev.path("type").asText())) duelCount2++;
        }
        assertEquals(0, duelCount2, "Sau khi tháo hết thẻ Duel Disk thì không được tự thi triển");
    }

    @Test
    void reorderSlotsRejectsMovingCardIntoLockedHole() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        getJson(session, "/api/original/duel-disk");
        // Bậc 1: chỉ mở Ô #1, Ô #2 đang khóa → gắn thẻ 1110 vào Ô #1 rồi thử hoán đổi sang Ô #2 phải bị từ chối 409
        postJson(session, "/api/original/duel-disk/slots/1?cardConfigId=1110");
        mockMvc.perform(post("/api/original/duel-disk/slots/reorder")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"order\":[2,1,3,4]}"))
                .andExpect(status().isConflict());
    }

    @Test
    void atemPityGuaranteesLegendaryAndKinhToaiExposesSecondarySkill() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        getJson(session, "/api/original/duel-disk");

        // 1. Bảo hiểm FloorNum = 10 của Gói Atem (3503) chuẩn TAB_DuelcardEntrust[7]
        OriginalDuelDiskState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setAtemPityCount(9);
        st.setLevel(120);
        st.setGrade(4);
        stateRepo.save(st);
        rewards.addStack(playerId, OriginalDuelDiskService.PACK_ATEM, 1);

        JsonNode pityRes = postJson(session, "/api/original/duel-disk/identify?seatIndex=1&packItemId=3503");
        assertEquals(4, pityRes.path("resultCard").path("quality").asInt(),
                "Lần thứ 10 giám định Gói Atem (3503) phải chắc chắn ra Thẻ Truyền Thuyết (quality=4)");
        assertEquals(0, pityRes.path("overview").path("atemPityCount").asInt(),
                "Sau khi nổ bảo hiểm Truyền Thuyết, atemPityCount phải reset về 0");

        // 2. Tiến hóa Kính Toái (3150 -> 3151) phải trả về đầy đủ kỹ năng thứ 2 (kind=2) & needConfirm=true
        rewards.addStack(playerId, 1730105, 1); // Rồng Trắng Mắt Xanh 5★
        rewards.addStack(playerId, 1730101, 2); // 2 bản 1★ phôi
        rewards.addStack(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_KEY, 5);
        JsonNode evoRes = postJson(session, "/api/original/duel-disk/cards/3150/evolve");
        JsonNode evolved = evoRes.path("resultCard");
        assertEquals(3151, evolved.path("id").asInt());
        assertEquals(1, evolved.path("evoLevel").asInt());
        assertFalse(evolved.path("secondarySkillDesc").asText("").isBlank(),
                "Thẻ Kính Toái 3151 phải trả về mô tả kỹ năng thứ 2 (TAB_DuelCard.u_Skill[2])");
        assertTrue(evolved.path("needConfirm").asBoolean(),
                "Thẻ Kính Toái phải bật needConfirm=true chuẩn TAB_DuelCard.NeedConfirm");
    }
}
