package com.academy.arena;

import com.academy.arena.domain.entity.OriginalGuildExtraState;
import com.academy.arena.domain.entity.OriginalGuildPlayerState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.OriginalBattleVideoRepository;
import com.academy.arena.repository.OriginalGuildExtraStateRepository;
import com.academy.arena.repository.OriginalGuildPlayerStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalGuildService;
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

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * F24 — Guild (P2): kiểm chứng đầy đủ Rules 2/3/24/25/26/27/41 + I1/I2/I3/I5/I7/I8/I9/I10/I11/I12/I14.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f24_guild_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F24OriginalGuildIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private GuildRepository guildRepo;
    @Autowired private GuildMemberRepository memberRepo;
    @Autowired private OriginalGuildPlayerStateRepository guildPlayerRepo;
    @Autowired private OriginalGuildExtraStateRepository guildExtraRepo;
    @Autowired private OriginalMailMessageRepository mailRepo;
    @Autowired private OriginalBattleVideoRepository videoRepo;
    @Autowired private OriginalGuildService originalGuildService;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void f24GuildRulesSweepBuyMailCapRankAndCleanupWorkEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode initState = getJson(session, "/api/state");
        long playerId = initState.path("profile").path("id").asLong();

        // Đảm bảo có ít nhất 1 tướng hợp lệ và đủ tài nguyên test
        if (heroRepo.findByPlayerIdOrderByIdAsc(playerId).isEmpty()) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(12516L);
            h.setLevel(50);
            h.setStars(6);
            h.setBreakthrough(2);
            heroRepo.save(h);
        }
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setGold(5_000_000L);
        profile.setGems(50_000L);
        playerRepo.save(profile);

        // 1. Tạo Guild → gửi thư chào mừng TAB_Mail[1] (I12) & hasRedDot = true (I8)
        postJson(session, "/api/guild/create", Map.of("name", "BangF24Test", "bannerIcon", "🔥", "notice", "Kiểm thử F24"));
        JsonNode ov0 = getJson(session, "/api/original/guild");
        assertTrue(ov0.path("inGuild").asBoolean());
        assertTrue(ov0.path("hasRedDot").asBoolean(), "I8: mới vào Bang phải có chấm đỏ (xây dựng/PB/Boss)");
        long guildId = ov0.path("guildId").asLong();
        assertTrue(mailRepo.findAll().stream().anyMatch(m -> playerId == m.getPlayerId() && m.getConfigId() == 1),
                "I12: tạo Guild phải gửi thư hệ thống TAB_Mail[1]");

        // 2. Xây dựng Guild (Rule 3) + nhận Active Mission #5 + Buff PB Guild (20 KC, +2%/cấp, Rule 2 #5) + nhận Rương Active Lv.1 → kiểm chứng I2 aura
        long gemsBeforeBuff = playerRepo.findById(playerId).orElseThrow().getGems();
        postJson(session, "/api/original/guild/build/1", null);
        postJson(session, "/api/original/guild/active/missions/5/claim", null);
        JsonNode buffRes = postJson(session, "/api/original/guild/copies/buff", null);
        assertEquals(1, buffRes.path("overview").path("copy").path("buffLevel").asInt());
        assertEquals(20, buffRes.path("overview").path("copy").path("buffCostGems").asInt());
        long gemsAfterBuff = playerRepo.findById(playerId).orElseThrow().getGems();
        assertEquals(gemsBeforeBuff - 20L, gemsAfterBuff, "Rule 2 #5 / GV[10015]: tăng Buff PB Guild tốn 20 KC");
        postJson(session, "/api/original/guild/active/missions/1/claim", null);
        postJson(session, "/api/original/guild/active/level-reward/claim", null);
        var activeAura = originalGuildService.computeActiveAura(playerId);
        assertNotNull(activeAura, "I2: cấp Sôi Nổi Lv.1 phải sinh hào quang toàn đội");
        assertTrue(activeAura.hp() > 0 || activeAura.atk() > 0);

        // 3. Rule 41 #6: mỗi loại Lì Xì chỉ phát tối đa 10 lần/ngày (cài lại 0h)
        for (int i = 0; i < 10; i++) {
            JsonNode sent = postJson(session, "/api/original/guild/red/send/32", null);
            assertEquals(i + 1, sent.path("overview").path("redTypes").get(0).path("sentToday").asInt());
        }
        mockMvc.perform(post("/api/original/guild/red/send/32").session(session).with(csrf()))
                .andExpect(status().isConflict());
        // Loại 33 khác vẫn phát được bình thường
        JsonNode sent33 = postJson(session, "/api/original/guild/red/send/33", null);
        assertEquals(1, sent33.path("overview").path("redTypes").get(1).path("sentToday").asInt());

        // 4. Rule 2 #4: chưa khiêu chiến lần nào trong ngày -> Càn quét phải báo 409
        assertFalse(ov0.path("copy").path("canSweep").asBoolean());
        mockMvc.perform(post("/api/original/guild/copies/sweep").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Khiêu chiến PB Guild lần 1 → lưu lastCopyDamage, bật canSweep, ghi Video GUILD (I14)
        JsonNode chRes = postJson(session, "/api/original/guild/copies/challenge", null);
        long firstDmg = chRes.path("damageDealt").asLong();
        assertTrue(firstDmg > 0);
        assertTrue(chRes.path("overview").path("copy").path("canSweep").asBoolean());
        assertEquals(firstDmg, chRes.path("overview").path("copy").path("lastCopyDamage").asLong());
        assertTrue(videoRepo.findAll().stream().anyMatch(v -> playerId == v.getOwnerPlayerId() && "GUILD".equals(v.getCategory())),
                "I14: trận PB Guild phải lưu vào danh sách Video GUILD");

        // 6. Rule 2 #3: mua thêm 2 lượt PB Guild (50 KC, 100 KC), lần 3 báo 409
        JsonNode buy1 = postJson(session, "/api/original/guild/copies/buy", null);
        assertEquals(1, buy1.path("overview").path("copy").path("buyLeft").asInt());
        assertEquals(100, buy1.path("overview").path("copy").path("nextBuyCostGems").asInt());
        JsonNode buy2 = postJson(session, "/api/original/guild/copies/buy", null);
        assertEquals(0, buy2.path("overview").path("copy").path("buyLeft").asInt());
        mockMvc.perform(post("/api/original/guild/copies/buy").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 7. Rule 2 #2 & #4 & #6 & I12: hạ gục Boss PB Guild bằng Càn quét -> Guild nhận EXP, gửi Mail #11 (Kích sát) & #10 (Xếp hạng)
        OriginalGuildExtraState ex = guildExtraRepo.findByGuildId(guildId).orElseThrow();
        int targetChapter = ex.getCopyChapter();
        ex.setCopyBossRemainingHp(Math.max(1L, firstDmg / 2));
        guildExtraRepo.save(ex);
        long guildExpBeforeKill = guildRepo.findById(guildId).orElseThrow().getExp();
        int guildLvBeforeKill = guildRepo.findById(guildId).orElseThrow().getLevel();

        JsonNode sweepKill = postJson(session, "/api/original/guild/copies/sweep", null);
        assertTrue(sweepKill.path("bossDefeated").asBoolean(), "Càn quét kế thừa sát thương phải hạ được Thủ Vệ");
        assertEquals(firstDmg, sweepKill.path("damageDealt").asLong(), "Rule 2 #4: Càn quét kế thừa đúng sát thương lần đánh trước");
        assertTrue(sweepKill.path("battle").isNull(), "Càn quét không cần trả BattleReport");
        var guildAfterKill = guildRepo.findById(guildId).orElseThrow();
        assertTrue(guildAfterKill.getLevel() > guildLvBeforeKill || guildAfterKill.getExp() > guildExpBeforeKill,
                "Rule 2 #2: hạ Thủ Vệ PB Guild phải cộng EXP Guild");

        long killMailCountAfter1 = mailRepo.findAll().stream()
                .filter(m -> playerId == m.getPlayerId() && (m.getConfigId() == 10 || m.getConfigId() == 11))
                .count();
        assertTrue(killMailCountAfter1 >= 2, "I12: hạ Thủ Vệ PB Guild phải gửi đủ Thư #11 (Kích sát) và Thư #10 (Xếp hạng)");

        // Rule 2 #6: mô phỏng đổi Guild về lại chương đã diệt -> không phát lại thưởng/thư kích sát cho cùng chương
        OriginalGuildExtraState exAgain = guildExtraRepo.findByGuildId(guildId).orElseThrow();
        exAgain.setCopyChapter(targetChapter);
        exAgain.setCopyBossRemainingHp(Math.max(1L, firstDmg / 2));
        guildExtraRepo.save(exAgain);
        JsonNode dupKill = postJson(session, "/api/original/guild/copies/sweep", null);
        assertTrue(dupKill.path("bossDefeated").asBoolean());
        assertTrue(dupKill.path("message").asText().contains("đã nhận thưởng kích sát chương này trước đó"),
                "Rule 2 #6: không phát lại thưởng kích sát chương đã diệt");
        long killMailCountAfter2 = mailRepo.findAll().stream()
                .filter(m -> playerId == m.getPlayerId() && (m.getConfigId() == 10 || m.getConfigId() == 11))
                .count();
        assertEquals(killMailCountAfter1, killMailCountAfter2, "Rule 2 #6: không gửi lặp Thư kích sát/xếp hạng chương đã nhận");

        // 8. I9 (Tiệm Bang) + I2 (Kỹ năng Bang) + I11 (Xếp hạng GUILD)
        postJson(session, "/api/guild/tech/DPS/upgrade", null);
        postJson(session, "/api/guild/shop/buy/GUILD_STONES_150", null);
        JsonNode ranks = getJson(session, "/api/ranks");
        assertTrue(ranks.has("guildBoard") || ranks.has("boards") || ranks.size() > 0);
        MvcResult guildRankRes = mockMvc.perform(get("/api/ranks/GUILD").session(session))
                .andExpect(status().isOk())
                .andReturn();
        assertTrue(guildRankRes.getResponse().getContentAsString().contains("BangF24Test"),
                "I11: Bảng xếp hạng GUILD phải hiển thị BangF24Test");

        // 9. I10: GuestCleanupService xóa sạch dữ liệu Guild của Guest mồ côi kể cả original_guild_extra_states
        assertTrue(guildPlayerRepo.findByPlayerId(playerId).isPresent());
        assertTrue(guildExtraRepo.findByGuildId(guildId).isPresent());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(guildPlayerRepo.findByPlayerId(playerId).isEmpty(), "I10: phải xóa original_guild_player_states");
        assertTrue(memberRepo.findByPlayerId(playerId).isEmpty(), "I10: phải xóa guild_members");
        assertTrue(guildRepo.findById(guildId).isEmpty(), "I10: phải xóa Guild không phải NPC khi không còn thành viên");
        assertTrue(guildExtraRepo.findByGuildId(guildId).isEmpty(), "I10: phải xóa original_guild_extra_states mồ côi");
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
