package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ConvertRuleDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.OriginalHeroBackOffService;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * F19 — Nghiên Cứu + Xuyên Không (UIResearch / UIBackOff):
 * kiểm chứng trọn bộ I1, I5 (TYPE_DISMANTLE_HERO), I13 (khóa, gỡ đội hình/Cộng Hưởng/Thiên Phú 11★+),
 * chống lợi dụng hoàn trả từ cấp Cộng Hưởng và đầy đủ TAB_Return / TAB_Exchange 7★–23★.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f19_research_backoff_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F19OriginalResearchAndBackOffIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeLineupRepository modeLineupRepo;
    @Autowired private ResonanceSlotRepository resonanceRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private OriginalRewardService rewardService;

    @Test
    void tabExchange19To23StarMatchesApk() {
        ConvertRuleDto r18 = OriginalHeroBackOffService.resolveExchangeRule(1, 18);
        assertEquals(13, r18.heroNumber());
        assertEquals(50, r18.costCount());

        ConvertRuleDto r19 = OriginalHeroBackOffService.resolveExchangeRule(1, 19);
        assertEquals(17, r19.heroNumber());
        assertEquals(60, r19.costCount());

        ConvertRuleDto r23 = OriginalHeroBackOffService.resolveExchangeRule(4, 23);
        assertEquals(17, r23.heroNumber());
        assertEquals(60, r23.costCount());
        assertEquals(List.of(4, 5), r23.targetRaces());
    }

    @Test
    void f19DismantleAndBackOffEnforceI1I5I13AndPreventResonanceRefundExploit() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // Keep 1 anchor hero so player always has >= 1 hero
        OriginalHeroInstance anchor = saveHero(playerId, 12516L, 5, 1, 0, false);

        // 1. Nghiên Cứu — Điều Trả: chặn khóa (409), chặn >=7★ (409), và điều trả hàng loạt + I1 + I5
        OriginalHeroInstance lockedHero = saveHero(playerId, 12516L, 5, 1, 0, true);
        OriginalHeroInstance sevenStar = saveHero(playerId, 12516L, 7, 1, 0, false);
        OriginalHeroInstance toDismantle = saveHero(playerId, 12516L, 5, 10, 0, false);

        mockMvc.perform(post("/api/original-hero-progression/instances/batch-dismantle").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of("instanceIds", List.of(lockedHero.getId())))))
                .andExpect(status().isConflict());

        mockMvc.perform(post("/api/original-hero-progression/instances/batch-dismantle").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(Map.of("instanceIds", List.of(sevenStar.getId())))))
                .andExpect(status().isConflict());

        long soulBefore = playerRepo.findById(playerId).orElseThrow().getSoulCoins();
        JsonNode previewDis = postJson(session, "/api/original-hero-progression/instances/batch-dismantle-preview",
                Map.of("instanceIds", List.of(toDismantle.getId())));
        assertEquals(1, previewDis.path("dismantledCount").asInt());
        assertTrue(previewDis.path("refund").path("soulCoinsRefunded").asLong() > 0);

        JsonNode batchDis = postJson(session, "/api/original-hero-progression/instances/batch-dismantle",
                Map.of("instanceIds", List.of(toDismantle.getId())));
        assertEquals(1, batchDis.path("dismantledCount").asInt());
        assertTrue(heroRepo.findById(toDismantle.getId()).isEmpty());
        long soulAfter = playerRepo.findById(playerId).orElseThrow().getSoulCoins();
        assertTrue(soulAfter > soulBefore, "I1: Điều Trả phải hoàn Tình Báo Anh Hùng 8015");
        assertEquals(soulAfter, rewardService.stackCount(playerId, 8015));

        // 2. Xuyên Không Tab 1 (7★): đặt vào ResonanceSlot (base Lv.1 -> boosted Lv.200) + ModeLineup
        //    Kiểm chứng preview & execute KHÔNG hoàn tài nguyên ảo từ cấp Cộng Hưởng và gỡ sạch I13
        sevenStar.setLevel(200);
        sevenStar.setBreakthrough(8);
        heroRepo.save(sevenStar);

        ResonanceSlot rs = new ResonanceSlot();
        rs.setPlayerId(playerId);
        rs.setSlotIndex(0);
        rs.setOriginalHeroInstanceId(sevenStar.getId());
        rs.setSavedBaseLevel(1);
        rs.setSavedBaseBreakthrough(0);
        resonanceRepo.save(rs);

        OriginalModeLineup modeLineup = new OriginalModeLineup();
        modeLineup.setPlayerId(playerId);
        modeLineup.setLineupType(OriginalLineupType.RANKDEF.getCode());
        modeLineup.setFormationPattern(FormationPattern.APK_RING_WIND);
        modeLineup.setSlotInstanceId(0, sevenStar.getId());
        modeLineupRepo.save(modeLineup);

        rewardService.addStack(playerId, OriginalHeroBackOffService.ITEM_RETURN_SCROLL, 30);

        JsonNode retPreview = getJson(session, "/api/original-heroes/backoff/return-preview/" + sevenStar.getId());
        assertEquals(0L, retPreview.path("goldRefunded").asLong(), "Không được tính hoàn Vàng từ cấp Cộng Hưởng");
        assertEquals(0L, retPreview.path("heroExpRefunded").asLong(), "Không được tính hoàn EXP từ cấp Cộng Hưởng");

        JsonNode retExec = postJson(session, "/api/original-heroes/backoff/return/" + sevenStar.getId(), null);
        assertEquals(0L, retExec.path("goldRefunded").asLong());
        assertEquals(0L, retExec.path("heroExpRefunded").asLong());
        assertEquals(2, retExec.path("selfCopiesGranted").asInt());
        assertTrue(heroRepo.findById(sevenStar.getId()).isEmpty());
        assertTrue(resonanceRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, sevenStar.getId()).isEmpty(),
                "I13: Giải Ước phải gỡ khỏi ResonanceSlot");
        assertNull(modeLineupRepo.findByPlayerIdAndLineupType(playerId, OriginalLineupType.RANKDEF.getCode())
                .orElseThrow().getSlotInstanceId(0), "I13: Giải Ước phải gỡ khỏi OriginalModeLineup");

        // 3. Xuyên Không Tab 3 (Giải Ước Cao Cấp 18★ -> 9★): kiểm tra TAB_Return[12] (50 sách 1021, 10 bản thể)
        //    + xóa selectedLiberationShapeId + Luật 31 #3 tự tháo Thiên Phú slot 1 (11★) giữ slot 0 (6★)
        OriginalHeroInstance hero18 = saveHero(playerId, 12516L, 18, 260, 10, false);
        hero18.setLiberationFireMask(15);
        hero18.setSelectedLiberationShapeId(30111);
        heroRepo.save(hero18);

        TalentItemInstance tSlot0 = new TalentItemInstance();
        tSlot0.setPlayerId(playerId);
        tSlot0.setTalentCode(TalentCode.SWIFT_WIND);
        tSlot0.setGrade(2);
        tSlot0.setEquippedOriginalHeroInstanceId(hero18.getId());
        tSlot0.setEquippedSlotIndex(0);
        tSlot0 = talentRepo.save(tSlot0);

        TalentItemInstance tSlot1 = new TalentItemInstance();
        tSlot1.setPlayerId(playerId);
        tSlot1.setTalentCode(TalentCode.DIVINE_BODY);
        tSlot1.setGrade(2);
        tSlot1.setEquippedOriginalHeroInstanceId(hero18.getId());
        tSlot1.setEquippedSlotIndex(1);
        tSlot1 = talentRepo.save(tSlot1);

        rewardService.addStack(playerId, OriginalHeroBackOffService.ITEM_CONTRACT_BOOK, 60);
        JsonNode advPrev = getJson(session, "/api/original-heroes/backoff/return-preview/" + hero18.getId());
        assertTrue(advPrev.path("advancedMode").asBoolean());
        assertEquals(50, advPrev.path("costCount").asInt(), "TAB_Return[12]: 18★ tốn 50 Sách Thần Khế");
        assertEquals(10, advPrev.path("selfCopiesCount").asInt(), "TAB_Return[12]: 18★ hoàn 10 bản thể 5★");

        JsonNode advRes = postJson(session, "/api/original-heroes/backoff/return/" + hero18.getId(), null);
        assertEquals(9, advRes.path("resultStars").asInt());
        assertEquals(205, advRes.path("resultLevel").asInt());

        OriginalHeroInstance after18 = heroRepo.findById(hero18.getId()).orElseThrow();
        assertEquals(9, after18.getStars());
        assertEquals(205, after18.getLevel());
        assertEquals(0, after18.getLiberationFireMask());
        assertNull(after18.getSelectedLiberationShapeId());

        assertEquals(hero18.getId(), talentRepo.findById(tSlot0.getId()).orElseThrow().getEquippedOriginalHeroInstanceId(),
                "Ô Thiên Phú 0 (6★) giữ nguyên khi hạ về 9★");
        assertNull(talentRepo.findById(tSlot1.getId()).orElseThrow().getEquippedOriginalHeroInstanceId(),
                "Luật 31 #3: ô Thiên Phú 1 (11★) phải tự tháo về túi khi hạ về 9★");

        // 4. Xuyên Không Tab 2 (Đổi Khế Ước 10★): phôi 5★ đang ở ResonanceSlot phải gỡ I13 & không hoàn tài nguyên ảo
        OriginalHeroInstance src10 = saveHero(playerId, 12516L, 10, 220, 9, false);
        List<Long> fodder5Ids = new ArrayList<>();
        for (int i = 0; i < 5; i++) {
            OriginalHeroInstance f = saveHero(playerId, 11513L, 5, i == 0 ? 180 : 1, i == 0 ? 7 : 0, false);
            fodder5Ids.add(f.getId());
        }
        ResonanceSlot fodderRs = new ResonanceSlot();
        fodderRs.setPlayerId(playerId);
        fodderRs.setSlotIndex(1);
        fodderRs.setOriginalHeroInstanceId(fodder5Ids.get(0));
        fodderRs.setSavedBaseLevel(1);
        fodderRs.setSavedBaseBreakthrough(0);
        resonanceRepo.save(fodderRs);

        rewardService.addStack(playerId, OriginalHeroBackOffService.ITEM_CONTRACT_BOOK, 20);
        JsonNode convRes = postJson(session, "/api/original-heroes/backoff/convert", Map.of(
                "sourceInstanceId", src10.getId(),
                "costInstanceIds", fodder5Ids
        ));
        assertEquals(10, convRes.path("resultStars").asInt());
        assertEquals(0L, convRes.path("goldRefunded").asLong(), "Phôi 5★ trong ResonanceSlot không được hoàn Vàng ảo");
        assertEquals(0L, convRes.path("heroExpRefunded").asLong(), "Phôi 5★ trong ResonanceSlot không được hoàn EXP ảo");
        assertTrue(resonanceRepo.findByPlayerIdAndOriginalHeroInstanceId(playerId, fodder5Ids.get(0)).isEmpty(),
                "I13: phôi 5★ sau Đổi Khế Ước phải gỡ sạch khỏi ResonanceSlot");
        assertEquals(11513L, heroRepo.findById(src10.getId()).orElseThrow().getOriginalHeroId());
        assertNotNull(anchor.getId());
    }

    private OriginalHeroInstance saveHero(long playerId, long heroId, int stars, int level, int brk, boolean locked) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(brk);
        h.setLocked(locked);
        return heroRepo.save(h);
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
