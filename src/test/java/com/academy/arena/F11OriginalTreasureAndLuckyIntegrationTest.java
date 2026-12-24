package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalLuckyState;
import com.academy.arena.domain.entity.PlayerProfile;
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

        // 4. Tẩy luyện: thiếu đá thì chặn; đủ thì trừ u_Wash + 50 KC khóa 1 dòng, kết quả nằm chờ, Lưu mới áp dụng
        String wash = "/api/original-heroes/loadout/relics/" + mainRelicId + "/wash";
        mockMvc.perform(post(wash).session(session).with(csrf())).andExpect(status().isConflict());
        rewardService.addStack(playerId, 1059, 100L);
        long goldBefore = playerRepo.findById(playerId).orElseThrow().getGold();
        long gemsBefore = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode before = json(get("/api/original-heroes/loadout/relics/" + mainRelicId), session);
        assertEquals(2, before.path("props").size());
        assertEquals(2, before.path("suitCount").asInt());
        assertTrue(before.path("suitLines").get(0).path("active").asBoolean());
        assertFalse(before.path("suitLines").get(1).path("active").asBoolean());
        JsonNode washed = json(post(wash).param("lock", "0").with(csrf()), session).path("relic");
        assertEquals(1, washed.path("washCount").asInt());
        PlayerProfile afterWash = playerRepo.findById(playerId).orElseThrow();
        assertEquals(goldBefore - 100_000L, afterWash.getGold());
        assertEquals(gemsBefore - 50L, afterWash.getGems());
        assertEquals(96L, rewardService.stackCount(playerId, 1059));
        JsonNode pending = json(get("/api/original-heroes/loadout/relics/" + mainRelicId), session);
        assertEquals(before.path("props"), pending.path("props"));
        assertEquals(before.path("props").get(0).path("id"), pending.path("pendingProps").get(0).path("id"), "Dòng khóa giữ loại");
        json(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/replace").with(csrf()), session);
        JsonNode saved = json(get("/api/original-heroes/loadout/relics/" + mainRelicId), session);
        assertEquals(pending.path("pendingProps"), saved.path("props"));
        assertEquals(0, saved.path("pendingProps").size());
        List<Long> fodderIds = java.util.stream.StreamSupport.stream(saved.path("fodders").spliterator(), false).map(f -> f.path("id").asLong()).toList();
        assertTrue(fodderIds.containsAll(relicIds.subList(1, 3)) && !fodderIds.contains(secondSlotRelicId));
        mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/replace").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Ghép 3→1: tốn 1050×12 + 1051×60, chọn dòng giữ lại; chọn trùng thuộc tính hoặc thiếu vật liệu thì chặn
        String synth = "/api/original-heroes/loadout/relics/" + mainRelicId + "/synthesize";
        mockMvc.perform(post(synth).session(session).with(csrf())).andExpect(status().isConflict());
        rewardService.addStack(playerId, 1050, 12L);
        rewardService.addStack(playerId, 1051, 60L);
        mockMvc.perform(post(synth).param("keep", mainRelicId + ":0").session(session).with(csrf())).andExpect(status().isConflict());
        JsonNode synthNode = json(post(synth).param("fodders", relicIds.get(1) + "," + relicIds.get(2))
                .param("keep", mainRelicId + ":0," + mainRelicId + ":1").with(csrf()), session);
        assertEquals(2, synthNode.path("relic").path("stars").asInt());
        assertEquals(102321, synthNode.path("relic").path("originalConfigId").asInt());
        assertEquals(1, synthNode.path("relic").path("washCount").asInt());
        assertEquals(0L, rewardService.stackCount(playerId, 1051));
        assertTrue(relicRepo.findById(relicIds.get(1)).isEmpty());
        JsonNode fused = json(get("/api/original-heroes/loadout/relics/" + mainRelicId), session);
        assertEquals(saved.path("props").get(0).path("attType"), fused.path("props").get(0).path("attType"));

        // Ghép Bảo Khí thuộc bộ không có trong 4 bộ kiểu cũ vẫn giữ nguyên bộ (Ma Nữ 106)
        profile = playerRepo.findById(playerId).orElseThrow();
        List<Long> witch = rewardService.grant(profile, List.of(new ItemStack(106211, 3L), new ItemStack(1050, 6L), new ItemStack(1051, 30L)))
                .items().stream().filter(g -> "relic".equals(g.target())).map(OriginalRewardService.GrantedItem::instanceId).toList();
        playerRepo.save(profile);
        assertEquals(106221, json(post("/api/original-heroes/loadout/relics/" + witch.get(0) + "/synthesize").with(csrf()), session)
                .path("relic").path("originalConfigId").asInt());

        // 6. Đổi: 48 món Hoàn Mỹ cùng sao, giá 200 KC ở 2 sao; đang mặc không đổi sang ô khác
        assertEquals(48, json(get("/api/original-heroes/loadout/relics/" + mainRelicId + "/exchange-targets"), session).size());
        String exchange = "/api/original-heroes/loadout/relics/" + mainRelicId + "/exchange";
        mockMvc.perform(post(exchange).param("targetConfigId", "107322").session(session).with(csrf())).andExpect(status().isConflict());
        mockMvc.perform(post(exchange).param("targetConfigId", "107331").session(session).with(csrf())).andExpect(status().isBadRequest());
        long gemsBeforeEx = playerRepo.findById(playerId).orElseThrow().getGems();
        assertEquals(107321, json(post(exchange).param("targetConfigId", "107321").with(csrf()), session)
                .path("relic").path("originalConfigId").asInt());
        assertEquals(gemsBeforeEx - 200L, playerRepo.findById(playerId).orElseThrow().getGems());

        // 7. Bán: đang mặc bị chặn; tháo ra bán được u_Sell + hoàn 1 lần tẩy (100.000 Vàng + 4 Đá Tẩy Luyện)
        mockMvc.perform(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/sell")
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());
        loadoutService.unequipEverythingFromHero(playerId, hero.getId());
        long goldBeforeSell = playerRepo.findById(playerId).orElseThrow().getGold();
        long stonesBefore = rewardService.stackCount(playerId, 1059);
        JsonNode sold = json(post("/api/original-heroes/loadout/relics/" + mainRelicId + "/sell").with(csrf()), session);
        assertEquals(goldBeforeSell + 100_000L, playerRepo.findById(playerId).orElseThrow().getGold());
        assertTrue(rewardService.stackCount(playerId, 1059) >= stonesBefore + 4L);
        assertTrue(sold.path("rewards").size() >= 4);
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

        // Làm mới Cửa hàng Tầm Bảo #7 tốn 20 Kim Cương (Q72), không trừ Điểm TB (8017)
        long ptsBeforeRef = rewardService.stackCount(playerId, 8017);
        mockMvc.perform(post("/api/original/shop/7/refresh").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(ptsBeforeRef, rewardService.stackCount(playerId, 8017));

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

    private JsonNode json(org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder req, MockHttpSession session) throws Exception {
        return objectMapper.readTree(mockMvc.perform(req.session(session)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(java.nio.charset.StandardCharsets.UTF_8));
    }

    private long fetchCombatPower(MockHttpSession session, long heroInstanceId) throws Exception {
        String json = mockMvc.perform(get("/api/original-hero-progression/instances/" + heroInstanceId)
                        .session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(json).path("computedStats").path("combatPower").asLong();
    }
}
