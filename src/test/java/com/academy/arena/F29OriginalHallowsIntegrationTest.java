package com.academy.arena;

import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHallowsStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHallowsService;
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
 * F29 — Thánh Đường / Thánh Vật (TAB_Hallows*, TAB_HallowStrengthen, Luật 102):
 * - Luật 102 #5: Khắc ấn phe Hỗn Loạn (race=7) chặn tự dưỡng (409), tự động tính bình quân 5 hệ cơ bản (1..5)
 *   và không buff lặp thuộc tính toàn thể anh hùng (teamAttrs).
 * - I2: computeAttrMapForHeroRace trả đầy đủ 9 thuộc tính APK gồm 118/119/120 (không chỉ 5 trường cơ bản).
 * - I1: claimMission & resetAdvance (200 KC) trả danh sách rewards và hoàn trả 100% 1030/1031; chặn nhận lặp / reset trùng 409.
 * - I10: GuestCleanupService dọn sạch original_hallows_states.
 */
@SpringBootTest
@AutoConfigureMockMvc
class F29OriginalHallowsIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalHallowsService hallowsService;
    @Autowired private OriginalHallowsStateRepository hallowsRepo;
    @Autowired private OriginalItemStackRepository stackRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private void setStack(long playerId, int itemId, long count) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseGet(() -> new OriginalItemStack(playerId, itemId, 0L));
        s.setCount(count);
        stackRepo.save(s);
    }

    private JsonNode findRace(JsonNode overview, int race) {
        for (JsonNode h : overview.path("hallows")) {
            if (h.path("race").asInt() == race) return h;
        }
        return null;
    }

    @Test
    void chaosAveragingFullAttrMapRewardsAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // Nạp đủ Vàng, KC và vật liệu Thánh Văn cho cả 5 hệ cơ bản
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(100_000_000L);
        p.setGems(10_000L);
        playerRepo.save(p);
        for (int id : new int[]{1025, 1026, 1027, 1028, 1029, 1030, 1031, 1154, 1155, 1156, 1157, 1158, 1159}) {
            setStack(playerId, id, 5000L);
        }

        // 1. Luật 102 #5: Khắc ấn Hỗn Loạn (race=7) không thể tự dưỡng -> 409
        mockMvc.perform(post("/api/original/hallows/7/strengthen").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 2. Cường hóa mỗi hệ trong 5 hệ cơ bản (1..5) lên +2 => bình quân Hỗn Loạn (race=7) phải tự động đạt +2!
        JsonNode lastStrong = null;
        for (int r = 1; r <= 5; r++) {
            postJson(session, "/api/original/hallows/" + r + "/strengthen");
            lastStrong = postJson(session, "/api/original/hallows/" + r + "/strengthen");
        }
        JsonNode chaosDto = findRace(lastStrong.path("overview"), 7);
        assertNotNull(chaosDto);
        assertEquals(2, chaosDto.path("strongLv").asInt(), "Chaos (race=7) must average the 5 base Hallows (+2)");
        assertFalse(chaosDto.path("canStrengthen").asBoolean(), "Chaos must not be manually strengthenable");
        assertTrue(chaosDto.path("strongTeamAttrs").isEmpty(), "Chaos must not duplicate global teamAttrs (Rule 102 #5)");

        // 3. I2: computeAttrMapForHeroRace phải chứa đủ thuộc tính khắc chế 118 & 119 cho cả hệ 1 lẫn hệ 7!
        Map<Integer, Long> r1Attrs = hallowsService.computeAttrMapForHeroRace(playerId, 1);
        assertEquals(20L, r1Attrs.getOrDefault(118, 0L), "Race 1 +2 must include attr 118 (+20)");
        assertEquals(20L, r1Attrs.getOrDefault(119, 0L), "Race 1 +2 must include attr 119 (+20)");

        Map<Integer, Long> r7Attrs = hallowsService.computeAttrMapForHeroRace(playerId, 7);
        assertEquals(20L, r7Attrs.getOrDefault(118, 0L), "Chaos averaged +2 must include attr 118 (+20)");
        assertEquals(20L, r7Attrs.getOrDefault(119, 0L), "Chaos averaged +2 must include attr 119 (+20)");

        // 4. Nâng Hệ 1 lên Lv.10 -> Tiến Bậc -> Cài lại Tiến Bậc (200 KC, trả rewards 1030 & 1031 qua I1)
        for (int i = 0; i < 18; i++) {
            postJson(session, "/api/original/hallows/1/level-up");
        }
        long gemsBeforeReset = playerRepo.findById(playerId).orElseThrow().getGems();
        long s1030Before = stackRepo.findByPlayerIdAndItemId(playerId, 1030).orElseThrow().getCount();
        long s1031Before = stackRepo.findByPlayerIdAndItemId(playerId, 1031).orElseThrow().getCount();

        postJson(session, "/api/original/hallows/1/advance");
        assertTrue(stackRepo.findByPlayerIdAndItemId(playerId, 1030).orElseThrow().getCount() < s1030Before);

        JsonNode resetRes = postJson(session, "/api/original/hallows/1/reset-advance");
        assertEquals(2, resetRes.path("rewards").size(), "Reset Advance must return both 1030 and 1031 in rewards");
        assertEquals(gemsBeforeReset - 200L, playerRepo.findById(playerId).orElseThrow().getGems());
        assertEquals(s1030Before, stackRepo.findByPlayerIdAndItemId(playerId, 1030).orElseThrow().getCount());
        assertEquals(s1031Before, stackRepo.findByPlayerIdAndItemId(playerId, 1031).orElseThrow().getCount());

        // Cài lại lần 2 khi advIndex=0 -> 409
        mockMvc.perform(post("/api/original/hallows/1/reset-advance").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Nhận thưởng mốc nhiệm vụ Lv.10 hệ 1 -> trả rewards I1 & chặn nhận trùng 409
        JsonNode h1 = findRace(resetRes.path("overview"), 1);
        int lv10MissionId = -1;
        for (JsonNode m : h1.path("missions")) {
            if (m.path("needLv").asInt() == 10 && m.path("claimable").asBoolean()) {
                lv10MissionId = m.path("id").asInt();
                break;
            }
        }
        assertTrue(lv10MissionId > 0);
        JsonNode claimRes = postJson(session, "/api/original/hallows/missions/" + lv10MissionId + "/claim");
        assertEquals(1, claimRes.path("rewards").size(), "Mission claim must return granted item in rewards");
        mockMvc.perform(post("/api/original/hallows/missions/" + lv10MissionId + "/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 6. I10 GuestCleanupService dọn sạch original_hallows_states
        assertTrue(hallowsRepo.findByPlayerId(playerId).isPresent());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(hallowsRepo.findByPlayerId(playerId).isEmpty());
    }
}
