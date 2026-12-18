package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHallowsCatalog;
import com.academy.arena.domain.catalog.OriginalLuckyCatalog;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.OriginalDropService;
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
 * Kiểm thử tích hợp cho:
 * - C7: Tầm Bảo gốc (/api/original/lucky/**, TAB_Turntable + TAB_Turnbox + TAB_Drop)
 * - E2: Thánh Đường / Thánh Văn gốc (/api/original/hallows/**, TAB_Hallows* + hook CombatTeamBuilderService)
 * - B1: Cung Hades (/api/original/purgatory/**) ở trạng thái đã mở khóa (Tháp >= 400).
 */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalLuckyHallowsAndPurgatoryIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalLuckyCatalog luckyCatalog;
    @Autowired private OriginalHallowsCatalog hallowsCatalog;
    @Autowired private OriginalDropService dropService;
    @Autowired private OriginalItemStackRepository stackRepo;
    @Autowired private OriginalPveStateRepository pveStateRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private CombatTeamBuilderService teamBuilder;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private void setStack(long playerId, int itemId, long count) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseGet(() -> new OriginalItemStack(playerId, itemId, 0L));
        s.setCount(count);
        stackRepo.save(s);
    }

    @Test
    void luckyCatalogAndFullSpinRefreshMilestoneFlow() throws Exception {
        assertEquals(2, luckyCatalog.boxCount());
        assertEquals(16, luckyCatalog.totalSlotCount());
        for (int type : new int[]{1, 2}) {
            var box = luckyCatalog.getBox(type);
            assertEquals(5, box.milestones().size());
            for (var ms : box.milestones()) {
                assertTrue(dropService.exists(ms.dropId()), "Missing milestone drop " + ms.dropId());
            }
            for (var sl : luckyCatalog.getSlots(type)) {
                for (var g : sl.groups()) {
                    assertTrue(dropService.exists(g.dropId()), "Missing turntable drop " + g.dropId());
                }
            }
        }

        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        setStack(playerId, 1004, 50L);
        setStack(playerId, 1005, 30L);

        // 1. Overview ban đầu: 8 ô Thường + 8 ô Cao Cấp
        JsonNode ov = getJson(session, "/api/original/lucky");
        assertEquals(8, ov.path("normal").path("slots").size());
        assertEquals(8, ov.path("premium").path("slots").size());
        assertEquals(15, ov.path("normal").path("multiTimes").asInt());
        assertEquals(12, ov.path("normal").path("multiTicketCost").asInt());
        assertEquals(10, ov.path("premium").path("multiTimes").asInt());
        assertEquals(10, ov.path("premium").path("multiTicketCost").asInt());

        // 2. Quay Vòng Thường ×15 (chỉ trừ 12 vé 1004 -> còn 38 vé, +150 điểm May Mắn, +150 Điểm TB)
        JsonNode spinNorm = postJson(session, "/api/original/lucky/spin?type=1&multi=true");
        assertEquals(15, spinNorm.path("hitSlotIndexes").size());
        assertFalse(spinNorm.path("rewards").isEmpty());
        assertEquals(38L, spinNorm.path("overview").path("normal").path("ticketsOwned").asLong());
        assertEquals(150, spinNorm.path("overview").path("normal").path("luck").asInt());
        assertTrue(spinNorm.path("overview").path("luckyShopPoints").asLong() >= 150L);

        // 3. Mở rương mốc 100 điểm May Mắn (index 0)
        JsonNode msClaim = postJson(session, "/api/original/lucky/milestone/0/claim?type=1");
        assertFalse(msClaim.path("rewards").isEmpty());
        assertTrue(msClaim.path("overview").path("normal").path("milestones").get(0).path("claimed").asBoolean());

        // 4. Làm mới miễn phí lần đầu, lần 2 tốn 50 KC
        JsonNode ref1 = postJson(session, "/api/original/lucky/refresh?type=1");
        assertFalse(ref1.path("normal").path("freeRefreshAvailable").asBoolean());
        long gemsBefore = ref1.path("gems").asLong();
        JsonNode ref2 = postJson(session, "/api/original/lucky/refresh?type=1");
        assertEquals(gemsBefore - 50L, ref2.path("gems").asLong());

        // 5. Quay Vòng Cao Cấp ×10 (trừ 10 vé 1005 -> còn 20 vé)
        JsonNode spinPrem = postJson(session, "/api/original/lucky/spin?type=2&multi=true");
        assertEquals(10, spinPrem.path("hitSlotIndexes").size());
        assertEquals(20L, spinPrem.path("overview").path("premium").path("ticketsOwned").asLong());
        assertEquals(100, spinPrem.path("overview").path("premium").path("luck").asInt());
    }

    @Test
    void hallowsCatalogUpgradeAdvanceStrengthenMissionAndRealCombatPowerBoost() throws Exception {
        assertEquals(6, hallowsCatalog.allRules().size());
        assertEquals(80, hallowsCatalog.allMissions().size());

        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        // Đảm bảo nick có tướng hướng dẫn (Angewomon — Hệ Thần Minh race=4) trong đội hình
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");

        // Cấp nguyên liệu Thánh Văn (Hệ 4 Thần Minh: 1028, 1030, 1031, 1157, 1159) + Vàng
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setGold(50_000_000L);
        profile.setGems(10_000L);
        playerRepo.save(profile);
        for (int id : new int[]{1028, 1030, 1031, 1157, 1159}) {
            setStack(playerId, id, 5000L);
        }

        // 1. Lực chiến đội hình trước khi nâng Thánh Văn Thần Minh (race=4)
        long powerBefore = getJson(session, "/api/state").path("totalTeamPower").asLong();

        // 2. Nâng Thánh Văn Thần Minh (race=4) từ Lv.1 lên Lv.10 (mỗi cấp 2 bước EXP)
        JsonNode last = null;
        for (int i = 0; i < 18; i++) {
            last = postJson(session, "/api/original/hallows/4/level-up");
        }
        JsonNode h4 = null;
        for (JsonNode h : last.path("overview").path("hallows")) {
            if (h.path("race").asInt() == 4) h4 = h;
        }
        assertNotNull(h4);
        assertTrue(h4.path("lv").asInt() >= 10, "Hallow race 4 should reach Lv.10");

        // 3. Lực chiến thực tế qua /api/state (CombatTeamBuilderService) phải TĂNG sau khi nâng Thánh Văn cùng hệ
        long powerAfterLevel = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfterLevel > powerBefore,
                "Team power must increase after upgrading matching-race Hallow (" + powerBefore + " -> " + powerAfterLevel + ")");

        // 4. Tiến bậc (Advance) thành công ở Lv.10 → Cài lại Tiến bậc hoàn 100% nguyên liệu
        long stones1030Before = stackRepo.findByPlayerIdAndItemId(playerId, 1030).orElseThrow().getCount();
        JsonNode adv = postJson(session, "/api/original/hallows/4/advance");
        assertTrue(adv.path("leveledUp").asBoolean());
        long powerAfterAdv = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfterAdv >= powerAfterLevel);

        postJson(session, "/api/original/hallows/4/reset-advance");
        long stones1030AfterReset = stackRepo.findByPlayerIdAndItemId(playerId, 1030).orElseThrow().getCount();
        assertEquals(stones1030Before, stones1030AfterReset, "Reset Advance must refund 100% of 1030 stones");

        // 5. Cường hóa (+1) & Nhận thưởng Nhiệm vụ mốc Lv.10 của hệ 4
        JsonNode strong = postJson(session, "/api/original/hallows/4/strengthen");
        assertTrue(strong.path("leveledUp").asBoolean());

        int missionLv10Id = -1;
        for (JsonNode h : strong.path("overview").path("hallows")) {
            if (h.path("race").asInt() == 4) {
                for (JsonNode m : h.path("missions")) {
                    if (m.path("needLv").asInt() == 10 && m.path("claimable").asBoolean()) {
                        missionLv10Id = m.path("id").asInt();
                    }
                }
            }
        }
        assertTrue(missionLv10Id > 0, "Lv.10 mission for race 4 should be claimable");
        JsonNode claimed = postJson(session, "/api/original/hallows/missions/" + missionLv10Id + "/claim");
        assertTrue(claimed.path("message").asText().contains("Lv.10"));
    }

    @Test
    void purgatoryUnlockedChallengeAndBuyFlowWorksAtTower400() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");
        getJson(session, "/api/original/tower");

        // Mở khóa Cung Hades (yêu cầu Tháp Vô Tận >= 400)
        OriginalPveState pve = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        pve.setTowerFloor(400);
        pveStateRepo.save(pve);

        JsonNode pur = getJson(session, "/api/original/purgatory");
        assertTrue(pur.path("open").asBoolean(), "Purgatory must unlock at towerFloor >= 400");
        assertTrue(pur.path("count").asInt() > 0);
        assertFalse(pur.path("layers").isEmpty());

        // Khiêu chiến tầng 1 Cung Hades — phải trả về PurBattleDto.battle hợp lệ
        JsonNode battle = postJson(session, "/api/original/purgatory/challenge/1");
        assertTrue(battle.has("battle"), "Purgatory challenge must return battle report");
        assertTrue(battle.path("battle").path("events").isArray());
    }
}
