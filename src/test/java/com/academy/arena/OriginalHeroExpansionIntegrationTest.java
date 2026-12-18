package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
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
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** E7 + E6 + E5 + E3 — Kiểm thử tích hợp 6 hệ thống mở rộng trên màn tướng gốc UIMyHero. */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalHeroExpansionIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalHeroExpansionCatalog catalog;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkExpansionTables() {
        assertEquals(47, catalog.allExclusives().size());
        assertNotNull(catalog.exclusiveForHero(11514)); // Saitama — Găng Tay Cự Nhân
        assertEquals("Găng Tay Cự Nhân", catalog.exclusiveForHero(11514).name());
        assertEquals(7, catalog.allFollowerGrades().size());
        assertEquals(9, catalog.allStands().size());
        assertNotNull(catalog.standForHero(11514)); // Saitama — The Hand
        assertEquals("The Hand", catalog.standForHero(11514).name());
        assertEquals(11, catalog.allOrbments().size());
        assertTrue(catalog.allOrbmentHoles().size() >= 6);
        assertEquals(40, catalog.allOrbmentGems().size());
        assertEquals(16, catalog.allTotems().size());
    }

    @Test
    void fullWorkflowAllSixHeroExpansionsBoostCombatPower() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode st0 = getJson(session, "/api/state");
        long playerId = st0.path("profile").path("id").asLong();

        // Tạo bản thể Saitama (11514) 18★ — có đủ cả Exclusive (Găng Tay Cự Nhân), AidProject, Stand (The Hand), Follower, Orbment, Totem!
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(50_000_000L);
        p.setGems(50_000L);
        p.setBreakthroughStones(100_000L);
        playerRepo.save(p);

        OriginalHeroInstance saitama = new OriginalHeroInstance();
        saitama.setPlayerId(playerId);
        saitama.setOriginalHeroId(11514L);
        saitama.setLevel(100);
        saitama.setBreakthrough(5);
        saitama.setStars(18);
        saitama.setShards(0);
        saitama = heroRepo.save(saitama);
        long hid = saitama.getId();

        // Xếp Saitama vào đội hình để kiểm tra biến thiên Lực Chiến
        mockMvc.perform(put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + hid + "},"
                                + "{\"slotIndex\":1,\"originalHeroInstanceId\":null},{\"slotIndex\":2,\"originalHeroInstanceId\":null},"
                                + "{\"slotIndex\":3,\"originalHeroInstanceId\":null},{\"slotIndex\":4,\"originalHeroInstanceId\":null}]}"))
                .andExpect(status().isOk());

        long powerBefore = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerBefore > 0);

        // 0. Overview
        JsonNode ov = getJson(session, "/api/original-heroes/expansions/" + hid);
        assertTrue(ov.path("exclusive").path("supported").asBoolean());
        assertTrue(ov.path("aidProject").path("supported").asBoolean());
        assertTrue(ov.path("stand").path("supported").asBoolean());
        assertEquals("Găng Tay Cự Nhân", ov.path("exclusive").path("name").asText());
        assertEquals("The Hand", ov.path("stand").path("name").asText());

        // 1. E7a Exclusive: Kích hoạt -> Tăng cấp +5
        JsonNode exAct = postJson(session, "/api/original-heroes/expansions/" + hid + "/exclusive/activate");
        assertTrue(exAct.path("overview").path("exclusive").path("activated").asBoolean());
        JsonNode exLv = postJson(session, "/api/original-heroes/expansions/" + hid + "/exclusive/level-up?times=5");
        assertEquals(6, exLv.path("overview").path("exclusive").path("level").asInt());

        // 2. E7b AidProject: Thắp sáng 2 nút liên tiếp
        JsonNode aid1 = postJson(session, "/api/original-heroes/expansions/" + hid + "/aid/activate");
        assertEquals(1, aid1.path("overview").path("aidProject").path("currentStarId").asInt());
        JsonNode aid2 = postJson(session, "/api/original-heroes/expansions/" + hid + "/aid/activate");
        assertEquals(2, aid2.path("overview").path("aidProject").path("currentStarId").asInt());

        // 3. E7c Follower: Thăng 2 bậc -> Tẩy luyện -> Lưu
        postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/upgrade");
        JsonNode fol2 = postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/upgrade");
        assertEquals(2, fol2.path("overview").path("follower").path("grade").asInt());
        assertEquals(1, fol2.path("overview").path("follower").path("randomStats").size());

        JsonNode folRoll = objectMapper.readTree(mockMvc.perform(
                        post("/api/original-heroes/expansions/" + hid + "/follower/roll")
                                .session(session).with(csrf())
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"lockedSlots\":[]}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertEquals(1, folRoll.path("overview").path("follower").path("pendingStats").size());
        JsonNode folSave = postJson(session, "/api/original-heroes/expansions/" + hid + "/follower/save");
        assertEquals(0, folSave.path("overview").path("follower").path("pendingStats").size());

        // 4. E6 Stand: Kích hoạt -> Bồi dưỡng 2 lần
        JsonNode stAct = postJson(session, "/api/original-heroes/expansions/" + hid + "/stand/activate");
        assertTrue(stAct.path("overview").path("stand").path("activated").asBoolean());
        JsonNode stTr = postJson(session, "/api/original-heroes/expansions/" + hid + "/stand/train");
        assertEquals(1, stTr.path("overview").path("stand").path("level").asInt());
        assertTrue(stTr.path("overview").path("stand").path("hpBonus").asLong() > 0);

        // 5. E5 Orbment: Trang bị Máy Dẫn Lực #1 -> Nâng sao -> Khảm Bảo Thạch -> Ghép 3->1
        JsonNode orbEq = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/equip?orbmentId=1");
        assertTrue(orbEq.path("overview").path("orbment").path("equipped").asBoolean());
        JsonNode orbStar = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/star-up");
        assertEquals(2, orbStar.path("overview").path("orbment").path("star").asInt());
        JsonNode orbSock = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/socket?hole=1&gemId=1");
        assertFalse(orbSock.path("overview").path("orbment").path("holes").get(0).path("equippedGem").isNull());
        JsonNode orbComp = postJson(session, "/api/original-heroes/expansions/" + hid + "/orbment/compose-gem?gemId=1");
        assertTrue(orbComp.path("extra").path("resultItemId").asInt() > 0);

        // 6. E3 Totem: Trang bị Totem #1 -> Cường hóa +5
        JsonNode totEq = postJson(session, "/api/original-heroes/expansions/" + hid + "/totem/equip?totemId=1");
        assertTrue(totEq.path("overview").path("totem").path("equipped").asBoolean());
        JsonNode totLv = postJson(session, "/api/original-heroes/expansions/" + hid + "/totem/level-up?times=5");
        assertEquals(6, totLv.path("overview").path("totem").path("level").asInt());

        // 7. Lực chiến tổng của đội hình phải tăng rõ rệt sau khi kích hoạt 6 hệ thống!
        long powerAfter = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfter > powerBefore, "Lực chiến đội hình phải tăng sau khi bồi dưỡng 6 hệ thống mở rộng (" + powerBefore + " -> " + powerAfter + ")");
    }
}
