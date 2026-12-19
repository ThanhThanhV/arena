package com.academy.arena;

import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalRewardService;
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
 * F07 — Túi đồ gốc (`UIBag*.lua`, `UIBagHeroPiece`, `UIBagSellEquip`, `UIBagUse`):
 * - I1: Mở rương đơn/nhiều (count > 1), Mở nhanh toàn bộ rương ItemType 3001 (/open-all) qua OriginalRewardService.
 * - I13: Ghép mảnh đơn & Ghép nhanh toàn bộ mảnh anh hùng (/compose-all) tạo OriginalHeroInstance thật.
 * - Bán 1 trang bị gốc chưa mặc (/equipments/{id}/sell), chặn bán trang bị đang mặc (409),
 *   và Bán nhanh trang bị theo phẩm chất (/equipments/sell-bulk?maxQuality=2).
 * - Trả đầy đủ thông số trang bị (icon, sellPrice, stats, score) và bộ đếm chấm đỏ (composableShardCount, openableChestCount).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F07OriginalBagIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    @Test
    void originalBagOpenAllComposeAllAndEquipmentSelling() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Khởi tạo người chơi & nhận tướng hướng dẫn
        mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()))
                .andExpect(status().isOk());
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        long heroId = heroRepo.findByPlayerIdOrderByIdAsc(playerId).get(0).getId();

        // Cấp vào túi gốc: 3 rương ngẫu nhiên 3024 (ItemType 3001), 100 mảnh Mikasa 1611512 (2 tướng),
        // cùng 3 trang bị gốc (1400101 q0 sell 250, 1400103 q2 sell 1000, 1400105 q3 sell 4500) + 1 trang bị đang mặc
        rewardService.addStack(playerId, 3024, 3);
        rewardService.addStack(playerId, 1611512, 100);

        OriginalEquipmentInstance eqLow1 = new OriginalEquipmentInstance();
        eqLow1.setPlayerId(playerId);
        eqLow1.setConfigId(1400101); // quality 0, sell 250
        eqLow1.setEnhanceLevel(0);
        eqLow1 = equipRepo.save(eqLow1);

        OriginalEquipmentInstance eqLow2 = new OriginalEquipmentInstance();
        eqLow2.setPlayerId(playerId);
        eqLow2.setConfigId(1400103); // quality 2, sell 1000
        eqLow2.setEnhanceLevel(0);
        eqLow2 = equipRepo.save(eqLow2);

        OriginalEquipmentInstance eqHigh = new OriginalEquipmentInstance();
        eqHigh.setPlayerId(playerId);
        eqHigh.setConfigId(1400105); // quality 3, sell 4500
        eqHigh.setEnhanceLevel(2);
        eqHigh = equipRepo.save(eqHigh);

        OriginalEquipmentInstance eqEquipped = new OriginalEquipmentInstance();
        eqEquipped.setPlayerId(playerId);
        eqEquipped.setConfigId(1400102);
        eqEquipped.setEnhanceLevel(0);
        eqEquipped.setEquippedOriginalHeroInstanceId(heroId);
        eqEquipped.setEquippedSlotIndex(0);
        eqEquipped = equipRepo.save(eqEquipped);

        // 1. GET /api/original/bag kiểm tra bộ đếm chấm đỏ + thông số trang bị (icon, sellPrice, stats)
        String bagBody = mockMvc.perform(get("/api/original/bag").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode bag = objectMapper.readTree(bagBody);
        assertTrue(bag.path("openableChestCount").asInt() >= 1, "Phải đếm có rương 3001 mở nhanh được");
        assertTrue(bag.path("composableShardCount").asInt() >= 1, "Phải đếm có mảnh anh hùng ghép nhanh được");
        // Trang bị đang mặc không hiện trong danh sách chưa mặc; trang bị q3 phải có stats không rỗng
        boolean foundHigh = false;
        for (JsonNode eq : bag.path("equipments")) {
            assertNotEquals(eqEquipped.getId().longValue(), eq.path("id").asLong());
            if (eq.path("id").asLong() == eqHigh.getId()) {
                foundHigh = true;
                assertEquals(1400105, eq.path("icon").asInt());
                assertEquals(4500L, eq.path("sellPrice").asLong());
                assertTrue(eq.path("stats").size() >= 1, "Trang bị gốc phải trả danh sách thuộc tính stats");
            }
        }
        assertTrue(foundHigh, "Phải tìm thấy trang bị gốc 1400105 trong túi");

        // 2. Mở rương số lượng > 1 (count=1 trước, sau đó mở nhanh phần còn lại bằng /open-all)
        mockMvc.perform(post("/api/original/bag/3024/use?count=1").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(2L, rewardService.stackCount(playerId, 3024));

        String openAllBody = mockMvc.perform(post("/api/original/bag/open-all").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode openAll = objectMapper.readTree(openAllBody);
        assertEquals("OPEN_ALL", openAll.path("action").asText());
        assertEquals(0L, rewardService.stackCount(playerId, 3024));

        // 3. Ghép nhanh toàn bộ mảnh anh hùng (/compose-all) -> tạo thêm >= 2 OriginalHeroInstance (I13)
        int heroesBefore = heroRepo.findByPlayerIdOrderByIdAsc(playerId).size();
        String compAllBody = mockMvc.perform(post("/api/original/bag/compose-all").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode compAll = objectMapper.readTree(compAllBody);
        assertEquals("COMPOSE_ALL", compAll.path("action").asText());
        assertTrue(compAll.path("award").size() >= 2, "100 mảnh Mikasa phải ghép ra ít nhất 2 tướng gốc");
        assertTrue(heroRepo.findByPlayerIdOrderByIdAsc(playerId).size() >= heroesBefore + 2);

        // 4. Bán 1 trang bị chưa mặc (eqLow1 = 250 Vàng) & chặn bán trang bị đang mặc (409)
        long goldBeforeSell1 = playerRepo.findById(playerId).orElseThrow().getGold();
        mockMvc.perform(post("/api/original/bag/equipments/" + eqLow1.getId() + "/sell").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(goldBeforeSell1 + 250L, playerRepo.findById(playerId).orElseThrow().getGold());
        assertTrue(equipRepo.findById(eqLow1.getId()).isEmpty());

        mockMvc.perform(post("/api/original/bag/equipments/" + eqEquipped.getId() + "/sell").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Bán nhanh trang bị phẩm chất <= 2 -> bán eqLow2 (+1000 Vàng), giữ lại eqHigh (q3) và eqEquipped
        long goldBeforeBulk = playerRepo.findById(playerId).orElseThrow().getGold();
        String bulkBody = mockMvc.perform(post("/api/original/bag/equipments/sell-bulk?maxQuality=2").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode bulk = objectMapper.readTree(bulkBody);
        assertEquals("SELL_EQUIP_BULK", bulk.path("action").asText());
        assertTrue(playerRepo.findById(playerId).orElseThrow().getGold() >= goldBeforeBulk + 1000L);
        assertTrue(equipRepo.findById(eqLow2.getId()).isEmpty(), "Trang bị phẩm chất <= 2 phải bị bán");
        assertTrue(equipRepo.findById(eqHigh.getId()).isPresent(), "Trang bị phẩm chất 3 phải được giữ lại");
        assertTrue(equipRepo.findById(eqEquipped.getId()).isPresent(), "Trang bị đang mặc phải được giữ lại");
    }
}
