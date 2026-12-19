package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.domain.enums.SigilType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalHeroLoadoutService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.StatCalculatorService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F10 — Thiên Phú (`UIMyHero` Panel_gift, `UIMyHeroGift`, `UIMyHeroSkillUp`, `UIMyHeroSkill`, `TAB_LearnSkill`, Luật 40 & 45):
 * - I1: Phát chip Thiên Phú gốc (`ItemType 9001`, `1000901..1000949`) qua `OriginalRewardService`, đồng bộ `originalChipId` trên `GET /api/state`.
 * - Lĩnh hội (`HERO_LEARN_SKILL` / `equip`), chống trùng loại trên cùng tướng, kiểm tra sao mở ô `TAB_Hero.u_Talent`.
 * - Thăng cấp (`HERO_LEARN_UP` / `upgrade`) chuẩn `TAB_LearnSkill.u_NeedItem`: Lv.1→2 (3 chip + 10K Mảnh 8028), Lv.2→3 (5 chip + 20K Mảnh 8028), Lv.3→4 (10 chip + 100 Đá Tinh Luyện 1057).
 * - I2 & I3 & Luật 40/45: Cộng chỉ số thật cho tướng gốc, gộp kỹ năng Thiên Phú + Ấn Ký cùng loại chỉ lấy bậc cao nhất và truyền vào `CombatUnit`.
 * - Quên kỹ năng (`HERO_LEARN_FORGET` / `forget`): tiêu hao 50 KC và hoàn trả vật liệu dưỡng `TAB_LearnSkill.u_Forget` qua `OriginalRewardService` (`I1`).
 * - I13 & I10: Tự gỡ khi tiêu hao tướng (`unequipEverythingFromHero`) và dọn sạch Guest (`purgeOrphanGuest`).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F10OriginalTalentIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private SigilRepository sigilRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private OriginalHeroLoadoutService loadoutService;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void fullTalentLearnUpgradeCombatMergeForgetUnequipAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Tạo tài khoản Khách + tướng hướng dẫn 12516 (Lv.100, 6★, bậc 4 -> mở ô Thiên Phú 1 & 2, khóa ô 3 cần 9★)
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
        profile.setSigilShards(100_000L);
        profile = playerRepo.save(profile);
        rewardService.syncSigilShardsStack(playerId, 100_000L);

        // 2. I1: Cấp 20 chip Thiên Phú gốc (1000901 = SWIFT_WIND / Nhanh Nhẹn) + 150 Đá Tinh Luyện (1057) qua OriginalRewardService
        TalentCode code = TalentCode.SWIFT_WIND;
        int chipId = code.getOriginalChipId();
        assertTrue(chipId >= 1000901 && chipId <= 1000949);
        profile = playerRepo.findById(playerId).orElseThrow();
        var granted = rewardService.grant(profile, List.of(
                new ItemStack(chipId, 20L),
                new ItemStack(1057, 150L)
        ));
        List<Long> chipInstanceIds = granted.items().stream()
                .filter(g -> "talent".equals(g.target()))
                .map(OriginalRewardService.GrantedItem::instanceId)
                .toList();
        assertEquals(20, chipInstanceIds.size());

        // Kiểm tra /api/state trả đúng originalChipId trên TalentItemDto
        String stateJson = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode foundInState = null;
        for (JsonNode n : objectMapper.readTree(stateJson).path("talentItems")) {
            if (n.path("id").asLong() == chipInstanceIds.get(0)) {
                foundInState = n;
                break;
            }
        }
        assertNotNull(foundInState);
        assertEquals(chipId, foundInState.path("originalChipId").asInt());

        // 3. Lĩnh hội vào ô 0 -> kiểm tra chỉ số tăng (I2), chống trùng loại ở ô 1 (409)
        long powerBefore = fetchCombatPower(session, hero.getId());
        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(chipInstanceIds.get(0)))
                        .session(session).with(csrf()))
                .andExpect(status().isOk());

        long powerAfterLv1 = fetchCombatPower(session, hero.getId());
        assertTrue(powerAfterLv1 > powerBefore, "Gắn Thiên Phú phải tăng lực chiến tướng gốc");

        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/1/equip")
                        .param("talentItemId", String.valueOf(chipInstanceIds.get(1)))
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 4. Thăng cấp HERO_LEARN_UP chuẩn TAB_LearnSkill: Lv.1→2 (3 chip + 10K 8028), Lv.2→3 (5 chip + 20K 8028), Lv.3→4 (10 chip + 100 Đá 1057)
        long shardsBefore = playerRepo.findById(playerId).orElseThrow().getSigilShards();
        String up2 = mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/upgrade")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertEquals(2, objectMapper.readTree(up2).path("newGrade").asInt());
        assertEquals(shardsBefore - 10_000L, playerRepo.findById(playerId).orElseThrow().getSigilShards());
        assertEquals(shardsBefore - 10_000L, rewardService.stackCount(playerId, 8028));

        String up3 = mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/upgrade")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertEquals(3, objectMapper.readTree(up3).path("newGrade").asInt());
        assertEquals(shardsBefore - 30_000L, playerRepo.findById(playerId).orElseThrow().getSigilShards());

        long stonesBefore = rewardService.stackCount(playerId, 1057);
        String up4 = mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/upgrade")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertEquals(4, objectMapper.readTree(up4).path("newGrade").asInt());
        assertEquals(stonesBefore - 100L, rewardService.stackCount(playerId, 1057));

        // Đạt Lv.4 (tối đa) -> từ chối nâng tiếp (409)
        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/upgrade")
                        .session(session).with(csrf()))
                .andExpect(status().isConflict());

        long powerAfterLv4 = fetchCombatPower(session, hero.getId());
        assertTrue(powerAfterLv4 > powerAfterLv1, "Thăng cấp Thiên Phú Lv.1→4 phải tăng lực chiến");

        // 5. I3 + Luật 40 mục 5 / Luật 45 mục 2: Gắn thêm Ấn Ký có cùng kỹ năng SWIFT_WIND bậc 2 -> chỉ lấy bậc cao nhất (4) trong chiến đấu
        SigilInstance sigil = new SigilInstance();
        sigil.setPlayerId(playerId);
        sigil.setSigilType(SigilType.SPEED);
        sigil.setGrade(SigilGrade.PURPLE);
        sigil.setSkill1Code(code);
        sigil.setSkill1Grade(2);
        sigil.setEquippedOriginalHeroInstanceId(hero.getId());
        sigil.setEquippedSlotIndex(0);
        sigil = sigilRepo.save(sigil);

        List<TalentItemInstance> wornTalents = talentRepo.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, hero.getId());
        Map<TalentCode, Integer> merged = StatCalculatorService.mergeTalentAndSigilSkills(wornTalents, List.of(sigil));
        assertEquals(4, merged.get(code), "Cùng loại giữa Thiên Phú Lv.4 và Ấn Ký Lv.2 chỉ giữ bậc cao nhất (4)");

        var team = teamBuilder.buildActiveFormationTeam(playerRepo.findById(playerId).orElseThrow());
        assertFalse(team.units().isEmpty());
        assertEquals(4, team.units().get(0).getTalentGrade(code), "CombatUnit phải nhận kỹ năng Thiên Phú bậc 4 trong trận");

        // 6. Quên kỹ năng HERO_LEARN_FORGET: tốn 50 KC, xóa kỹ năng khỏi ô, hoàn trả 84.000 Mảnh Ấn Ký (8028) qua OriginalRewardService
        long gemsBeforeForget = playerRepo.findById(playerId).orElseThrow().getGems();
        long shardsBeforeForget = playerRepo.findById(playerId).orElseThrow().getSigilShards();
        String forgetJson = mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/forget")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode forgetNode = objectMapper.readTree(forgetJson);
        assertEquals(50L, forgetNode.path("costSpent").asLong());
        assertEquals(84_000L, forgetNode.path("refundAmount").asLong());
        assertEquals(gemsBeforeForget - 50L, playerRepo.findById(playerId).orElseThrow().getGems());
        assertEquals(shardsBeforeForget + forgetNode.path("refundAmount").asLong(),
                playerRepo.findById(playerId).orElseThrow().getSigilShards());
        assertEquals(shardsBeforeForget + forgetNode.path("refundAmount").asLong(),
                rewardService.stackCount(playerId, 8028));

        // 7. I13: Gắn lại 1 chip rồi gọi unequipEverythingFromHero -> chip tự trả về túi
        long spareChipId = chipInstanceIds.get(19);
        mockMvc.perform(post("/api/original-heroes/loadout/" + hero.getId() + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(spareChipId))
                        .session(session).with(csrf()))
                .andExpect(status().isOk());
        loadoutService.unequipEverythingFromHero(playerId, hero.getId());
        TalentItemInstance afterStrip = talentRepo.findById(spareChipId).orElseThrow();
        assertNull(afterStrip.getEquippedOriginalHeroInstanceId());
        assertNull(afterStrip.getEquippedSlotIndex());

        // 8. I10: Dọn Guest xóa sạch toàn bộ TalentItemInstance
        assertFalse(talentRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(talentRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty());
    }

    private long fetchCombatPower(MockHttpSession session, long heroInstanceId) throws Exception {
        String json = mockMvc.perform(get("/api/original-hero-progression/instances/" + heroInstanceId)
                        .session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(json).path("computedStats").path("combatPower").asLong();
    }
}
