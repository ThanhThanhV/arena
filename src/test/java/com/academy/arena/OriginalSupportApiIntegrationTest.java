package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalSupportCatalog;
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

/** G5 — Kiểm thử tích hợp Hệ thống Tiếp Ứng gốc (hearten_pb / UISupport). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalSupportApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalSupportCatalog catalog;
    @Autowired private com.academy.arena.service.CombatEngineService combatEngine;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkHeartenTables() {
        assertEquals(10, catalog.heartens().size());
        assertEquals("Emilia", catalog.hearten(101).name());
        assertEquals("Kikyo", catalog.hearten(110).name());
        assertEquals(70, catalog.maxLevel(101));
        assertEquals(9, catalog.suites().size());
        assertEquals(4, catalog.equipHandbook().size());
        assertEquals(300, catalog.resetSkillGemCost());
        assertEquals(10800, catalog.freeRegenSeconds());
    }

    @Test
    void fullOriginalSupportFlowDateGiftRefineSkillEquipDeploy() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");

        // 1. Overview ban đầu: Emilia (101) mở sẵn Lv.1 & đang xuất chiến, 5/5 tâm tình
        JsonNode ov = getJson(session, "/api/original/support");
        assertEquals(5, ov.path("freeCount").asInt());
        assertEquals(101, ov.path("deployedHeartenId").asInt());
        assertEquals(10, ov.path("heartens").size());
        assertTrue(ov.path("heartens").get(0).path("unlocked").asBoolean());
        assertFalse(ov.path("heartens").get(1).path("unlocked").asBoolean());

        // 2. Hẹn ngẫu nhiên (1 lượt) & Hẹn nhanh (hết tâm tình còn lại)
        JsonNode free1 = postJson(session, "/api/original/support/free-date?oneKey=false");
        assertEquals(4, free1.path("overview").path("freeCount").asInt());
        assertEquals(1, free1.path("freeResults").size());

        JsonNode freeAll = postJson(session, "/api/original/support/free-date?oneKey=true");
        assertEquals(0, freeAll.path("overview").path("freeCount").asInt());
        assertEquals(4, freeAll.path("freeResults").size());

        // 3. Hẹn hò tự động lên cấp cho Emilia (101): Lv.1 → Lv.2+
        JsonNode dateAuto = postJson(session, "/api/original/support/101/date?auto=true");
        assertTrue(dateAuto.path("leveledUp").asBoolean());
        assertTrue(dateAuto.path("newLv").asInt() >= 2);

        // 4. Tặng quà (Dây Chuyền Vỏ Sò 1037) & Du lịch (1035 + 1036)
        JsonNode gift = postJson(session, "/api/original/support/101/gift?count=2");
        assertEquals(2, gift.path("overview").path("heartens").get(0).path("sealCount").asInt());

        JsonNode ref = postJson(session, "/api/original/support/101/refine");
        assertEquals(1, ref.path("overview").path("heartens").get(0).path("refineLv").asInt());

        // 5. Kích hoạt đủ 4 Linh Thú Thanh Long / Bạch Hổ / Chu Tước / Huyền Vũ → Duyên phận giai đoạn 1
        for (int pos = 1; pos <= 4; pos++) {
            postJson(session, "/api/original/support/equips/" + pos + "/upgrade");
        }
        JsonNode afterEq = getJson(session, "/api/original/support");
        assertEquals(1, afterEq.path("suitStage").asInt());

        // 6. Nhận rương quà Linh Thú hàng ngày (lần 2 trong ngày → 409)
        JsonNode daily = postJson(session, "/api/original/support/equips/daily-reward");
        assertFalse(daily.path("rewards").isEmpty());
        mockMvc.perform(post("/api/original/support/equips/daily-reward").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 7. Kết duyên mở khóa Albedo (102) & chuyển xuất chiến sang Albedo
        JsonNode unlock = postJson(session, "/api/original/support/102/unlock");
        assertTrue(unlock.path("overview").path("heartens").get(1).path("unlocked").asBoolean());

        JsonNode dep = postJson(session, "/api/original/support/deploy/102");
        assertEquals(102, dep.path("overview").path("deployedHeartenId").asInt());
    }

    @Test
    void deployedSupportTriggersInCombatOnRoundTwoAndStopsWhenUndeployed() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        // Đảm bảo Emilia (101) đang xuất chiến
        JsonNode ov = getJson(session, "/api/original/support");
        assertEquals(101, ov.path("deployedHeartenId").asInt());

        // Bày trận 1 tướng gốc để đánh quái kéo dài >= 2 hiệp (ải 15 có quái đủ trâu để tới hiệp 2)
        JsonNode col = getJson(session, "/api/original-heroes/collection");
        long heroInstanceId = 0L;
        for (JsonNode h : col.path("heroes")) {
            if (h.path("owned").asBoolean() && h.path("instances").size() > 0) {
                heroInstanceId = h.path("instances").get(0).path("instanceId").asLong();
                break;
            }
        }
        assertTrue(heroInstanceId > 0);
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(org.springframework.http.MediaType.APPLICATION_JSON)
                        .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + heroInstanceId + "},"
                                + "{\"slotIndex\":1,\"originalHeroInstanceId\":null},{\"slotIndex\":2,\"originalHeroInstanceId\":null},"
                                + "{\"slotIndex\":3,\"originalHeroInstanceId\":null},{\"slotIndex\":4,\"originalHeroInstanceId\":null}]}"))
                .andExpect(status().isOk());

        // Đánh Tháp tầng 1 (hoặc Chinh chiến ải 1) để kiểm tra sự kiện SUPPORT:101:1 khi trận kéo dài >= 2 hiệp
        JsonNode tower = postJson(session, "/api/original/tower/challenge");
        JsonNode events = tower.path("battle").path("events");
        int maxRound = tower.path("battle").path("totalRounds").asInt();
        int supportEvents = 0;
        for (JsonNode ev : events) {
            if (ev.path("actorUnitId").asText("").startsWith("SUPPORT:101:")) {
                supportEvents++;
                int r = ev.path("round").asInt();
                assertTrue(r >= 2 && (r - 2) % 4 == 0, "Tiếp Ứng chỉ kích hoạt ở hiệp 2, 6, 10, 14, nhưng lại kích ở hiệp " + r);
            }
        }
        if (maxRound >= 2) {
            assertTrue(supportEvents > 0, "Đã xuất chiến Emilia (101) và trận >= 2 hiệp thì phải có sự kiện SUPPORT:101:*");
        }

        // Hủy xuất chiến (deploy/0) → 0 sự kiện SUPPORT:*
        postJson(session, "/api/original/support/deploy/0");
        JsonNode ch = postJson(session, "/api/original/chapter/challenge/1");
        for (JsonNode ev : ch.path("battle").path("events")) {
            assertFalse(ev.path("actorUnitId").asText("").startsWith("SUPPORT:"),
                    "Khi đã hủy Tiếp Ứng xuất chiến thì không được kích hoạt kỹ năng Tiếp Ứng");
        }
    }

    @Test
    void unlockAllHeartensAndVerifyAllTenSupportsAndTenSpritesInCombat() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");

        // 1. Mở khóa nhanh toàn bộ 10 Tiếp Ứng (101..110) qua POST /api/original/support/unlock-all
        JsonNode unlockedAll = postJson(session, "/api/original/support/unlock-all");
        JsonNode heartens = unlockedAll.path("overview").path("heartens");
        assertEquals(10, heartens.size());
        for (int i = 0; i < 10; i++) {
            assertTrue(heartens.get(i).path("unlocked").asBoolean(),
                    "Tiếp Ứng #" + heartens.get(i).path("id").asInt() + " phải đã mở khóa");
        }

        // 2. Xác minh đủ cả 10 Tiếp Ứng (101..110) & cả 10 Linh Sủng (3★, 40%) đều kích hoạt chuẩn trong CombatEngineService
        for (int hid = 101; hid <= 110; hid++) {
            int icon = hid - 100;
            var spec = new com.academy.arena.service.CombatEngineService.SupportCombatSpec(
                    hid, catalog.hearten(hid).name(), icon, "Skill " + hid, 10, 3,
                    catalog.hearten(hid).sprites().get(0).name());
            boolean sawMain = false;
            boolean sawSprite = false;
            for (long seed = 1L; seed <= 25L && !(sawMain && sawSprite); seed++) {
                var basicSkill = new com.academy.arena.domain.catalog.SkillDefinition(
                        "Đánh thường", "Mô tả",
                        com.academy.arena.domain.enums.SkillTargetType.FRONT_SINGLE,
                        1.0, 0.0, null, 0.0, 0, 0.0,
                        false, 0.0, 0.0, 1, 2,
                        false, false, false, 1, 0.0, false, false, false, 0.0, false);
                var aTpl = new com.academy.arena.domain.catalog.HeroTemplate(
                        "T_A", "Ally", "T",
                        com.academy.arena.domain.enums.Faction.SCIENCE,
                        com.academy.arena.domain.enums.HeroRole.TANK,
                        com.academy.arena.domain.enums.Rarity.SSR,
                        50000, 300, 500, 100, 0.1,
                        "Đánh", basicSkill, basicSkill,
                        "P1", "", 0, 0, 0, 0, 0,
                        null,
                        "P2", "", 0, "a", "#fff", "#fff");
                var eTpl = new com.academy.arena.domain.catalog.HeroTemplate(
                        "T_E", "Enemy", "T",
                        com.academy.arena.domain.enums.Faction.DEMON,
                        com.academy.arena.domain.enums.HeroRole.TANK,
                        com.academy.arena.domain.enums.Rarity.SSR,
                        50000, 300, 500, 95, 0.1,
                        "Đánh", basicSkill, basicSkill,
                        "P1", "", 0, 0, 0, 0, 0,
                        null,
                        "P2", "", 0, "e", "#fff", "#fff");
                var allyStats = new com.academy.arena.dto.HeroStatsDto(50000, 300, 500, 100, 0.1, 10000);
                var foeStats = new com.academy.arena.dto.HeroStatsDto(50000, 300, 500, 95, 0.1, 10000);
                var allies = java.util.List.of(
                        new com.academy.arena.service.CombatUnit("P_1", true, 1, aTpl, 50, 5, false, allyStats),
                        new com.academy.arena.service.CombatUnit("P_2", true, 2, aTpl, 50, 5, false, allyStats)
                );
                var foes = java.util.List.of(
                        new com.academy.arena.service.CombatUnit("E_1", false, 1, eTpl, 50, 5, false, foeStats),
                        new com.academy.arena.service.CombatUnit("E_2", false, 2, eTpl, 50, 5, false, foeStats)
                );
                var aura = new com.academy.arena.dto.FactionAuraDto("None", "", 0, 0, 0);
                var report = combatEngine.simulate(1, "S1", "Test Support " + hid, "fightground_1",
                        allies, foes, aura, aura, seed, null, null, spec);
                for (var ev : report.events()) {
                    if (("SUPPORT:" + hid + ":" + icon).equals(ev.actorUnitId())) {
                        sawMain = true;
                        if (hid == 105) {
                            assertTrue(ev.targetUnitId().startsWith("E_"),
                                    "Hancock (105) phải đánh hiệu ứng Ngọt ngào lên phe ĐỊCH (E_*)");
                        }
                    }
                    if (("SUPPORT_SPRITE:" + hid + ":" + icon + ":3").equals(ev.actorUnitId())) {
                        sawSprite = true;
                    }
                }
            }
            assertTrue(sawMain, "Tiếp Ứng #" + hid + " phải kích hoạt kỹ năng chính ở hiệp 2");
            assertTrue(sawSprite, "Linh Sủng của Tiếp Ứng #" + hid + " (3★) phải phối hợp ra trận");
        }
    }
}
