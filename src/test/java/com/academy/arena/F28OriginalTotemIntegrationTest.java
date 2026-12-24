package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalTotemCardRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroExpansionService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F28 — Totem (Thẻ Tarot, Luật 86, UICardRaise / UICardSelect / UICardRaiseSell):
 * - 16 Thẻ Tarot từ TAB_Totem, 3 phẩm Sử Thi (MaxLv 20) → Truyền Thuyết (MaxLv 40) → Thần Thoại (MaxLv 50)
 * - Cộng dồn thuộc tính chuẩn UICardRaise:att (Lv.1..lv + Grade 1..grade) vào cả DTO & I2 computeHeroAttrMap
 * - Luật 86 #2: Tính duy nhất toàn đội (chuyển thẻ giữa 2 tướng giữ nguyên Lv & Bậc, gỡ khỏi tướng cũ)
 * - Luật 86 #5: TOTEM_RESOLVE (/totem/reset) hoàn trả 100% vật liệu (1038, 1039, 8001) qua I1, chặn 409 ở Lv.1 Bậc 1
 * - Gỡ / đổi thẻ chỉ tháo, không hoàn trả; thẻ giữ nguyên Lv & Bậc (original_totem_cards)
 * - I10: GuestCleanupService dọn sạch original_hero_expansion_states
 */
