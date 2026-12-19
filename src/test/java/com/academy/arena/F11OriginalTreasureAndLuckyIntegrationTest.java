package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalLuckyState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.RelicSetType;
import com.academy.arena.domain.enums.RelicSlotType;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalLuckyStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalHeroLoadoutService;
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

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F11 — Kiểm thử tích hợp trọn vẹn Bảo Khí (TAB_Treasure*) + Tầm Bảo (UILucky + Shop #7 I9 + Reset 0h I7).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F11OriginalTreasureAndLuckyIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private RelicRepository relicRepo;
    @Autowired private OriginalLuckyStateRepository luckyStateRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void fullTreasureOperationsAndLuckyShopDailyResetAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Khởi tạo Khách + tướng gốc 12516 (Lv.100, 6★, bậc 4)
        mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()))
                .andExpect(status().isOk());
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        OriginalHeroInstance hero = heroRepo.findByPlayerIdOrderByIdAsc(playerId).get(0);
        hero.setLevel(100);
        hero.setStars(6);
        hero.setBreakthrough(4);
        heroRepo.save(hero);

        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setGold(5_000_000L);
        profile.setGems(5_000L);
        playerRepo.save(profile);

        // 2. I1: Cấp 3 Bảo Khí giống nhau bậc 3 1★ (102311 = Chủ Thủ Hỏa Diệm 1★) + 1 món cùng bộ khác ô (102312 = Phụ Thủ Hỏa Diệm 1★)
        profile = playerRepo.findById(playerId).orElseThrow();
        var granted = rewardService.grant(profile, List.of(
                new ItemStack(102311, 3L),
                new ItemStack(102312, 1L)
        ));
        List<Long> relicIds = granted.items().stream()
                .filter(g -> "relic".equals(g.target()))
                .map(OriginalRewardService.GrantedItem::instanceId)
                .toList();
        assertEquals(4, relicIds.size());
        long mainRelicId = relicIds.get(0);
        long secondSlotRelicId = relicIds.get(3);

        // 3. Trang bị 2 món cùng bộ -> I2 lực chiến tăng + bộ 2 món kích hoạt + /api/state phản ánh đúng equippedOriginalHeroInstanceId & originalName
        long powerBefore = fetchCombatPower(session, hero.getId());
        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/relics/equip")
                        .param("relicId", String.valueOf(mainRelicId))
                        .session(session).with(csrf()))
                .andExpect(status().isOk());
        String loJson = mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/relics/equip")
                        .param("relicId", String.valueOf(secondSlotRelicId))
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode loNode = objectMapper.readTree(loJson);
        assertEquals(2, loNode.path("equippedRelics").size());
        assertFalse(loNode.path("activeRelicSetBonuses").isEmpty(), "Mặc 2 món cùng bộ phải kích hoạt hiệu ứng bộ");
        long powerWithRelics = fetchCombatPower(session, hero.getId());
        assertTrue(powerWithRelics > powerBefore, "Mặc Bảo Khí phải tăng lực chiến (I2)");

        String stateJson = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode relicInState = null;
        for (JsonNode n : objectMapper.readTree(stateJson).path("relics")) {
            if (n.path("id").asLong() == mainRelicId) {
                relicInState = n;
                break;
            }
        }
        assertNotNull(relicInState);
        assertEquals(hero.getId().longValue(), relicInState.path("equippedOriginalHeroInstanceId").asLong());
        assertEquals(102311, relicInState.path("originalConfigId").asInt());
        assertFalse(relicInState.path("originalName").asText("").isBlank());

        // 4. TREASURE_WASH (preview=true -> 50 KC, chưa ghi đè subStat hiện tại) + TREASURE_REPLACE (Lưu -> áp dụng subStat)
        RelicInstance beforeWash = relicRepo.findById(mainRelicId).orElseThrow();
        Integer oldSubType = beforeWash.getSubStatType();
        Integer oldSubVal = beforeWash.getSubStatValue();
        String washJson = mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/wash")
                        .param("highMode", "false")
                        .param("preview", "true")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode washNode = objectMapper.readTree(washJson).path("relic");
        assertTrue(washNode.path("pendingSubStatValue").asInt() > 0, "preview=true phải sinh pendingSubStat");
        assertEquals(1, washNode.path("washCount").asInt());
        assertEquals(oldSubType, relicRepo.findById(mainRelicId).orElseThrow().getSubStatType());
        assertEquals(oldSubVal, relicRepo.findById(mainRelicId).orElseThrow().getSubStatValue());

        int expectedNewType = washNode.path("pendingSubStatType").asInt();
        int expectedNewVal = washNode.path("pendingSubStatValue").asInt();
        String repJson = mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/replace")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode repRelic = objectMapper.readTree(repJson).path("relic");
        assertEquals(expectedNewType, repRelic.path("subStatType").asInt());
        assertEquals(expectedNewVal, repRelic.path("subStatValue").asInt());
        assertTrue(repRelic.path("pendingSubStatType").isNull());

        // 5. TREASURE_SYNTHESIS (3→1: mainRelicId + 2 bản sao 102311 chưa mặc -> lên 2★, cập nhật originalConfigId)
        String synthJson = mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/synthesize")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode synthNode = objectMapper.readTree(synthJson);
        assertEquals(2, synthNode.path("foddersConsumed").asInt());
        assertEquals(2, synthNode.path("relic").path("stars").asInt());
        assertEquals(102321, synthNode.path("relic").path("originalConfigId").asInt());

        // 6. TREASURE_EXCHANGE (bậc 3 LEGENDARY/PERFECT: đổi sang bộ VOID_AEGIS tốn 100 KC)
        long gemsBeforeEx = playerRepo.findById(playerId).orElseThrow().getGems();
        String exJson = mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/exchange")
                        .param("targetSet", "VOID_AEGIS")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode exNode = objectMapper.readTree(exJson);
        assertEquals("VOID_AEGIS", exNode.path("relic").path("setType").asText());
        assertEquals(gemsBeforeEx - 100L, playerRepo.findById(playerId).orElseThrow().getGems());

        // 7. Bán / Phân giải Bảo Khí: đang mặc bị chặn 409; sau I13 unequipEverythingFromHero bán thành công (+Vàng & +1059)
        mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/sell")
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());

        loadoutService.unequipEverythingFromHero(playerId, hero.getId());
        assertNull(relicRepo.findById(mainRelicId).orElseThrow().getEquippedOriginalHeroInstanceId());

        long essenceBefore = rewardService.stackCount(playerId, 1059);
        String sellJson = mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/sell")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        long essenceGain = objectMapper.readTree(sellJson).path("essenceEarned").asLong();
        assertTrue(essenceGain > 0);
        assertEquals(essenceBefore + essenceGain, rewardService.stackCount(playerId, 1059));
        assertTrue(relicRepo.findById(mainRelicId).isEmpty());

        // 8. Tầm Bảo + I9 (Cửa hàng Tầm Bảo #7 dùng Điểm TB 8017) + I7 (Reset vòng quay lúc 0h)
        mockMvc.perform(get("/api/original/lucky").session(session))
                .andExpect(status().isOk());
        rewardService.addStack(playerId, 8017, 25_000L);
        String shop7Json = mockMvc.perform(get("/api/original/shop/7").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode shop7 = objectMapper.readTree(shop7Json);
        assertEquals(7, shop7.path("shopId").asInt());
        assertEquals(8017, shop7.path("currencyItemId").asInt());
        assertTrue(shop7.path("goods").size() > 0, "Cửa hàng Tầm Bảo #7 phải có danh sách mặt hàng TAB_Goods");

        // Làm mới Cửa hàng Tầm Bảo #7 tốn 50 Điểm TB (8017)
        long ptsBeforeRef = rewardService.stackCount(playerId, 8017);
        mockMvc.perform(post("/api/original/shop/7/refresh").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(ptsBeforeRef - 50L, rewardService.stackCount(playerId, 8017));

        // I7: Giả lập trạng thái ngày hôm qua (đang khóa cooldown làm mới) -> gọi GET /api/original/lucky phải tự reset 0h
        mockMvc.perform(post("/api/original/lucky/refresh?type=1").session(session).with(csrf()))
                .andExpect(status().isOk());
        OriginalLuckyState luckyState = luckyStateRepo.findByPlayerId(playerId).orElseThrow();
        assertTrue(luckyState.getNormalFreeRefreshAt() > System.currentTimeMillis());
        luckyState.setResetDate(LocalDate.now().minusDays(1));
        luckyStateRepo.save(luckyState);

        String afterResetJson = mockMvc.perform(get("/api/original/lucky").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertTrue(objectMapper.readTree(afterResetJson).path("normal").path("freeRefreshAvailable").asBoolean(),
                "Qua mốc 0h phải tự reset vòng quay & mở lại làm mới miễn phí (I7)");

        // 9. I10: Dọn Guest xóa sạch cả relics và original_lucky_states
        assertFalse(relicRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
        assertTrue(luckyStateRepo.findByPlayerId(playerId).isPresent());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(relicRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
        assertTrue(luckyStateRepo.findByPlayerId(playerId).isEmpty());
    }

    private long fetchCombatPower(MockHttpSession session, long heroInstanceId) throws Exception {
        String json = mockMvc.perform(get("/api/original-hero-progression/instances/" + heroInstanceId)
                        .session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(json).path("computedStats").path("combatPower").asLong();
    }
}
