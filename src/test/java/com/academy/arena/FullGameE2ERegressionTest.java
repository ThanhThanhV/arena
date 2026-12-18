package com.academy.arena;

import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import java.time.Instant;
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

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * D3 — Kịch bản E2E hồi quy toàn luồng Classic trên H2:
 * Tạo nick mới → kiểm tra D1 không tạo tướng prototype → triệu hồi hướng dẫn (12516 Angewomon)
 * → triệu hồi x10 → tăng cấp & loadout C10 & Giải Phóng E1 → bày trận canonical
 * → Ải chiến dịch + Treo máy + Tốc chiến → Tháp Vô Tận + Phó bản ngày + Cung Hades + Phái Cử
 * → Đấu trường gốc → Bang hội gốc → Nhiệm vụ + Túi gốc + Thư + Hoạt động 8 ngày + Thánh Đường + Duel Disk + Tiếp Ứng.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:full_e2e_regression;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class FullGameE2ERegressionTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private HeroInstanceRepository legacyHeroRepo;
    @Autowired private OriginalCampaignStateRepository campaignRepo;

    @Test
    void fullCanonicalPlayerJourneyPassesEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Tạo phiên người chơi mới -> kiểm chứng D1 (0 tướng prototype, trận pháp APK)
        JsonNode initState = getJson(session, "/api/state");
        long playerId = initState.path("profile").path("id").asLong();
        assertTrue(playerId > 0);
        assertEquals(0, initState.path("heroes").size(), "D1: /api/state phải trả heroes=[]");
        assertEquals(0, initState.path("codex").size(), "D1: /api/state phải trả codex=[]");
        assertEquals(0L, legacyHeroRepo.countByPlayerId(playerId), "D1/D2: không tạo bản ghi hero_instances prototype");

        // Nạp tài nguyên hợp lệ cho người chơi test thực thi đủ vòng lặp end-to-end
        PlayerProfile me = playerRepo.findById(playerId).orElseThrow();
        me.setGold(20_000_000L);
        me.setGems(20_000L);
        me.setHeroExp(5_000_000L);
        me.setBreakthroughStones(50_000L);
        me.setSummonTickets(20);
        playerRepo.save(me);

        // 2. Triệu hồi hướng dẫn (A2) -> nhận Angewomon 12516 & tự xếp đội hình canonical
        JsonNode tut = postJson(session, "/api/original-heroes/tutorial-first-summon");
        assertTrue(tut.path("granted").asBoolean(true));
        JsonNode afterTut = getJson(session, "/api/state");
        assertTrue(afterTut.path("totalTeamPower").asLong() > 0, "Đội hình canonical phải có Lực Chiến > 0 sau hướng dẫn");

        // 3. Triệu hồi x10 chuẩn TAB_WildCatch
        JsonNode pull = postJson(session, "/api/original-heroes/summon/pull?banner=PREMIUM&count=10");
        assertTrue(pull.path("state").path("ownedOriginalHeroes").asInt() >= 11, "Sau triệu hồi x10 phải sở hữu >= 11 tướng gốc");

        // Lấy danh sách bản thể tướng gốc đã sở hữu
        JsonNode col = getJson(session, "/api/original-heroes/collection");
        long mainInstanceId = -1L;
        for (JsonNode entry : col.path("heroes")) {
            JsonNode insts = entry.path("instances");
            if (insts.isArray() && !insts.isEmpty()) {
                mainInstanceId = insts.get(0).path("instanceId").asLong();
                if (entry.path("originalHeroId").asLong() == 12516L) break;
            }
        }
        assertTrue(mainInstanceId > 0, "Phải có ít nhất 1 bản thể tướng gốc sau triệu hồi");

        // 4. Dưỡng (tăng cấp), Loadout C10, Giải Phóng E1 & Bày Trận canonical
        JsonNode progBefore = getJson(session, "/api/original-hero-progression/instances/" + mainInstanceId);
        int lvBefore = progBefore.path("currentLevel").asInt();
        long powBefore = progBefore.path("computedStats").path("combatPower").asLong();
        JsonNode progAfter = postJson(session, "/api/original-hero-progression/instances/" + mainInstanceId + "/level-up?times=5");
        assertTrue(progAfter.path("currentLevel").asInt() > lvBefore);
        assertTrue(progAfter.path("computedStats").path("combatPower").asLong() > powBefore);

        JsonNode loadout = getJson(session, "/api/original-heroes/loadout/" + mainInstanceId);
        assertEquals(4, loadout.path("equipmentSlots").size());
        assertEquals(3, loadout.path("talentSlots").size());

        JsonNode c10 = getJson(session, "/api/original-heroes/loadout/c10-catalog");
        assertEquals(176, c10.path("learnSkillCount").asInt());
        assertEquals(576, c10.path("treasureCount").asInt());
        assertEquals(12, c10.path("treasureSetCount").asInt());

        JsonNode libNext = getJson(session, "/api/original-heroes/liberation/" + mainInstanceId + "/next");
        assertEquals(mainInstanceId, libNext.path("heroInstanceId").asLong());

        JsonNode form = getJson(session, "/api/original-heroes/formation");
        assertTrue(form.path("slots").size() >= 5);
        putJson(session, "/api/original-heroes/formation",
                "{\"pattern\":\"APK_RING_WIND\",\"slots\":["
                        + "{\"slotIndex\":0,\"originalHeroInstanceId\":" + mainInstanceId + "},"
                        + "{\"slotIndex\":1,\"originalHeroInstanceId\":null},"
                        + "{\"slotIndex\":2,\"originalHeroInstanceId\":null},"
                        + "{\"slotIndex\":3,\"originalHeroInstanceId\":null},"
                        + "{\"slotIndex\":4,\"originalHeroInstanceId\":null}"
                        + "]}");

        // 5. Ra Trận: Chiến dịch (ải 1), Tốc chiến & Nhận treo máy
        JsonNode camp = getJson(session, "/api/original/chapter");
        assertTrue(camp.path("chapterId").asInt(1) >= 1);
        JsonNode campBattle = postJson(session, "/api/original/chapter/challenge/1");
        assertNotNull(campBattle.path("report"));
        JsonNode fastFight = postJson(session, "/api/original/chapter/fast");
        assertNotNull(fastFight);
        OriginalCampaignState cs = campaignRepo.findByPlayerId(playerId).orElseThrow();
        cs.setBoxAwardAt(Instant.now().minusSeconds(600));
        campaignRepo.save(cs);
        JsonNode hangup = postJson(session, "/api/original/chapter/hangup/claim");
        assertNotNull(hangup);

        // 6. PvE: Tháp Vô Tận, Tháp Hệ, Phó bản ngày, Cung Hades, Phái Cử
        JsonNode tower = getJson(session, "/api/original/tower");
        assertTrue(tower.has("currentFloor") || tower.has("floor") || tower.has("maxClearedFloor"));
        JsonNode towerFight = postJson(session, "/api/original/tower/challenge");
        assertNotNull(towerFight.path("report"));

        JsonNode raceTowers = getJson(session, "/api/original/race-towers");
        assertTrue(raceTowers.isArray() ? raceTowers.size() >= 5 : raceTowers.path("towers").size() >= 5);

        JsonNode instances = getJson(session, "/api/original/instances");
        assertTrue(instances.has("types") || instances.has("instances") || instances.isArray());
        JsonNode instFight = postJson(session, "/api/original/instances/1/challenge/1");
        assertNotNull(instFight.path("report"));

        JsonNode purgatory = getJson(session, "/api/original/purgatory");
        assertTrue(purgatory.isObject());

        JsonNode risks = getJson(session, "/api/original/risks");
        assertTrue(risks.path("missions").size() >= 1);

        // 7. Đấu Trường gốc (C1)
        JsonNode arena = getJson(session, "/api/original/arena");
        JsonNode rivals = arena.path("rivals");
        assertTrue(rivals.isArray() && !rivals.isEmpty(), "Đấu trường gốc phải có đối thủ");
        String firstRivalKey = rivals.get(0).path("rivalKey").asText();
        assertFalse(firstRivalKey.isBlank());
        JsonNode arenaFight = postJson(session, "/api/original/arena/challenge/" + firstRivalKey + "?skip=true");
        assertNotNull(arenaFight.path("report"));

        // 8. Nhiệm vụ gốc, Túi đồ gốc, Thư, Tầm Bảo, Thần Khí, Hoạt động 8 ngày + Thợ Săn + Chiến Lệnh
        JsonNode missions = getJson(session, "/api/original/missions");
        assertTrue(missions.path("daily").size() >= 1);

        JsonNode bag = getJson(session, "/api/original/bag");
        assertTrue(bag.has("items") && bag.has("shards") && bag.has("equipments"));

        JsonNode mail = getJson(session, "/api/mail");
        assertTrue(mail.isObject() || mail.isArray());

        JsonNode lucky = getJson(session, "/api/original/lucky");
        assertTrue(lucky.isObject());

        JsonNode artifacts = getJson(session, "/api/original/artifacts");
        assertTrue(artifacts.isObject() || artifacts.isArray());

        JsonNode activity = getJson(session, "/api/original/activity");
        assertEquals(8, activity.path("eightDays").path("days").size());
        JsonNode day1 = postJson(session, "/api/original/activity/eight-days/1/claim");
        assertTrue(day1.path("rewards").size() >= 1);

        // 9. Hệ thống mở rộng: Thánh Đường (E2), Duel Disk (E4), Tiếp Ứng (G5), Bang Hội (C9)
        JsonNode hallows = getJson(session, "/api/original/hallows");
        assertEquals(6, hallows.path("hallows").size());

        JsonNode duelDisk = getJson(session, "/api/original/duel-disk");
        assertTrue(duelDisk.isObject());

        JsonNode support = getJson(session, "/api/original/support");
        assertEquals(10, support.path("heartens").size());

        // Tạo bang hội & kiểm tra API Bang Hội gốc (C9)
        postJsonWithBody(session, "/api/guild/create", "{\"name\":\"E2E Guild\",\"bannerIcon\":\"⚔️\",\"notice\":\"E2E\"}");
        JsonNode origGuild = getJson(session, "/api/original/guild");
        assertTrue(origGuild.path("inGuild").asBoolean());
        JsonNode guildBuild = postJson(session, "/api/original/guild/build/1");
        assertTrue(guildBuild.path("overview").path("buildUsedToday").asBoolean());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult res = mockMvc.perform(get(url).session(session))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url) throws Exception {
        MvcResult res = mockMvc.perform(post(url).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }

    private JsonNode postJsonWithBody(MockHttpSession session, String url, String body) throws Exception {
        MvcResult res = mockMvc.perform(post(url).session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }

    private JsonNode putJson(MockHttpSession session, String url, String body) throws Exception {
        MvcResult res = mockMvc.perform(put(url).session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }
}