@SpringBootTest
@AutoConfigureMockMvc
class F28OriginalTotemIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalHeroExpansionCatalog catalog;
    @Autowired private OriginalHeroExpansionService expansionService;
    @Autowired private OriginalHeroExpansionStateRepository expansionRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private GuestCleanupService guestCleanupService;
    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private OriginalTotemCardRepository cardRepo;

    private JsonNode choice(JsonNode res, int totemId) {
        for (JsonNode c : res.path("overview").path("totem").path("catalog")) {
            if (c.path("id").asInt() == totemId) return c;
        }
        return fail("Không thấy thẻ " + totemId);
    }

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private long findAttr(JsonNode attrs, int attrId) {
        for (JsonNode a : attrs) {
            if (a.path("attrId").asInt() == attrId) {
                return a.path("value").asLong();
            }
        }
        return 0L;
    }

    @Test
    void totemCumulativeStatsUniquenessResetRefundAndCleanup() throws Exception {
        assertEquals(16, catalog.allTotems().size());
        assertEquals(3, catalog.totemGrades(1).size());

        MockHttpSession session = new MockHttpSession();
        JsonNode st0 = getJson(session, "/api/state");
        long playerId = st0.path("profile").path("id").asLong();

        // Nạp đủ Vàng + 1038 (Đá Tiến Bậc Totem) + 1039 (Đá Cường Hóa Totem)
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(100_000_000L);
        playerRepo.save(p);
        rewardService.addStack(playerId, 1038, 200);
        rewardService.addStack(playerId, 1039, 1000);

        // Tạo 2 bản thể Anh Hùng để kiểm thử Luật 86 #2 (tính duy nhất)
        OriginalHeroInstance heroA = new OriginalHeroInstance();
        heroA.setPlayerId(playerId);
        heroA.setOriginalHeroId(11514L);
        heroA.setLevel(100);
        heroA.setBreakthrough(5);
        heroA.setStars(10);
        heroA = heroRepo.save(heroA);

        long secondHeroConfigId = catalog.allExclusives().stream()
                .map(OriginalHeroExpansionCatalog.ExclusiveWeapon::heroId)
                .filter(id -> id > 0 && id != 11514)
                .findFirst()
                .orElse(11514);

        OriginalHeroInstance heroB = new OriginalHeroInstance();
        heroB.setPlayerId(playerId);
        heroB.setOriginalHeroId(secondHeroConfigId);
        heroB.setLevel(100);
        heroB.setBreakthrough(5);
        heroB.setStars(10);
        heroB = heroRepo.save(heroB);

        long idA = heroA.getId();
        long idB = heroB.getId();

        // 1. Trang bị Totem #1 (Tank) cho Hero A — Lv.1: attr 11 = 500, attr 105 = 500
        JsonNode eqA = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/equip?totemId=1");
        JsonNode tot1 = eqA.path("overview").path("totem");
        assertTrue(tot1.path("equipped").asBoolean());
        assertEquals(1, tot1.path("level").asInt());
        assertEquals(1, tot1.path("grade").asInt());
        assertFalse(tot1.path("canReset").asBoolean());
        assertEquals(500L, findAttr(tot1.path("attributes"), 11));
        assertEquals(500L, findAttr(tot1.path("attributes"), 105));

        // Cài lại ở Lv.1 Bậc 1 phải bị chặn 409
        mockMvc.perform(post("/api/original-heroes/expansions/" + idA + "/totem/reset").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Ghi nhận tồn kho trước khi cường hóa & tiến bậc (sau khi ensureDevMaterials đã chạy ở equip)
        long goldBefore = playerRepo.findById(playerId).orElseThrow().getGold();
        long stone1038Before = rewardService.stackCount(playerId, 1038);
        long stone1039Before = rewardService.stackCount(playerId, 1039);

        // 2. Cường hóa lên Lv.6 (+5 cấp): thuộc tính PHẢI cộng dồn 500 + 5*20 = 600 (không rơi xuống 20!)
        JsonNode lv6 = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/level-up?times=5");
        JsonNode tot6 = lv6.path("overview").path("totem");
        assertEquals(6, tot6.path("level").asInt());
        assertTrue(tot6.path("canReset").asBoolean());
        assertFalse(tot6.path("resetRefundPreview").isEmpty());
        assertEquals(600L, findAttr(tot6.path("attributes"), 11));
        assertEquals(600L, findAttr(tot6.path("attributes"), 105));

        // Kiểm tra I2 computeHeroAttrMap khớp chính xác giá trị cộng dồn
        Map<Integer, Long> combatAttrMap = expansionService.computeHeroAttrMap(idA);
        assertEquals(600L, combatAttrMap.getOrDefault(11, 0L));
        assertEquals(600L, combatAttrMap.getOrDefault(105, 0L));

        // 3. Cường hóa tiếp lên trần Lv.20 (Sử Thi) -> Tiến Bậc lên Bậc 2 (Truyền Thuyết, MaxLv 40, +200 attr)
        postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/level-up?times=10");
        postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/level-up?times=4");
        JsonNode gr2 = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/grade-up");
        JsonNode totGr2 = gr2.path("overview").path("totem");
        assertEquals(20, totGr2.path("level").asInt());
        assertEquals(2, totGr2.path("grade").asInt());
        assertEquals(40, totGr2.path("maxLevel").asInt());
        assertEquals("Truyền Thuyết", totGr2.path("qualityName").asText());
        // Lv.1 (500) + Lv.2..20 (19 * 20 = 380) + Grade 2 (200) = 1080
        assertEquals(1080L, findAttr(totGr2.path("attributes"), 11));
        assertEquals(1080L, findAttr(totGr2.path("attributes"), 105));
        assertEquals(1080L, expansionService.computeHeroAttrMap(idA).getOrDefault(11, 0L));

        // Xác nhận tài nguyên đã bị tiêu hao
        assertTrue(playerRepo.findById(playerId).orElseThrow().getGold() < goldBefore);
        assertTrue(rewardService.stackCount(playerId, 1038) < stone1038Before);
        assertTrue(rewardService.stackCount(playerId, 1039) < stone1039Before);

        // 4. Luật 86 #2 Uniqueness: trên Hero B, catalog phải báo Totem #1 đang gắn trên Hero A (Lv.20, Bậc 2)
        JsonNode ovB = getJson(session, "/api/original-heroes/expansions/" + idB);
        JsonNode choice1OnB = null;
        for (JsonNode c : ovB.path("totem").path("catalog")) {
            if (c.path("id").asInt() == 1) {
                choice1OnB = c;
                break;
            }
        }
        assertNotNull(choice1OnB);
        assertEquals(idA, choice1OnB.path("equippedByHeroInstanceId").asLong());
        assertEquals(20, choice1OnB.path("equippedLevel").asInt());
        assertEquals(2, choice1OnB.path("equippedGrade").asInt());

        // Chuyển Totem #1 sang Hero B: giữ nguyên Lv.20 Bậc 2 trên Hero B và gỡ khỏi Hero A!
        JsonNode transferRes = postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/equip?totemId=1");
        assertEquals(idA, transferRes.path("extra").path("transferredFromHeroId").asLong());
        JsonNode totOnB = transferRes.path("overview").path("totem");
        assertTrue(totOnB.path("equipped").asBoolean());
        assertEquals(1, totOnB.path("totemId").asInt());
        assertEquals(20, totOnB.path("level").asInt());
        assertEquals(2, totOnB.path("grade").asInt());
        assertEquals(1080L, findAttr(totOnB.path("attributes"), 11));

        JsonNode ovAAfterTransfer = getJson(session, "/api/original-heroes/expansions/" + idA);
        assertFalse(ovAAfterTransfer.path("totem").path("equipped").asBoolean());
        assertEquals(0, ovAAfterTransfer.path("totem").path("totemId").asInt());

        // 5. Luật 86 #5 TOTEM_RESOLVE (/totem/reset): hoàn trả 100% Vàng, 1038, 1039 về chính xác số dư trước đó!
        JsonNode resetRes = postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/reset");
        assertTrue(resetRes.path("extra").path("rewards").size() >= 3);
        JsonNode totAfterReset = resetRes.path("overview").path("totem");
        assertEquals(1, totAfterReset.path("level").asInt());
        assertEquals(1, totAfterReset.path("grade").asInt());
        assertFalse(totAfterReset.path("canReset").asBoolean());
        assertEquals(500L, findAttr(totAfterReset.path("attributes"), 11));

        assertEquals(goldBefore, playerRepo.findById(playerId).orElseThrow().getGold(), "Hoàn 100% Vàng (8001)");
        assertEquals(stone1038Before, rewardService.stackCount(playerId, 1038), "Hoàn 100% Đá Tiến Bậc Totem (1038)");
        assertEquals(stone1039Before, rewardService.stackCount(playerId, 1039), "Hoàn 100% Đá Cường Hóa Totem (1039)");

        // 6. Gỡ thẻ chỉ tháo, không hoàn trả; gắn lại vẫn đúng Lv cũ
        postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/level-up?times=2");
        long goldAfterUp = playerRepo.findById(playerId).orElseThrow().getGold();
        long stoneAfterUp = rewardService.stackCount(playerId, 1039);
        assertTrue(stoneAfterUp < stone1039Before);
        JsonNode unequipRes = postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/equip?totemId=0");
        assertFalse(unequipRes.path("overview").path("totem").path("equipped").asBoolean());
        assertTrue(unequipRes.path("extra").path("rewards").isMissingNode());
        assertEquals(3, choice(unequipRes, 1).path("equippedLevel").asInt());
        assertTrue(choice(unequipRes, 1).path("equippedByHeroInstanceId").isNull());
        JsonNode back = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/equip?totemId=1");
        assertEquals(3, back.path("overview").path("totem").path("level").asInt());

        // 6b. Đổi sang thẻ khác cũng không hoàn trả; thẻ cũ giữ Lv
        JsonNode swap = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/equip?totemId=2");
        assertEquals(1, swap.path("overview").path("totem").path("level").asInt());
        assertTrue(swap.path("extra").path("rewards").isMissingNode());
        assertEquals(3, choice(swap, 1).path("equippedLevel").asInt());
        assertEquals(goldAfterUp, playerRepo.findById(playerId).orElseThrow().getGold());
        assertEquals(stoneAfterUp, rewardService.stackCount(playerId, 1039));

        // 6c. Tướng bị tiêu hao: thẻ không mất Lv
        postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/equip?totemId=1");
        postJson(session, "/api/original-heroes/expansions/" + idB + "/totem/level-up?times=1");
        loadoutService.unequipEverythingFromHero(playerId, idB);
        expansionRepo.delete(expansionRepo.findByHeroInstanceId(idB).orElseThrow());
        heroRepo.deleteById(idB);
        JsonNode again = postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/equip?totemId=1");
        assertEquals(4, again.path("overview").path("totem").path("level").asInt());

        // 6d. Chỉ Cài Lại mới hoàn 100%
        postJson(session, "/api/original-heroes/expansions/" + idA + "/totem/reset");
        assertEquals(goldBefore, playerRepo.findById(playerId).orElseThrow().getGold());
        assertEquals(stone1039Before, rewardService.stackCount(playerId, 1039));

        // 7. I10 GuestCleanupService dọn sạch bảng original_hero_expansion_states
        assertFalse(expansionRepo.findByPlayerId(playerId).isEmpty());
        assertFalse(cardRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(expansionRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(cardRepo.findByPlayerId(playerId).isEmpty());
    }
}
