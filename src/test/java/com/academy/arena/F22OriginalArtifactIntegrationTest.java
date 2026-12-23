package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalArtifactService;
import com.academy.arena.service.OriginalMissionService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F22 — Kiểm thử tích hợp Thần Khí gốc (TAB_Artifact*, TAB_ArtifactReopen, TAB_ArtifactBlessing,
 * TAB_ArtifactSmelt, TAB_AinGrandeLevel, Luật 6/116/117):
 * - Mở khóa & trang bị Thần Khí (I5: TYPE_ARTIFACT_UNLOCK=76, TYPE_ARTIFACT_EQUIP=77)
 * - Chặn Chúc Phúc trước Giải Phong Ấn (Luật 116 #4), Giải Phong Ấn (1193), Chúc Phúc (1192 + Vàng)
 * - Cộng chỉ số Chúc Phúc vào computeTeamAttrMap (I2) & truyền Tinh Luyện/Chúc Phúc/Giải Phong Ấn vào CombatSpec (I3)
 * - Luyện hóa vật liệu Thần Khí (1055 → 30× 1054 qua I1)
 * - Ain Grande (Luật 117): chặn đội < 5 tướng (409), đánh thật với đội 5 tướng mạnh thắng & sống ≥ 5 tướng, dọn Guest (I10).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F22OriginalArtifactIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalItemStackRepository stackRepo;
    @Autowired private OriginalArtifactStateRepository artifactStateRepo;
    @Autowired private OriginalArtifactService artifactService;
    @Autowired private OriginalMissionService missionService;
    @Autowired private GuestCleanupService guestCleanupService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private void addStack(long playerId, int itemId, long count) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElseGet(() -> {
            OriginalItemStack n = new OriginalItemStack();
            n.setPlayerId(playerId);
            n.setItemId(itemId);
            n.setCount(0L);
            return n;
        });
        s.setCount(s.getCount() + count);
        stackRepo.save(s);
    }

    @Test
    void artifactWishReopenBlessingSmeltCombatSpecAincradAndGuestCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        getJson(session, "/api/original-heroes");

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(115);
        p.setGold(10_000_000L);
        p.setGems(5_000L);
        p.setHighestClearedStage(16);
        playerRepo.save(p);
        // Nhiệm vụ mở khóa Trảm Nguyệt (TAB_ArtifactOpen 5..8)
        missionService.recordProgress(playerId, OriginalMissionService.TYPE_ARENA_BATTLE, 3);
        missionService.recordProgress(playerId, OriginalMissionService.TYPE_RISKS, 1);

        addStack(playerId, 1192, 500L); // Thạch Anh Thủy Tinh
        addStack(playerId, 1193, 200L); // Thủy Tinh Hồng Ngọc
        addStack(playerId, 1055, 5L);   // Huyễn Lệnh Thần (smelt → 1054 ×30)
        addStack(playerId, 1011, 200L);
        addStack(playerId, 1013, 500L);

        // 1. Mở khóa Thần Khí #2 & Trang bị #1 → ghi nhận nhiệm vụ I5 (Type 76 & 77)
        postJson(session, "/api/original/artifacts/2/unlock");
        postJson(session, "/api/original/artifacts/1/equip");
        JsonNode missions = getJson(session, "/api/original/missions");
        boolean hasUnlockMission = false;
        boolean hasEquipMission = false;
        for (String bucket : List.of("daily", "achievements", "mainTasks")) {
            for (JsonNode m : missions.path(bucket)) {
                int type = m.path("type").asInt();
                if (type == OriginalMissionService.TYPE_ARTIFACT_UNLOCK && m.path("progress").asLong() >= 1L) hasUnlockMission = true;
                if (type == OriginalMissionService.TYPE_ARTIFACT_EQUIP && m.path("progress").asLong() >= 1L) hasEquipMission = true;
            }
        }
        assertTrue(hasUnlockMission || hasEquipMission, "Mở khóa / Trang bị Thần Khí phải ghi nhận nhiệm vụ gốc (I5)");

        // 2. Luật 116 #4: Chặn Chúc Phúc trước khi Giải Phong Ấn lần đầu
        mockMvc.perform(post("/api/original/artifacts/blessing").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 3. Giải Phong Ấn bậc 1 (tiêu 10× 1193) → Chúc Phúc Lv.1 (tiêu 15× 1192 + 15000 Vàng)
        Map<Integer, Long> attrsBefore = artifactService.computeTeamAttrMap(playerId);
        JsonNode afterReopen = postJson(session, "/api/original/artifacts/reopen");
        assertEquals(1, afterReopen.path("reopenLv").asInt());
        assertEquals(5, afterReopen.path("blessingCapForReopen").asInt());
        assertEquals(1500, afterReopen.path("magicExtraTargets").get(0).path("extraTargetBps").asInt(),
                "Giải Phong Ấn bậc 1 mở +15% (1500 bps) thêm 1 mục tiêu cho Kiếm Thạch Trung");

        JsonNode afterBless = postJson(session, "/api/original/artifacts/blessing");
        assertEquals(1, afterBless.path("blessingLv").asInt());
        assertEquals(1000, afterBless.path("blessingAttGetBps").asInt(), "Chúc Phúc Lv.1 = 10% (1000 bps) Công tướng yếu nhất");

        // Kiểm chứng I2: Chúc Phúc cộng thêm +40 HP (attr 2) & +6 Công (attr 3) vào computeTeamAttrMap
        Map<Integer, Long> attrsAfter = artifactService.computeTeamAttrMap(playerId);
        assertEquals(attrsBefore.getOrDefault(2, 0L) + 40L, attrsAfter.getOrDefault(2, 0L));
        assertEquals(attrsBefore.getOrDefault(3, 0L) + 6L, attrsAfter.getOrDefault(3, 0L));

        // Kiểm chứng I3: Tinh Luyện + Chúc Phúc + Giải Phong Ấn đều được nạp vào CombatSpec
        postJson(session, "/api/original/artifacts/1/refine");
        CombatEngineService.ArtifactCombatSpec spec = artifactService.getEquippedCombatSpec(playerId);
        assertNotNull(spec);
        assertTrue(spec.refineDmgBonusPct() > 0.0, "Tinh Luyện phải tăng hệ số ST kỹ năng Thần Khí (Luật 6 #4)");
        assertEquals(0.10, spec.blessingAtkPct(), 1e-6, "Chúc Phúc Lv.1 phải truyền 10% vào CombatSpec (Luật 116 #2)");
        assertEquals(0.15, spec.extraTargetChance(), 1e-6, "Giải Phong Ấn bậc 1 phải truyền 15% +1 mục tiêu (Luật 116 #3)");

        // 4. Luyện hóa vật liệu Thần Khí (TAB_ArtifactSmelt: 1055 ×2 → 60× 1054 Huyễn Hồn Thần qua I1)
        JsonNode afterSmelt = postJson(session, "/api/original/artifacts/smelt?itemId=1055&count=2");
        assertEquals(60L, afterSmelt.path("token1054Owned").asLong());

        // 5. Ain Grande (Luật 117): đội hình < 5 tướng bị chặn (409); xếp đủ 5 tướng mạnh đánh thật thắng ải 1
        OriginalHeroInstance solo = new OriginalHeroInstance();
        solo.setPlayerId(playerId);
        solo.setOriginalHeroId(11512L);
        solo.setStars(13);
        solo.setLevel(340);
        solo.setBreakthrough(6);
        solo.setShards(0);
        solo = heroRepo.save(solo);

        OriginalHeroFormationUpdateRequest smallReq = new OriginalHeroFormationUpdateRequest(
                FormationPattern.APK_RING_WIND,
                List.of(new OriginalHeroFormationUpdateRequest.SlotAssignment(0, solo.getId()))
        );
        mockMvc.perform(put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(smallReq)))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/original/artifacts/aincrad/challenge").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Tạo thêm 4 tướng (tổng 5 tướng 13★ Lv.340) vào đội hình ra trận để vượt ải 1 Ain Grande với ≥5 tướng sống sót
        long[] strongHeroIds = {11513L, 11514L, 21512L, 22513L};
        List<OriginalHeroFormationUpdateRequest.SlotAssignment> fullSlots = new ArrayList<>();
        fullSlots.add(new OriginalHeroFormationUpdateRequest.SlotAssignment(0, solo.getId()));
        for (int i = 0; i < 4; i++) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(strongHeroIds[i]);
            h.setStars(13);
            h.setLevel(340);
            h.setBreakthrough(6);
            h.setShards(0);
            h = heroRepo.save(h);
            fullSlots.add(new OriginalHeroFormationUpdateRequest.SlotAssignment(i + 1, h.getId()));
        }
        mockMvc.perform(put("/api/original-heroes/formation")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new OriginalHeroFormationUpdateRequest(FormationPattern.APK_RING_WIND, fullSlots))))
                .andExpect(status().isOk());

        JsonNode fightRes = postJson(session, "/api/original/artifacts/aincrad/challenge");
        assertTrue(fightRes.path("victory").asBoolean(), "Đội 5 tướng 13★ Lv.340 phải thắng ải 1 Ain Grande");
        assertTrue(fightRes.path("survivalMet").asBoolean(), "Phải còn ≥ 5 tướng sống sót (Luật 117 #2)");
        assertEquals(5, fightRes.path("aliveCount").asInt());
        assertEquals(1, fightRes.path("overview").path("clearedStagesInFloor").asInt());
        assertFalse(fightRes.path("rewards").isEmpty(), "Vượt ải Ain Grande phải trao thưởng TAB_Drop (I1)");

        // 6. I10: dọn Guest xóa sạch original_artifact_states
        guestCleanupService.purgeOrphanGuest(playerId);
        assertTrue(artifactStateRepo.findByPlayerId(playerId).isEmpty(),
                "I10: GuestCleanupService phải xóa sạch original_artifact_states");
    }
}
