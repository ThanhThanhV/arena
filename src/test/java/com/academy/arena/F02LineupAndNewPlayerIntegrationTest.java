package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.service.PlayerBootstrapService;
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

/**
 * F02 — Đội hình gốc + tân thủ 100% tướng gốc (I2, I3, I4, I10, I13):
 * - Nick mới 0 tướng prototype; đội trống trả lỗi "Chưa bày trận" ở mọi chế độ đánh.
 * - Triệu hồi hướng dẫn 12516 (Angewomon) tự xếp vào slot 2 của đội Ra Trận (loại 1) và đánh ải 1 ngay.
 * - Lưu đội hình theo loại (lineup_pb.LINEUPTYPE) không đè loại 1; gỡ tướng xóa trên mọi loại; dọn Guest xóa sạch.
 */
@SpringBootTest
@AutoConfigureMockMvc
class F02LineupAndNewPlayerIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private HeroInstanceRepository prototypeHeroRepo;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private FormationSlotRepository formationSlotRepo;
    @Autowired private OriginalModeLineupRepository modeLineupRepo;
    @Autowired private OriginalPveStateRepository pveStateRepo;
    @Autowired private OriginalHeroFormationService formationService;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private GuestCleanupService guestCleanupService;

    private long sessionPlayerId(MockHttpSession session) {
        Object id = session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR);
        assertNotNull(id, "Guest session must bind a player ID");
        return ((Number) id).longValue();
    }

    @Test
    void newPlayerHasZeroPrototypeHeroesAndEmptyFormationIsRejectedAcrossModes() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Chạm API trạng thái để khởi tạo Guest mới (chưa gọi /collection nên chưa nhận tướng hướng dẫn)
        mockMvc.perform(get("/api/original/chapter").session(session))
                .andExpect(status().isOk());

        long playerId = sessionPlayerId(session);
        assertTrue(prototypeHeroRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty(),
                "Tài khoản mới tuyệt đối không được tạo tướng prototype trong hero_instances.");
        assertTrue(originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty(),
                "Chưa triệu hồi hướng dẫn thì chưa có tướng gốc.");

        // Mọi chế độ đánh gốc khi đội hình trống phải từ chối với "Chưa bày trận" (HTTP 400)
        String[] battleEndpoints = {
                "/api/original/chapter/challenge/1",
                "/api/original/tower/challenge",
                "/api/original/instances/1/challenge/1",
                "/api/original/boss/challenge"
        };
        for (String endpoint : battleEndpoints) {
            String body = mockMvc.perform(post(endpoint).session(session).with(csrf()))
                    .andExpect(status().isBadRequest())
                    .andReturn().getResponse().getContentAsString();
            JsonNode err = objectMapper.readTree(body);
            assertTrue(err.path("message").asText().contains("Chưa bày trận"),
                    "Endpoint " + endpoint + " phải báo 'Chưa bày trận', thực tế: " + body);
        }

        // Mở khóa Cung Hades (400 tầng Tháp Vô Tận) để kiểm chứng Cung Hades cũng chặn "Chưa bày trận"
        mockMvc.perform(get("/api/original/tower").session(session)).andExpect(status().isOk());
        var pveState = pveStateRepo.findByPlayerId(playerId).orElseThrow();
        pveState.setTowerFloor(400);
        pveStateRepo.save(pveState);
        String purBody = mockMvc.perform(post("/api/original/purgatory/challenge/1").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andReturn().getResponse().getContentAsString();
        assertTrue(objectMapper.readTree(purBody).path("message").asText().contains("Chưa bày trận"),
                "Cung Hades phải báo 'Chưa bày trận', thực tế: " + purBody);
    }

    @Test
    void tutorialFirstSummonAutoDeploysAngewomonAndClearsStageOne() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Triệu hồi hướng dẫn -> nhận 12516 Angewomon và tự xếp vào ô giữa (slot 2) của đội Ra Trận (loại 1)
        String rewardBody = mockMvc.perform(post("/api/original-heroes/tutorial-first-summon")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode reward = objectMapper.readTree(rewardBody);
        assertEquals(12516L, reward.path("originalHeroId").asLong());
        long instanceId = reward.path("instanceId").asLong();

        long playerId = sessionPlayerId(session);
        assertTrue(prototypeHeroRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty(),
                "Không có tướng prototype nào được tạo.");
        var persistedSlots = formationSlotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
        assertTrue(persistedSlots.stream().anyMatch(s -> s.getSlotIndex() == 2
                        && Long.valueOf(instanceId).equals(s.getOriginalHeroInstanceId())),
                "Tướng hướng dẫn 12516 phải được tự lưu ngay vào ô giữa (slot 2) của đội Ra Trận.");

        // 2. Đánh ngay ải 1 (không cần mở UILine trước) -> Angewomon vào trận thật
        String fightBody = mockMvc.perform(post("/api/original/chapter/challenge/1")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode fight = objectMapper.readTree(fightBody);
        JsonNode units = fight.path("battle").path("initialUnits");
        assertTrue(units.isArray() && units.size() > 0);
        boolean hasAngewomon = false;
        for (JsonNode u : units) {
            if (u.path("playerSide").asBoolean() && "ORIGINAL_12516".equals(u.path("templateCode").asText())) {
                hasAngewomon = true;
            }
        }
        assertTrue(hasAngewomon, "Trận ải 1 phải sử dụng tướng gốc Angewomon (ORIGINAL_12516).");
    }

    @Test
    void modeLineupsStayIsolatedFromMainLineupAndRespectUnloadAndGuestCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Nhận tướng hướng dẫn 12516 (tự vào slot 2 của loại 1)
        JsonNode reward = objectMapper.readTree(mockMvc.perform(post("/api/original-heroes/tutorial-first-summon")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        long hero1Id = reward.path("instanceId").asLong();
        long playerId = sessionPlayerId(session);

        // Thêm 1 tướng gốc thứ 2 để đặt riêng vào đội Phòng Thủ Đấu Trường (lineupType = 6)
        OriginalHeroInstance second = new OriginalHeroInstance();
        second.setPlayerId(playerId);
        second.setOriginalHeroId(41514L);
        second.setLevel(10);
        second.setStars(5);
        second.setBreakthrough(0);
        second.setShards(0);
        long hero2Id = originalHeroRepo.save(second).getId();

        // Lưu đội Phòng Thủ Đấu Trường (loại 6 = RANKDEF) chỉ có hero2 ở slot 0
        String saveDefPayload = """
                {
                  "pattern": "APK_RING_WIND",
                  "slots": [
                    { "slotIndex": 0, "originalHeroInstanceId": %d }
                  ]
                }
                """.formatted(hero2Id);
        JsonNode savedDef = objectMapper.readTree(mockMvc.perform(put("/api/original-heroes/formation/types/" + OriginalLineupType.RANKDEF.getCode())
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(saveDefPayload))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertEquals(OriginalLineupType.RANKDEF.getCode(), savedDef.path("lineupType").asInt());
        assertTrue(savedDef.path("customized").asBoolean());
        assertEquals(hero2Id, savedDef.path("slots").get(0).path("originalHeroInstanceId").asLong());

        // Đội Ra Trận (loại 1) KHÔNG bị ghi đè: vẫn là hero1 ở slot 2
        JsonNode mainLineup = objectMapper.readTree(mockMvc.perform(get("/api/original-heroes/formation").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertEquals(OriginalLineupType.LEVEL.getCode(), mainLineup.path("lineupType").asInt());
        assertEquals(hero1Id, mainLineup.path("slots").get(2).path("originalHeroInstanceId").asLong());
        assertTrue(mainLineup.path("slots").get(0).path("originalHeroInstanceId").isNull());

        // GET /all trả về cả loại 1 và loại 6
        JsonNode allLineups = objectMapper.readTree(mockMvc.perform(get("/api/original-heroes/formation/all").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
        assertEquals(2, allLineups.size());

        // CombatTeamBuilderService.buildModeFormationTeam dựng đúng đội theo từng loại
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        var defTeam = teamBuilder.buildModeFormationTeam(profile, OriginalLineupType.RANKDEF.getCode());
        assertEquals(1, defTeam.units().size());
        assertEquals("ORIGINAL_41514", defTeam.units().getFirst().getTemplate().code());

        var towerTeamFallback = teamBuilder.buildModeFormationTeam(profile, OriginalLineupType.TOWER.getCode());
        assertEquals(1, towerTeamFallback.units().size());
        assertEquals("ORIGINAL_12516", towerTeamFallback.units().getFirst().getTemplate().code());

        // I13: unloadHeroFromAllLineups phải gỡ hero2 khỏi đội Phòng Thủ Đấu Trường (loại 6)
        formationService.unloadHeroFromAllLineups(playerId, hero2Id);
        var modeRow = modeLineupRepo.findByPlayerIdAndLineupType(playerId, OriginalLineupType.RANKDEF.getCode()).orElseThrow();
        assertFalse(modeRow.hasAnyHero(), "Sau khi gỡ tướng, đội chế độ không còn tham chiếu tới instance đã gỡ.");

        // I10: GuestCleanupService phải xóa sạch original_mode_lineups
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId).isEmpty());
    }
}
