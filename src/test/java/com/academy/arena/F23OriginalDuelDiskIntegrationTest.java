package com.academy.arena;

import com.academy.arena.domain.entity.OriginalDuelDiskState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalDuelDiskStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalDuelDiskService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.util.GameTime;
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

/**
 * F23 — Kiểm thử tích hợp Duel Disk + Thẻ Quyết Đấu chuẩn APK:
 * CARD_LOCK (khóa bảo vệ thẻ khỏi phân giải lẻ & phân tách nhanh, tự chuyển khóa khi nâng sao/tiến hóa),
 * TAB_SimpleShop[3501] (mua Thẻ Di Tích bằng Vàng 1.800.000 Vàng/gói, giới hạn 12/ngày, reset 0h I7),
 * hoàn nguyên liệu Kính Toái (Luật 89 #10), hào quang chỉ số I2 & dọn Guest I10.
 */
@SpringBootTest
@AutoConfigureMockMvc
class F23OriginalDuelDiskIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalDuelDiskStateRepository stateRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalDuelDiskService duelDiskService;
    @Autowired private OriginalRewardService rewards;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void cardLockProtectsSingleAndBulkResolveTransfersOnStarUpAndGoldPackBuyRespectsDailyLimit() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        JsonNode init = getJson(session, "/api/original/duel-disk");
        assertEquals(OriginalDuelDiskService.RELIC_PACK_GOLD_PRICE, init.path("relicPackGoldPrice").asLong());
        assertEquals(12, init.path("relicPackDailyLimit").asInt());
        assertEquals(0, init.path("relicPackBoughtToday").asInt());

        // 1) CARD_LOCK: Khóa thẻ 1110 (Hắc Long Mắt Đỏ 1★) → chặn resolve lẻ (409) & giữ nguyên khi resolve-bulk phẩm chất 2
        rewards.addStack(playerId, 1710101, 2); // tổng >= 3 bản 1110
        JsonNode locked = postJson(session, "/api/original/duel-disk/cards/1110/lock");
        assertTrue(locked.path("resultCard").path("locked").asBoolean());

        mockMvc.perform(post("/api/original/duel-disk/cards/1110/resolve?count=1").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Thêm 1 thẻ phẩm chất 2 khác (1210 -> itemId 1710201) KHÔNG khóa → resolve-bulk chỉ phân giải 1210, giữ nguyên 1110!
        long count1110BeforeBulk = rewards.stackCount(playerId, 1710101);
        rewards.addStack(playerId, 1710201, 1);
        mockMvc.perform(post("/api/original/duel-disk/cards/resolve-bulk")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"qualities\":[2]}"))
                .andExpect(status().isOk());
        assertEquals(count1110BeforeBulk, rewards.stackCount(playerId, 1710101),
                "Thẻ 1110 đang bị khóa phải được bảo vệ nguyên vẹn khi phân tách hàng loạt");
        assertEquals(0L, rewards.stackCount(playerId, 1710201),
                "Thẻ 1210 không khóa phải bị phân tách bình thường");

        // 2) Nâng sao thẻ 1110 đang khóa lên 1120 (2★) → tự động chuyển trạng thái khóa sang 1120!
        JsonNode starUp = postJson(session, "/api/original/duel-disk/cards/1110/star-up");
        assertEquals(1120, starUp.path("resultCard").path("id").asInt());
        assertTrue(starUp.path("resultCard").path("locked").asBoolean(),
                "Nâng sao thẻ đang khóa phải tự chuyển khóa sang thẻ bậc mới");

        // Mở khóa 1120 → cho phép phân giải bình thường
        JsonNode unlocked = postJson(session, "/api/original/duel-disk/cards/1120/lock");
        assertFalse(unlocked.path("resultCard").path("locked").asBoolean());
        postJson(session, "/api/original/duel-disk/cards/1120/resolve?count=1");

        // 3) TAB_SimpleShop[3501] (Luật 89 #6): Mua Thẻ Di Tích 3501 bằng Vàng (1.8M Vàng/gói, tối đa 12/ngày)
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        playerRepo.save(p);
        long packBefore = rewards.stackCount(playerId, OriginalDuelDiskService.PACK_RELIC);

        JsonNode buy3 = postJson(session, "/api/original/duel-disk/packs/buy-relic?count=3");
        assertEquals(3, buy3.path("overview").path("relicPackBoughtToday").asInt());
        assertEquals(packBefore + 3L, rewards.stackCount(playerId, OriginalDuelDiskService.PACK_RELIC));
        assertEquals(50_000_000L - 3L * OriginalDuelDiskService.RELIC_PACK_GOLD_PRICE,
                playerRepo.findById(playerId).orElseThrow().getGold());

        // Mua quá 12/ngày (còn 9 mà mua 10) → 409 Conflict
        mockMvc.perform(post("/api/original/duel-disk/packs/buy-relic?count=10").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // I7: Qua mốc 0h ngày mới → tự động reset bộ đếm mua về 0
        OriginalDuelDiskState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setRelicPackBuyDate(GameTime.today().minusDays(1).toString());
        stateRepo.save(st);
        JsonNode nextDay = getJson(session, "/api/original/duel-disk");
        assertEquals(0, nextDay.path("relicPackBoughtToday").asInt());

        // 4) I2: Hào quang chỉ số đội hình từ Duel Disk phải > 0
        var aura = duelDiskService.computeTeamAura(playerId);
        assertNotNull(aura);
        assertTrue(aura.hp() > 0 && aura.atk() > 0);

        // 5) Luật 89 #10: Phân giải thẻ Kính Toái 3151 (EvoLevel 1) hoàn trả nguyên liệu tiến hóa Chìa Khóa Ngàn Năm (1144 × 2)
        rewards.addStack(playerId, 1730106, 1);
        long keyBefore = rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_KEY);
        postJson(session, "/api/original/duel-disk/cards/3151/resolve?count=1");
        assertEquals(keyBefore + 2L, rewards.stackCount(playerId, OriginalDuelDiskService.ITEM_MILLENNIUM_KEY));

        // 6) I10: GuestCleanupService xóa sạch original_duel_disk_states
        assertTrue(stateRepo.findByPlayerId(playerId).isPresent());
        guestCleanupService.purgeOrphanGuest(playerId);
        assertTrue(stateRepo.findByPlayerId(playerId).isEmpty());
    }
}
