package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.SpecialShopService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class SpecialShopIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipmentRepo;
    @Autowired private OriginalItemCatalog itemCatalog;
    @Autowired private OriginalRewardService rewards;
    @Autowired private SigilRepository sigilRepo;

    @Test
    void specialShopExposesAllTenCategoriesAndAllowsBuyingEveryType() throws Exception {
        MockHttpSession session = new MockHttpSession();
        // Bootstrap player & ensure plenty of diamonds
        String stateJson = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        long playerId = mapper.readTree(stateJson).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGems(500_000L);
        playerRepo.save(p);

        // 1. Check GET /api/original/special-shop returns all 10 categories
        String ovJson = mockMvc.perform(get("/api/original/special-shop").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode ov = mapper.readTree(ovJson);
        JsonNode products = ov.path("products");
        assertEquals(12, products.size(), "Shop Đặc Biệt phải có đúng 12 danh mục");

        List<String> expectedCats = List.of(
                SpecialShopService.CAT_DUEL_DISK_LEGENDARY,
                SpecialShopService.CAT_DOLL_6,
                SpecialShopService.CAT_DOLL_9,
                SpecialShopService.CAT_DOLL_10,
                SpecialShopService.CAT_TAROT,
                SpecialShopService.CAT_GOLD_SIGIL_RANDOM,
                SpecialShopService.CAT_ORBMENT,
                SpecialShopService.CAT_ORBMENT_GEM_MAX,
                SpecialShopService.CAT_ORBMENT_MATERIAL,
                SpecialShopService.CAT_RED_EQUIP_SET
        );
        assertEquals(10_000L, products.get(9).path("priceGems").asLong());
        for (int i = 0; i < expectedCats.size(); i++) {
            assertEquals(expectedCats.get(i), products.get(i).path("categoryId").asText());
        }

        // Verify 10* dolls exist in OriginalItemCatalog (all 6: multi-race + 5 factions)
        for (int id = 10038; id <= 10043; id++) {
            OriginalItemCatalog.Item doll = itemCatalog.get(id);
            assertNotNull(doll, "Thiếu Búp Bê 10★ #" + id);
            assertEquals(1023, doll.itemType());
            assertEquals(10, doll.star());
        }

        // 2. Buy Legendary Duel Disk card (1730101 - Rồng Trắng Mắt Xanh) x2
        assertEquals(10, products.get(0).path("choices").size(), "Hộp Duel Disk Truyền Thuyết phải có đúng 10 thẻ");
        long beforeCard = rewards.stackCount(playerId, 1730101);
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_DUEL_DISK_LEGENDARY,
                                "choiceId", 1730101,
                                "quantity", 2))))
                .andExpect(status().isOk());
        assertEquals(beforeCard + 2, rewards.stackCount(playerId, 1730101));

        // 3. Buy 6*, 9*, 10* Dolls
        for (int[] pair : new int[][]{{10037, 1}, {10032, 1}, {10038, 1}}) {
            String cat = pair[0] == 10037 ? SpecialShopService.CAT_DOLL_6
                    : (pair[0] == 10032 ? SpecialShopService.CAT_DOLL_9 : SpecialShopService.CAT_DOLL_10);
            long before = rewards.stackCount(playerId, pair[0]);
            mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(mapper.writeValueAsString(Map.of(
                                    "categoryId", cat,
                                    "choiceId", pair[0],
                                    "quantity", pair[1]))))
                    .andExpect(status().isOk());
            assertEquals(before + pair[1], rewards.stackCount(playerId, pair[0]));
        }

        // 4. Buy Tarot card (1701104 - Mặt trời)
        long beforeTarot = rewards.stackCount(playerId, 1701104);
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_TAROT,
                                "choiceId", 1701104,
                                "quantity", 1))))
                .andExpect(status().isOk());
        assertEquals(beforeTarot + 1, rewards.stackCount(playerId, 1701104));

        // 5. Buy Random Gold Sigil x2 -> mints 2 GOLD sigils directly into sigilRepo
        int beforeSigils = sigilRepo.findByPlayerIdOrderByIdAsc(playerId).size();
        String sigRes = mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_GOLD_SIGIL_RANDOM,
                                "quantity", 2))))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode sigJson = mapper.readTree(sigRes);
        assertEquals(2, sigJson.path("mintedSigils").size());
        assertEquals("GOLD", sigJson.path("mintedSigils").get(0).path("grade").asText());
        assertEquals(beforeSigils + 2, sigilRepo.findByPlayerIdOrderByIdAsc(playerId).size());

        // 6. Buy Orbment (1810301), Max Lv.10 Gem (1800110), and Orbment Material pack (1800105 x3)
        long beforeOrb = rewards.stackCount(playerId, 1810301);
        long beforeGem10 = rewards.stackCount(playerId, 1800110);
        long beforeGem5 = rewards.stackCount(playerId, 1800105);
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_ORBMENT,
                                "choiceId", 1810301,
                                "quantity", 1))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_ORBMENT_GEM_MAX,
                                "choiceId", 1800110,
                                "quantity", 1))))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_ORBMENT_MATERIAL,
                                "choiceId", 1800105,
                                "quantity", 2))))
                .andExpect(status().isOk());
        assertEquals(beforeOrb + 1, rewards.stackCount(playerId, 1810301));
        assertEquals(beforeGem10 + 1, rewards.stackCount(playerId, 1800110));
        assertEquals(beforeGem5 + 6, rewards.stackCount(playerId, 1800105));
        // 7. Buy the fixed max-tier Divine Gear set: one real equipment instance in each original slot.
        long gemsBeforeRedSet = playerRepo.findById(playerId).orElseThrow().getGems();
        String redSetRes = mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_RED_EQUIP_SET,
                                "quantity", 1))))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode redSetJson = mapper.readTree(redSetRes);
        assertEquals(4, redSetJson.path("rewards").size(), "Một bộ phải trả đủ 4 món trang bị");
        assertEquals(1400117, redSetJson.path("rewards").get(0).path("itemId").asInt());
        assertEquals(6, redSetJson.path("rewards").get(0).path("quality").asInt());
        assertEquals(gemsBeforeRedSet - 10_000L,
                playerRepo.findById(playerId).orElseThrow().getGems(),
                "Gói trang bị đỏ phải trừ đúng 10.000 KC");
        List<Integer> redSetIds = List.of(1400117, 1400217, 1400317, 1400417);
        List<Integer> grantedIds = equipmentRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .map(e -> e.getConfigId())
                .filter(redSetIds::contains)
                .toList();
        for (int id : redSetIds) {
            assertEquals(1L, grantedIds.stream().filter(grantedId -> grantedId == id).count(),
                    "Thiếu hoặc trùng Thần Trang max cấp #" + id);
        }

        // 8. Gói Huyễn Hồn Thần: 10.000 KC / 6.000 viên, đủ kích hoạt 1 Ảo Hóa
        long gemsBeforeSoul = playerRepo.findById(playerId).orElseThrow().getGems();
        long soulBefore = rewards.stackCount(playerId, 1054);
        mockMvc.perform(post("/api/original/special-shop/buy").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of(
                                "categoryId", SpecialShopService.CAT_ARTIFACT_SOUL,
                                "quantity", 2))))
                .andExpect(status().isOk());
        assertEquals(gemsBeforeSoul - 20_000L, playerRepo.findById(playerId).orElseThrow().getGems());
        assertEquals(soulBefore + 12_000L, rewards.stackCount(playerId, 1054));
        mockMvc.perform(post("/api/original/artifacts/skins/3/activate").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(soulBefore + 6_000L, rewards.stackCount(playerId, 1054));

    }
}
