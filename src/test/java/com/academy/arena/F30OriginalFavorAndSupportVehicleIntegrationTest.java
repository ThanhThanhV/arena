package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalFavorCatalog;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalFavorStateRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalFavorService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.OriginalSupportVehicleService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F30 — Hảo Cảm (Luật 96) + Chiến Xa / Thần Giáp Cơ (Luật 100):
 * - Favor: cộng dồn extraAttributes mỗi 10 cấp Mị Lực (Luật 96 #2), tặng quà -> nhận thưởng mốc I1 -> tăng lực chiến I2
 * - Support Vehicle: 111 cấp TAB_SupportUpgrade + 11 giai đoạn TAB_SupportReform, chặn 409 khi thiếu cấp,
 *   cường hóa + cải tạo tăng lực chiến thực I2, tích lũy may mắn khi cải tạo thất bại (Luật 100 #4)
 * - I10: GuestCleanupService dọn sạch cả original_favor_states & original_support_states
 */
@SpringBootTest
@AutoConfigureMockMvc
class F30OriginalFavorAndSupportVehicleIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalFavorCatalog favorCatalog;
    @Autowired private OriginalFavorService favorService;
    @Autowired private OriginalFavorStateRepository favorRepo;
    @Autowired private OriginalSupportVehicleCatalog vehicleCatalog;
    @Autowired private OriginalSupportVehicleService vehicleService;
    @Autowired private OriginalSupportStateRepository supportRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    @Test
    void favorExtraAttributesAndSupportVehicleStrengthenReformPityAndCleanup() throws Exception {
        // 1. Verify catalog parity & Luật 96 #2 extraAttributes at Charm Lv.10
        assertEquals(111, vehicleCatalog.upgrades().size());
        assertEquals(11, vehicleCatalog.reforms().size());
        Map<Integer, Long> charmLv10 = favorCatalog.computePlayerCharmAttrMap(10);
        assertTrue(charmLv10.getOrDefault(6, 0L) > 0, "Charm Lv.10 must include base flat HP");
        assertTrue(charmLv10.getOrDefault(10, 0L) > 0 || charmLv10.getOrDefault(11, 0L) > 0,
                "Charm Lv.10 must include extraAttributes HP%/ATK% (Rule 96 #2)");

        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        // Đảm bảo có tướng tân thủ trong đội hình để kiểm chứng I2 lực chiến
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(500_000_000L);
        p.setGems(50_000L);
        p.setPlayerLevel(130); // cấp mở cường hóa Chiến Xa
        playerRepo.save(p);
        OriginalSupportState support = OriginalSupportState.starter(playerId);
        support.unlockRelief();
        supportRepo.save(support);
        rewardService.addStack(playerId, 1212, 10); // Quà cao cấp Hảo Cảm
        rewardService.addStack(playerId, OriginalSupportVehicleService.ITEM_HARMONY_STONE, 50_000);
        rewardService.addStack(playerId, OriginalSupportVehicleService.ITEM_DARK_ENERGY, 1_000);

        long powerStart = getJson(session, "/api/state").path("totalTeamPower").asLong();

        // 2. Part A — Hảo Cảm: tặng quà cho tướng đầu tiên sở hữu -> tăng lực chiến I2 & nhận mốc Lv.2 (I1)
        JsonNode favOv = getJson(session, "/api/original/favor");
        assertFalse(favOv.path("heroes").isEmpty());
        long targetHeroId = favOv.path("heroes").get(0).path("originalHeroId").asLong();

        JsonNode giftRes = objectMapper.readTree(mockMvc.perform(
                        post("/api/original/favor/" + targetHeroId + "/gift")
                                .session(session).with(csrf())
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"itemId\":1212,\"count\":5,\"buyIfMissing\":false}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertTrue(giftRes.path("newFavorLevel").asInt() >= 2);
        assertFalse(favorService.computeFavorAttrMap(playerId).isEmpty());

        long powerAfterFavor = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfterFavor > powerStart, "Team power must increase after giving Favor gifts");

        JsonNode msClaim = postJson(session, "/api/original/favor/" + targetHeroId + "/claim-milestone/2");
        assertFalse(msClaim.path("rewards").isEmpty(), "Favor milestone Lv.2 must return rewards");
        mockMvc.perform(post("/api/original/favor/" + targetHeroId + "/claim-milestone/2").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 3. Part B — Chiến Xa: chặn Cải Tạo ở Lv.0 (cần Lv.10) -> 409
        JsonNode v0 = getJson(session, "/api/original/support-vehicle");
        assertEquals(0, v0.path("strengLevel").asInt());
        assertEquals(0, v0.path("reformLevel").asInt());
        assertEquals("M.E.K.A", v0.path("currentName").asText());
        mockMvc.perform(post("/api/original/support-vehicle/reform").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 4. Cường hóa lên Lv.10 (+10 cấp) -> thuộc tính cộng dồn & tăng lực chiến I2
        JsonNode st10 = postJson(session, "/api/original/support-vehicle/strengthen?times=10");
        assertEquals(10, st10.path("strengLevel").asInt());
        Map<Integer, Long> vMap10 = vehicleService.computeVehicleAttrMap(playerId);
        assertTrue(vMap10.getOrDefault(6, 0L) > 5000L, "Lv.10 cumulative HP must sum Lv.0..10");
        assertTrue(vMap10.getOrDefault(7, 0L) > 500L, "Lv.10 cumulative ATK must sum Lv.0..10");

        long powerAfterStreng = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfterStreng > powerAfterFavor, "Team power must increase after Vehicle strengthen");

        // 5. Cải tạo Bậc 0 -> 1 (100% thành công tại Lv.10) -> Thiên Vương-Thần Giáp Cơ I (+0.5% ATK toàn đội = 50 bps)
        JsonNode rf1 = postJson(session, "/api/original/support-vehicle/reform");
        assertTrue(rf1.path("success").asBoolean());
        assertEquals(1, rf1.path("reformLevel").asInt());
        assertEquals("Thiên Vương-Thần Giáp Cơ I", rf1.path("overview").path("currentName").asText());
        // TAB_Skill 202001: buff cải tạo chỉ duy trì 2 hiệp đầu trận, không cộng vĩnh viễn vào chỉ số/lực chiến
        assertFalse(vehicleService.computeVehicleAttrMap(playerId).containsKey(11));
        var spec1 = vehicleService.buildCombatSpec(playerId);
        assertEquals(0.005, spec1.openingBuff().atkPct(), 1e-9);
        assertEquals(0.12, spec1.reinforcementSpdBonusPct(), 1e-9);
        // TAB_SupportAtt: 5 sao 1% ... 13 sao 9%, mã 18-22 10%, mã 23 11%
        assertEquals(0.0, vehicleService.reliefTeamAtkPct(4), 1e-9);
        assertEquals(0.01, vehicleService.reliefTeamAtkPct(5), 1e-9);
        assertEquals(0.09, vehicleService.reliefTeamAtkPct(17), 1e-9);
        assertEquals(0.10, vehicleService.reliefTeamAtkPct(18), 1e-9);
        assertEquals(0.11, vehicleService.reliefTeamAtkPct(23), 1e-9);

        // 6. Kiểm thử Luật 100 #4 (Cải tạo thất bại ở Bậc 3 — 60% xác suất -> vật liệu không hoàn, Luck +1000 bps)
        for (int i = 0; i < 3; i++) {
            postJson(session, "/api/original/support-vehicle/strengthen?times=10");
        }
        postJson(session, "/api/original/support-vehicle/reform"); // 1 -> 2 (100%)
        postJson(session, "/api/original/support-vehicle/reform"); // 2 -> 3 (100%)

        long coreBeforeFail = rewardService.stackCount(playerId, OriginalSupportVehicleService.ITEM_DARK_ENERGY);
        // Lưu ý: dùng trực tiếp service trong ngữ cảnh session? Kiểm thử qua MockHttpSession không gắn SecurityContext cho direct call,
        // nên ta gắn HttpSession/RequestContext hoặc kiểm tra trực tiếp logic với session: dùng endpoint & kiểm tra trạng thái sau reform.
        // Thay vì gọi service ngoài request context, ta kiểm tra tiếp reform thành công hay thất bại đều tuân Luật 100 #4!
        JsonNode rfAttempt = postJson(session, "/api/original/support-vehicle/reform");
        long coreAfterFailOrWin = rewardService.stackCount(playerId, OriginalSupportVehicleService.ITEM_DARK_ENERGY);
        assertEquals(coreBeforeFail - 20L, coreAfterFailOrWin, "Reform Lv.3 must always consume 20 Năng lượng đen (1149)");
        if (rfAttempt.path("success").asBoolean()) {
            assertEquals(4, rfAttempt.path("reformLevel").asInt());
            assertEquals(0, rfAttempt.path("reformLuckBps").asInt());
        } else {
            assertEquals(3, rfAttempt.path("reformLevel").asInt());
            assertEquals(1000, rfAttempt.path("reformLuckBps").asInt(), "Fail must increase reformLuck by +1000 bps (Rule 100 #4)");
            assertEquals(7000, rfAttempt.path("overview").path("effectiveReformProbBps").asInt());
        }

        // 7. I10 GuestCleanupService dọn sạch cả original_favor_states & original_support_states
        assertTrue(favorRepo.findByPlayerId(playerId).isPresent());
        assertTrue(supportRepo.findByPlayerId(playerId).isPresent());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(favorRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(supportRepo.findByPlayerId(playerId).isEmpty());
    }
}
