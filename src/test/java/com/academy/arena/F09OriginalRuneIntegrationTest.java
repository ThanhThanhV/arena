package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.SigilService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F09 — Ấn Ký / Phù Văn (`UIEquipRune*`, `UIRuneRecast`, `UITipsRunes`, `UIMyHeroRune`):
 * - Đúc Ấn Ký có canonical `originalItemId` (`1401102..1401106`), gắn/gỡ trên tướng gốc (`equippedOriginalHeroInstanceId`).
 * - Đúc Lại (`POST /api/sigils/{id}/reforge`) sinh `pendingReforge` + tăng `reforgePity`, đồng bộ `GET /api/state`.
 * - Lưu Đúc Lại (`POST /api/sigils/{id}/save-reforge`) ghi đè thuộc tính & kỹ năng mới và xóa `pendingReforge`.
 * - Hợp Thành 3→1 (`POST /api/sigils/{id}/synthesize`) nâng phẩm & cập nhật `originalItemId`.
 * - Tinh Luyện Ấn Ký Đỏ/Vàng (`POST /api/original-heroes/loadout/runes/{id}/refine`) cập nhật `refineLevel` trên `GET /api/state`.
 * - Phân Giải Ấn Ký chưa mặc hoàn Mảnh Ấn Ký chuẩn bảng gốc và dọn Guest (`I10`).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F09OriginalRuneIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private SigilRepository sigilRepo;
    @Autowired private SigilService sigilService;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void fullSigilCraftEquipReforgeSaveSynthesizeRefineDecomposeAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Khởi tạo người chơi & nhận tướng hướng dẫn (nâng lên Lv.80, 9★ để mở đủ 2 ô Ấn Ký)
        mockMvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()))
                .andExpect(status().isOk());
        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        OriginalHeroInstance hero = heroRepo.findByPlayerIdOrderByIdAsc(playerId).get(0);
        hero.setLevel(100);
        hero.setStars(6);
        hero.setBreakthrough(4);
        heroRepo.save(hero);

        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGold(5_000_000L);
        p.setGems(5_000L);
        p.setTalentEssence(5_000L);
        p.setSigilShards(100_000L);
        playerRepo.save(p);

        // 2. Đúc Ấn Ký Tím -> kiểm tra originalItemId = 1401104 & refineLevel = 0
        String craftJson = mockMvc.perform(post("/api/sigils/craft")
                        .param("sigilType", "LIFE")
                        .param("grade", "PURPLE")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode crafted = objectMapper.readTree(craftJson).path("sigil");
        long sigilId = crafted.path("id").asLong();
        assertTrue(sigilId > 0);
        assertEquals(1401104, crafted.path("originalItemId").asInt());
        assertEquals(0, crafted.path("refineLevel").asInt());
        assertFalse(crafted.path("canRefine").asBoolean());

        // 3. Gắn Ấn Ký lên tướng gốc ô 0
        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/runes/0/equip")
                        .param("sigilId", String.valueOf(sigilId))
                        .session(session).with(csrf()))
                .andExpect(status().isOk());

        JsonNode stateAfterEquip = findSigilInState(session, sigilId);
        assertNotNull(stateAfterEquip);
        assertEquals(hero.getId(), stateAfterEquip.path("equippedOriginalHeroInstanceId").asLong());
        assertEquals(0, stateAfterEquip.path("equippedSlotIndex").asInt());
        assertEquals(1401104, stateAfterEquip.path("originalItemId").asInt());

        // 4. Đúc Lại Ấn Ký -> trả pendingReforge & reforgePity = 1 ngay lập tức và đồng bộ trên /api/state
        String reforgeJson = mockMvc.perform(post("/api/sigils/" + sigilId + "/reforge")
                        .param("lucky", "false")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode reforged = objectMapper.readTree(reforgeJson).path("sigil");
        assertEquals(1, reforged.path("reforgePity").asInt());
        JsonNode pending = reforged.path("pendingReforge");
        assertFalse(pending.isMissingNode() || pending.isNull());
        String pendingType = pending.path("sigilType").asText();
        String pendingSkill1 = pending.path("skill1Code").asText();
        assertFalse(pendingType.isBlank());
        assertFalse(pendingSkill1.isBlank());

        JsonNode stateAfterReforge = findSigilInState(session, sigilId);
        assertEquals(1, stateAfterReforge.path("reforgePity").asInt());
        assertEquals(pendingType, stateAfterReforge.path("pendingReforge").path("sigilType").asText());

        // 5. Lưu kết quả Đúc Lại -> ghi đè sigilType/skill1Code và xóa pendingReforge
        String saveJson = mockMvc.perform(post("/api/sigils/" + sigilId + "/save-reforge")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode saved = objectMapper.readTree(saveJson).path("sigil");
        assertEquals(pendingType, saved.path("sigilType").asText());
        assertEquals(pendingSkill1, saved.path("skill1Code").asText());
        assertTrue(saved.path("pendingReforge").isMissingNode() || saved.path("pendingReforge").isNull());

        // 6. Cấp thêm 2 phôi Tím cùng loại chưa mặc -> Hợp Thành 3→1 lên phẩm Đỏ (originalItemId = 1401105, canRefine = true)
        SigilType curType = SigilType.valueOf(pendingType);
        sigilService.grantSelectedSigil(playerId, curType, SigilGrade.PURPLE);
        sigilService.grantSelectedSigil(playerId, curType, SigilGrade.PURPLE);

        String synthJson = mockMvc.perform(post("/api/sigils/" + sigilId + "/synthesize")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode synth = objectMapper.readTree(synthJson).path("sigil");
        assertEquals("RED", synth.path("grade").asText());
        assertEquals(1401105, synth.path("originalItemId").asInt());
        assertTrue(synth.path("canRefine").asBoolean());

        // 7. Xem trước Tinh Luyện Ấn Ký Đỏ (refine-preview) -> hiển thị rõ nguyên liệu TAB_RuneRefine + hiệu quả + bù KC
        String previewJson = mockMvc.perform(get("/api/original-heroes/loadout/runes/" + sigilId + "/refine-preview")
                        .session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode preview = objectMapper.readTree(previewJson);
        assertTrue(preview.path("canRefine").asBoolean());
        assertEquals(1, preview.path("nextRefineLevel").asInt());
        assertEquals(200L, preview.path("fallbackGemCost").asLong());
        assertFalse(preview.path("costs").isEmpty(), "refine-preview must list TAB_RuneRefine required materials");
        assertTrue(preview.path("nextBonusDesc").asText().contains("Tinh luyện +1"));

        // 7b. Đúc lại có Khóa thuộc tính cơ bản + Kỹ năng 1 (2 dòng khóa = 2.000 KC) -> giữ nguyên thuộc tính & kỹ năng 1
        String beforeLockType = synth.path("sigilType").asText();
        String beforeLockS1 = synth.path("skill1Code").asText();
        int beforeLockS1Grade = synth.path("skill1Grade").asInt();
        long gemsBeforeLock = playerRepo.findById(playerId).orElseThrow().getGems();
        String lockReforgeJson = mockMvc.perform(post("/api/sigils/" + sigilId + "/reforge")
                        .param("lucky", "false")
                        .param("lockBase", "true")
                        .param("lockSkill1", "true")
                        .param("lockSkill2", "false")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode lockPending = objectMapper.readTree(lockReforgeJson).path("sigil").path("pendingReforge");
        assertEquals(beforeLockType, lockPending.path("sigilType").asText(), "lockBase must preserve sigilType");
        assertEquals(beforeLockS1, lockPending.path("skill1Code").asText(), "lockSkill1 must preserve skill1Code");
        assertEquals(beforeLockS1Grade, lockPending.path("skill1Grade").asInt(), "lockSkill1 must preserve skill1Grade");
        assertEquals(gemsBeforeLock - 2_000L, playerRepo.findById(playerId).orElseThrow().getGems(),
                "2 locked lines must deduct exactly 2,000 gems (1,000 KC/line)");

        // Chặn khóa toàn bộ 3 dòng (base + skill1 + skill2) -> 409 Conflict
        mockMvc.perform(post("/api/sigils/" + sigilId + "/reforge")
                        .param("lockBase", "true")
                        .param("lockSkill1", "true")
                        .param("lockSkill2", "true")
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 7c. Tinh Luyện Ấn Ký Đỏ (+1) -> refineLevel = 1 trên cả response & GET /api/state
        mockMvc.perform(post("/api/original-heroes/loadout/runes/" + sigilId + "/refine")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());
        JsonNode stateAfterRefine = findSigilInState(session, sigilId);
        assertEquals(1, stateAfterRefine.path("refineLevel").asInt());
        assertTrue(stateAfterRefine.path("canRefine").asBoolean());

        // 8. Chặn Phân Giải khi đang mặc (409), gỡ khỏi tướng gốc rồi Phân Giải (+50.000 Mảnh Ấn Ký)
        mockMvc.perform(post("/api/sigils/" + sigilId + "/decompose")
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());

        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/runes/0/unequip")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());

        long shardsBefore = playerRepo.findById(playerId).orElseThrow().getSigilShards();
        mockMvc.perform(post("/api/sigils/" + sigilId + "/decompose")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());
        long shardsAfter = playerRepo.findById(playerId).orElseThrow().getSigilShards();
        assertEquals(shardsBefore + 50_000L, shardsAfter);

        // 9. Xác nhận dọn Guest (I10) xóa sạch sigils
        sigilService.grantSelectedSigil(playerId, SigilType.ATTACK, SigilGrade.BLUE);
        assertFalse(sigilRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(sigilRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
    }

    private JsonNode findSigilInState(MockHttpSession session, long sigilId) throws Exception {
        String json = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        for (JsonNode n : objectMapper.readTree(json).path("sigils")) {
            if (n.path("id").asLong() == sigilId) {
                return n;
            }
        }
        return null;
    }
}
