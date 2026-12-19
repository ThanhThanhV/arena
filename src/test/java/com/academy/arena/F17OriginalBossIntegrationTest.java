package com.academy.arena;

import com.academy.arena.domain.entity.OriginalBossState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalMailMessage;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.repository.OriginalBossStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalBossService;
import com.academy.arena.util.GameTime;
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

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * F17 — Săn Boss (Tấn Công Thứ Nguyên / TAB_BossLevel / TAB_BossLevelReward / TAB_Shop[23] / TAB_Mail[26]):
 * kiểm chứng trọn bộ tích hợp I1, I3, I4 (DIMAENSIONAL=10), I7, I9 (Shop #23 / 8037), I10, I11 (BXH BOSS), I12, I14.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f17_boss_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F17OriginalBossIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private OriginalBossStateRepository bossStateRepo;
    @Autowired private OriginalModeLineupRepository modeLineupRepo;
    @Autowired private OriginalMailMessageRepository mailRepo;
    @Autowired private OriginalItemStackRepository itemStackRepo;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void f17BossLineupRankReplayMailRolloverShop23AndGuestCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Bootstrap player & ensure 2 canonical heroes
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();
        List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        while (owned.size() < 2) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(60);
            h.setStars(5);
            h.setBreakthrough(3);
            originalHeroRepo.save(h);
            owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(playerId);
        }
        Long heroA = owned.get(0).getId();
        Long heroB = owned.get(1).getId();

        // Set main Campaign formation (LEVEL = 1) to heroA only
        putJson(session, "/api/original-heroes/formation", Map.of(
                "pattern", FormationPattern.APK_RING_WIND.name(),
                "slots", List.of(Map.of("slotIndex", 0, "originalHeroInstanceId", heroA))
        ));

        // 2. I4 — Save dedicated Boss formation (DIMAENSIONAL = 10) with heroB on APK_LINH_DU without touching LEVEL=1
        putJson(session, "/api/original-heroes/formation/types/" + OriginalLineupType.DIMAENSIONAL.getCode(), Map.of(
                "pattern", FormationPattern.APK_LINH_DU.name(),
                "slots", List.of(Map.of("slotIndex", 0, "originalHeroInstanceId", heroB))
        ));
        JsonNode mainForm = getJson(session, "/api/original-heroes/formation");
        assertEquals(FormationPattern.APK_RING_WIND.name(), mainForm.path("pattern").asText());
        assertEquals(heroA.longValue(), mainForm.path("slots").get(0).path("originalHeroInstanceId").asLong());

        // 3. I1 + I3 + I14 — Challenge Boss -> runs real Kurumi battle, grants 8037 + Gold, records BOSS replay video
        JsonNode fight = postJson(session, "/api/original/boss/challenge", null);
        assertEquals(1, fight.path("overview").path("attemptsLeft").asInt());
        assertTrue(fight.path("award").size() >= 2);
        long dealt = fight.path("damageDealt").asLong();
        assertTrue(dealt >= 0L);

        JsonNode bossVideosFeed = getJson(session, "/api/original/videos?tab=BOSS");
        JsonNode bossVideos = bossVideosFeed.path("videos");
        assertTrue(bossVideos.isArray() && bossVideos.size() >= 1, "I14: trận Boss phải ghi vào danh sách Video BOSS");
        long videoId = bossVideos.get(0).path("id").asLong(0);
        assertTrue(videoId > 0);
        JsonNode replay = getJson(session, "/api/original/videos/" + videoId + "/replay");
        assertTrue(replay.path("report").path("events").isArray());

        // 4. I11 — Boss damage leaderboard via both /api/original/boss/rank and /api/ranks/BOSS
        JsonNode bossRank1 = getJson(session, "/api/original/boss/rank");
        JsonNode bossRank2 = getJson(session, "/api/ranks/BOSS");
        assertEquals("BOSS", bossRank1.path("type").asText());
        assertEquals("BOSS", bossRank2.path("type").asText());
        assertTrue(bossRank1.path("myRank").asInt() >= 1);
        assertFalse(bossRank1.path("entries").isEmpty());

        // 5. I7 + I12 — Daily rollover mails TAB_Mail[26] (Tổng kết Tấn Công Thứ Nguyên), resets daily counters, keeps bestDamage
        OriginalBossState st = bossStateRepo.findByPlayerId(playerId).orElseThrow();
        st.setResetDate(GameTime.today().minusDays(1));
        st.setDailyDamage(88_000L);
        st.setBestDamage(88_000L);
        st.setAttemptsLeft(0);
        st.setBuyUsed(2);
        st.setClaimedMilestones("2000,5000");
        bossStateRepo.save(st);

        JsonNode afterReset = getJson(session, "/api/original/boss");
        assertEquals(2, afterReset.path("attemptsLeft").asInt(), "I7: qua 0h phải khôi phục 2 lượt miễn phí");
        assertEquals(0, afterReset.path("buyUsed").asInt(), "I7: qua 0h phải reset lượt mua");
        assertEquals(0L, afterReset.path("dailyDamage").asLong(), "I7: qua 0h phải reset sát thương ngày");
        assertEquals(88_000L, afterReset.path("bestDamage").asLong(), "I7: phải giữ nguyên kỷ lục bestDamage");
        assertFalse(afterReset.path("milestones").get(0).path("claimed").asBoolean());

        List<OriginalMailMessage> mails = mailRepo.findByPlayerIdAndDeletedFalseOrderByCreatedAtDescIdDesc(playerId);
        assertTrue(mails.stream().anyMatch(m -> m.getConfigId() == OriginalBossService.MAIL_BOSS_DAILY_RANK),
                "I12: qua ngày mới có đánh Boss phải gửi Thư tổng kết TAB_Mail[26]");
        JsonNode mailbox = getJson(session, "/api/original/mail");
        boolean foundBossMail = false;
        for (JsonNode m : mailbox.path("mails")) {
            if (m.path("configId").asInt() == OriginalBossService.MAIL_BOSS_DAILY_RANK) {
                foundBossMail = true;
                assertTrue(m.path("attachments").size() >= 1);
            }
        }
        assertTrue(foundBossMail);

        // 6. I9 — Tiệm Tấn Công Thứ Nguyên (Shop #23) uses currency 8037 (Điểm Tấn Công)
        final int bossPointItemId = 8037;
        OriginalItemStack pts = itemStackRepo.findByPlayerIdAndItemId(playerId, bossPointItemId)
                .orElseGet(() -> {
                    OriginalItemStack s = new OriginalItemStack();
                    s.setPlayerId(playerId);
                    s.setItemId(bossPointItemId);
                    s.setCount(0L);
                    return s;
                });
        pts.setCount(pts.getCount() + 100_000L);
        itemStackRepo.save(pts);

        JsonNode shop23 = getJson(session, "/api/original/shop/23");
        assertEquals(7, shop23.path("goods").size(), "Shop #23 phải có đủ 7 mặt hàng chuẩn TAB_Goods");
        int goodsId = shop23.path("goods").get(0).path("goodsId").asInt();
        long beforeBuy = itemStackRepo.findByPlayerIdAndItemId(playerId, bossPointItemId).orElseThrow().getCount();
        postJson(session, "/api/original/shop/23/buy/" + goodsId + "?count=1", null);
        long afterBuy = itemStackRepo.findByPlayerIdAndItemId(playerId, bossPointItemId).orElseThrow().getCount();
        assertTrue(afterBuy < beforeBuy, "I9: mua vật phẩm Shop #23 phải trừ Điểm Tấn Công 8037");

        // 7. I10 — Guest cleanup purges OriginalBossState & OriginalModeLineup
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(bossStateRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(modeLineupRepo.findByPlayerIdOrderByLineupTypeAsc(playerId).isEmpty());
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

    private JsonNode putJson(MockHttpSession session, String url, Object body) throws Exception {
        MvcResult r = mockMvc.perform(put(url).session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(mapper.writeValueAsString(body)))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
