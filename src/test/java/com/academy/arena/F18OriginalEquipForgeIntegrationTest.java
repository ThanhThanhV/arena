package com.academy.arena;

import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalEquipComposeLogRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalMissionService;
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
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F18 — Kiểm thử tích hợp Đúc Trang Bị gốc (TAB_EquipComp / UIEquip / UIEquipSynthesizes / UIEquipRecord):
 * - Công thức ghép, ghép lẻ (ITEM_COMPOSE_EQUIPMENT), bảo vệ đồ đang mặc trên tướng
 * - Xem trước ghép nhanh đa tầng không ghi DB (ITEM_AUTO_COMPOSE_PRE) & ghép nhanh thực tế khớp 100% (ITEM_AUTO_COMPOSE)
 * - Nung chảy trang bị phẩm thấp qua OriginalRewardService (I1: 8001 Vàng + 8021 Điểm Đúc)
 * - Lịch sử đúc trang bị bền vững (ITEM_COMPOSE_LOG), đếm nhiệm vụ TYPE_CRAFT_EQUIP=21 (I5) & dọn Guest (I10).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F18OriginalEquipForgeIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private OriginalEquipComposeLogRepository composeLogRepo;
    @Autowired private OriginalItemStackRepository stackRepo;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private OriginalEquipmentInstance grantEquip(long playerId, int configId, Long heroInstId, Integer slotIdx) {
        OriginalEquipmentInstance eq = new OriginalEquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setConfigId(configId);
        eq.setEquippedOriginalHeroInstanceId(heroInstId);
        eq.setEquippedSlotIndex(slotIdx);
        return equipRepo.save(eq);
    }

    @Test
    void equipForgeComposePreviewAutoComposeSmeltLogMissionAndGuestCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        playerRepo.save(p);

        getJson(session, "/api/original-heroes");
        List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        long heroInstId;
        if (heroes.isEmpty()) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(10101L);
            h.setLevel(1);
            h.setStars(5);
            h.setBreakthrough(0);
            h.setShards(0);
            heroInstId = heroRepo.save(h).getId();
        } else {
            heroInstId = heroes.get(0).getId();
        }

        // 1. Lấy bảng công thức TAB_EquipComp (64 công thức chuẩn bản gốc)
        JsonNode recipes = getJson(session, "/api/original-heroes/loadout/equipment/recipes");
        assertTrue(recipes.isArray() && recipes.size() >= 60, "Phải có ít nhất 60 công thức đúc trang bị");

        // Tìm chuỗi 2 bậc cùng itemType (step1: A -> B, step2: B -> C) với A chất lượng <= 2 để test cả nung chảy
        JsonNode step1 = null;
        JsonNode step2 = null;
        for (JsonNode r1 : recipes) {
            if (r1.path("needQuality").asInt() > 2 || r1.path("needNum").asInt() <= 0) continue;
            int midId = r1.path("targetConfigId").asInt();
            for (JsonNode r2 : recipes) {
                if (r2.path("needConfigId").asInt() == midId && r2.path("itemType").asInt() == r1.path("itemType").asInt()) {
                    step1 = r1;
                    step2 = r2;
                    break;
                }
            }
            if (step1 != null) break;
        }
        assertNotNull(step1, "Phải có công thức bậc 1");
        assertNotNull(step2, "Phải có công thức bậc 2 nối tiếp bậc 1");

        int itemType = step1.path("itemType").asInt();
        int cfgA = step1.path("needConfigId").asInt();
        int cfgB = step1.path("targetConfigId").asInt();
        int cfgC = step2.path("targetConfigId").asInt();
        int n1 = step1.path("needNum").asInt();
        int n2 = step2.path("needNum").asInt();
        long gold1 = step1.path("goldCost").asLong();

        // Cấp n1 phôi A rảnh + 1 phôi A đang mặc trên tướng (phải được bảo vệ)
        for (int i = 0; i < n1; i++) {
            grantEquip(playerId, cfgA, null, null);
        }
        OriginalEquipmentInstance equippedA = grantEquip(playerId, cfgA, heroInstId, 0);

        // 2. Ghép lẻ 1 lần (ITEM_COMPOSE_EQUIPMENT): A -> B
        long goldBeforeCompose = playerRepo.findById(playerId).orElseThrow().getGold();
        JsonNode composeRes = postJson(session,
                "/api/original-heroes/loadout/equipment/synthesize?targetConfigId=" + cfgB + "&times=1");
        assertEquals(1, composeRes.path("synthesizedCount").asInt());
        assertEquals(gold1, composeRes.path("goldSpent").asLong());
        assertEquals(cfgB, composeRes.path("created").get(0).path("configId").asInt());
        assertEquals(goldBeforeCompose - gold1, playerRepo.findById(playerId).orElseThrow().getGold());
        assertTrue(equipRepo.findById(equippedA.getId()).isPresent(), "Trang bị đang mặc không được bị tiêu hao");

        // Kiểm tra nhiệm vụ TYPE_CRAFT_EQUIP=21 (I5) đã tăng tiến độ
        JsonNode missions = getJson(session, "/api/original/missions");
        boolean foundCraftProgress = false;
        for (String bucket : List.of("daily", "mainTasks")) {
            for (JsonNode m : missions.path(bucket)) {
                if (m.path("type").asInt() == OriginalMissionService.TYPE_CRAFT_EQUIP && m.path("progress").asLong() >= 1L) {
                    foundCraftProgress = true;
                    break;
                }
            }
        }
        assertTrue(foundCraftProgress, "Nhiệm vụ Đúc Trang Bị (TYPE_CRAFT_EQUIP=21) phải được ghi nhận");

        // 3. Xem trước ghép nhanh đa tầng (ITEM_AUTO_COMPOSE_PRE) không được sửa DB hay trừ Vàng
        // Hiện đang có 1 món B rảnh; cấp thêm (n1 * (n2 - 1)) món A rảnh để tạo thành (n2 - 1) món B rồi tự gộp lên 1 món C!
        for (int i = 0; i < n1 * (n2 - 1); i++) {
            grantEquip(playerId, cfgA, null, null);
        }
        long goldBeforePreview = playerRepo.findById(playerId).orElseThrow().getGold();
        int equipCountBeforePreview = equipRepo.findByPlayerIdOrderByIdAsc(playerId).size();

        JsonNode preview = getJson(session,
                "/api/original-heroes/loadout/equipment/synthesize-all/preview?itemType=" + itemType);
        assertTrue(preview.path("totalCount").asInt() >= 1, "Xem trước ghép nhanh phải có ít nhất 1 thành phẩm");
        assertTrue(preview.path("enoughGold").asBoolean(), "Người chơi đủ Vàng cho ghép nhanh");
        boolean previewHasC = false;
        for (JsonNode it : preview.path("items")) {
            if (it.path("configId").asInt() == cfgC && it.path("count").asInt() >= 1) {
                previewHasC = true;
            }
        }
        assertTrue(previewHasC, "Xem trước ghép nhanh đa tầng phải dự báo ghép thẳng lên bậc C");
        assertEquals(goldBeforePreview, playerRepo.findById(playerId).orElseThrow().getGold(), "Preview không được trừ Vàng");
        assertEquals(equipCountBeforePreview, equipRepo.findByPlayerIdOrderByIdAsc(playerId).size(), "Preview không được sửa kho trang bị");

        // Thực thi ghép nhanh (ITEM_AUTO_COMPOSE) phải khớp số lượng và chi phí Vàng của bản xem trước
        JsonNode autoRes = postJson(session,
                "/api/original-heroes/loadout/equipment/synthesize-all?itemType=" + itemType);
        assertEquals(preview.path("goldCost").asLong(), autoRes.path("goldSpent").asLong());
        assertTrue(autoRes.path("synthesizedCount").asInt() >= 1);
        assertEquals(goldBeforePreview - preview.path("goldCost").asLong(),
                playerRepo.findById(playerId).orElseThrow().getGold());

        // 4. Nung chảy trang bị phẩm thấp (ITEM_SMELT) qua OriginalRewardService (I1: 8001 Vàng + 8021 Điểm Đúc)
        // Dùng maxQuality=1 để chỉ nung 2 món cfgA (quality=1) rảnh và giữ nguyên đồ đang mặc (equippedA) cũng như món cfgC (quality=2)
        grantEquip(playerId, cfgA, null, null);
        grantEquip(playerId, cfgA, null, null);
        long goldBeforeSmelt = playerRepo.findById(playerId).orElseThrow().getGold();
        long forgePointsBefore = stackRepo.findByPlayerIdAndItemId(playerId, 8021)
                .map(s -> s.getCount()).orElse(0L);

        JsonNode smeltRes = postJson(session, "/api/original-heroes/loadout/equipment/smelt?maxQuality=1");
        assertEquals(2, smeltRes.path("smeltedCount").asInt(), "Chỉ nung chảy 2 trang bị rảnh phẩm <= 1, bảo vệ đồ đang mặc");
        assertTrue(smeltRes.path("goldGained").asLong() > 0L);
        assertTrue(smeltRes.path("forgePointsGained").asLong() > 0L);
        assertEquals(goldBeforeSmelt + smeltRes.path("goldGained").asLong(),
                playerRepo.findById(playerId).orElseThrow().getGold());
        long forgePointsAfter = stackRepo.findByPlayerIdAndItemId(playerId, 8021)
                .map(s -> s.getCount()).orElse(0L);
        assertEquals(forgePointsBefore + smeltRes.path("forgePointsGained").asLong(), forgePointsAfter);
        assertTrue(equipRepo.findById(equippedA.getId()).isPresent(), "Nung chảy không được xóa đồ đang mặc");

        // 5. Lịch sử đúc trang bị (ITEM_COMPOSE_LOG) phải lưu đủ 3 thao tác mới nhất trước
        JsonNode logs = getJson(session, "/api/original-heroes/loadout/equipment/compose-log");
        assertTrue(logs.isArray() && logs.size() == 3, "Phải có đúng 3 bản ghi lịch sử (SMELT, AUTO_COMPOSE, COMPOSE)");
        assertEquals("SMELT", logs.get(0).path("actionType").asText());
        assertEquals("AUTO_COMPOSE", logs.get(1).path("actionType").asText());
        assertEquals("COMPOSE", logs.get(2).path("actionType").asText());
        assertFalse(logs.get(0).path("items").isEmpty());
        assertFalse(logs.get(1).path("items").isEmpty());
        assertFalse(logs.get(2).path("items").isEmpty());

        // 6. Kiểm tra dọn Guest (I10) xóa sạch lịch sử đúc trang bị
        guestCleanupService.purgeOrphanGuest(playerId);
        assertTrue(composeLogRepo.findTop50ByPlayerIdOrderByCreatedAtDescIdDesc(playerId).isEmpty(),
                "GuestCleanupService phải xóa sạch original_equip_compose_logs");
    }
}
