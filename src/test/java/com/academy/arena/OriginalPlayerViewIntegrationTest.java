package com.academy.arena;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalArtifactState;
import com.academy.arena.domain.entity.OriginalDuelDiskState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.academy.arena.repository.OriginalDuelDiskStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.nio.charset.StandardCharsets;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Màn Chi tiết người chơi (UIChatAdd): đội hình, lực chiến, Chiến Xa, Duel Disk, Thần Khí, Tiếp Ứng của NGƯỜI KHÁC. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:player_view_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=60",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalPlayerViewIntegrationTest {

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private FormationSlotRepository slotRepo;
    @Autowired private OriginalModeLineupRepository modeRepo;
    @Autowired private OriginalSupportStateRepository supportRepo;
    @Autowired private OriginalArtifactStateRepository artifactRepo;
    @Autowired private OriginalDuelDiskStateRepository duelRepo;
    @Autowired private com.academy.arena.repository.OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private com.academy.arena.domain.catalog.OriginalEquipmentCatalog equipCatalog;
    @Autowired private com.academy.arena.domain.catalog.OriginalHeroSourceCatalog sourceCatalog;

    private JsonNode json(MockHttpSession s, String url) throws Exception {
        return mapper.readTree(mvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private OriginalHeroInstance hero(long player, long heroId, int level, int stars) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player);
        h.setOriginalHeroId(heroId);
        h.setLevel(level);
        h.setStars(stars);
        return heroRepo.save(h);
    }

    @Test
    void showsAnotherPlayersLineupsAndLoadout() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        long idA = json(a, "/api/state").path("profile").path("id").asLong();
        long idB = json(b, "/api/state").path("profile").path("id").asLong();

        OriginalHeroInstance weak = hero(idB, 12516L, 50, 5);
        OriginalHeroInstance strong = hero(idB, 51502L, 100, 10);
        OriginalHeroInstance relief = hero(idB, 43517L, 80, 6);
        slotRepo.deleteAll(slotRepo.findByPlayerIdOrderBySlotIndexAsc(idB));
        OriginalHeroInstance[] main = {weak, strong};
        for (int i = 0; i < main.length; i++) {
            FormationSlot s = new FormationSlot();
            s.setPlayerId(idB);
            s.setSlotIndex(i);
            s.setOriginalHeroInstanceId(main[i].getId());
            slotRepo.save(s);
        }
        OriginalModeLineup arena = new OriginalModeLineup();
        arena.setPlayerId(idB);
        arena.setLineupType(6);
        arena.setSlotInstanceId(0, strong.getId());
        modeRepo.save(arena);

        json(b, "/api/original/support");
        json(b, "/api/original/artifacts");
        json(b, "/api/original/duel-disk");
        OriginalSupportState sup = supportRepo.findByPlayerId(idB).orElseThrow();
        sup.setVehicleReformLevel(7);
        sup.setVehicleStrengLevel(83);
        sup.setReliefOriginalHeroInstanceId(relief.getId());
        sup.setDeployedHeartenId(103);
        sup.setHeartensJson("{\"103\":{\"lv\":45,\"exp\":0,\"sealCount\":0,\"skillLv\":10,\"refineLv\":0}}");
        supportRepo.save(sup);
        OriginalArtifactState art = artifactRepo.findByPlayerId(idB).orElseThrow();
        art.setEquippedArtifactId(2);
        art.setArtifactsJson("{\"2\":{\"unlocked\":true,\"lv\":120,\"exp\":0,\"skillLv\":16,\"refineLv\":0,\"sealCount\":0}}");
        artifactRepo.save(art);
        OriginalDuelDiskState duel = duelRepo.findByPlayerId(idB).orElseThrow();
        duel.setLevel(210);
        duel.setGrade(7);
        duel.setSlotsJson("[4053,0,1110,0]");
        duelRepo.save(duel);

        JsonNode v = json(a, "/api/original/players/" + idB + "/view");
        assertEquals(idB, v.path("playerId").asLong());
        assertEquals("NONE", v.path("relation").asText());
        assertEquals(2, v.path("lineups").size(), "chỉ liệt kê đội đã lưu: " + v.path("lineups"));
        JsonNode l1 = v.path("lineups").get(0);
        assertEquals(1, l1.path("type").asInt());
        assertTrue(l1.path("power").asLong() > 0);
        assertEquals(3, l1.path("heroes").size());
        assertEquals(strong.getId(), l1.path("heroes").get(0).path("instanceId").asLong(), "sao cao đứng trước");
        assertTrue(l1.path("heroes").get(2).path("relief").asBoolean());
        assertEquals(relief.getId(), l1.path("heroes").get(2).path("instanceId").asLong());
        JsonNode l6 = v.path("lineups").get(1);
        assertEquals("Đấu Trường", l6.path("name").asText());
        assertEquals(1, l6.path("heroes").size());

        // Lực chiến khớp đúng số người chơi B tự thấy ở sảnh
        assertEquals(json(b, "/api/state").path("totalTeamPower").asLong(), l1.path("power").asLong());

        assertEquals("Garuda-Thần Giáp Cơ I", v.path("vehicle").path("name").asText());
        assertEquals(83, v.path("vehicle").path("strengLevel").asInt());
        assertEquals(210, v.path("duelDisk").path("level").asInt());
        assertEquals(7, v.path("duelDisk").path("grade").asInt());
        assertEquals(4, v.path("duelDisk").path("cards").size());
        assertEquals("Uria", v.path("duelDisk").path("cards").get(0).path("name").asText());
        assertTrue(v.path("duelDisk").path("cards").get(1).isNull());
        assertEquals(120, v.path("artifact").path("level").asInt());
        assertEquals(16, v.path("artifact").path("skillLevel").asInt());
        assertEquals(45, v.path("hearten").path("level").asInt());
        assertEquals(10, v.path("hearten").path("skillLevel").asInt());

        // Chi tiết từng tướng (UISpaceHeroMessage): đồ đang mặc, chỉ số trùng màn tướng của chính B, không lộ kho đồ
        com.academy.arena.domain.entity.OriginalEquipmentInstance eq = new com.academy.arena.domain.entity.OriginalEquipmentInstance();
        int weaponType = sourceCatalog.getBaseProfile(51502L).equipmentTypes().get(0);
        eq.setPlayerId(idB);
        eq.setConfigId(equipCatalog.getAll().stream().filter(i -> i.itemType() == weaponType)
                .mapToInt(i -> i.configId()).max().orElseThrow());
        eq.setEquippedOriginalHeroInstanceId(strong.getId());
        eq.setEquippedSlotIndex(0);
        equipRepo.save(eq);
        strong.setSoulHolesJson("[4,0,-1,-1]");
        heroRepo.save(strong);
        JsonNode h = json(a, "/api/original/players/" + idB + "/heroes/" + strong.getId());
        assertEquals(100, h.path("level").asInt());
        assertEquals(4, h.path("skills").size());
        assertEquals(4, h.path("equips").size());
        assertEquals(eq.getConfigId(), h.path("equips").get(0).path("equipped").path("configId").asInt());
        assertEquals(0, h.path("equips").get(0).path("available").size());
        assertEquals(4, h.path("soulLevels").get(0).asInt());
        assertEquals(3, h.path("talents").size());
        assertEquals(3, h.path("aidSkills").size());
        assertEquals(json(b, "/api/original-hero-progression/instances/" + strong.getId()).path("computedStats"), h.path("stats"));
        assertEquals(80, json(a, "/api/original/players/" + idB + "/heroes/" + relief.getId()).path("level").asInt());
        OriginalHeroInstance benched = hero(idB, 43513L, 30, 5);
        mvc.perform(get("/api/original/players/" + idB + "/heroes/" + benched.getId()).session(a)).andExpect(status().is4xxClientError());
        mvc.perform(get("/api/original/players/" + idA + "/heroes/" + strong.getId()).session(a)).andExpect(status().is4xxClientError());

        mvc.perform(post("/api/friends/" + idB + "/request").session(a).with(csrf())).andExpect(status().isOk());
        assertEquals("OUTGOING", json(a, "/api/original/players/" + idB + "/view").path("relation").asText());
        assertEquals("INCOMING", json(b, "/api/original/players/" + idA + "/view").path("relation").asText());
        mvc.perform(post("/api/friends/" + idA + "/accept").session(b).with(csrf())).andExpect(status().isOk());
        assertEquals("FRIEND", json(a, "/api/original/players/" + idB + "/view").path("relation").asText());
        assertEquals("SELF", json(a, "/api/original/players/" + idA + "/view").path("relation").asText());
        mvc.perform(get("/api/original/players/999999/view").session(a)).andExpect(status().is4xxClientError());
    }

    @Test
    void newPlayerWithoutEquipmentStillOpens() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        json(a, "/api/state");
        long idB = json(b, "/api/state").path("profile").path("id").asLong();
        JsonNode v = json(a, "/api/original/players/" + idB + "/view");
        assertEquals(1, v.path("lineups").size());
        assertTrue(v.path("vehicle").isNull());
        assertEquals(4, v.path("duelDisk").path("cards").size());
    }

    /** Bảng Xếp Hạng: hàng nào cũng có khung đầu, hình tượng, giá trị cột cuối; có dòng Bản thân. */
    @Test
    void rankRowsCarryOriginalColumns() throws Exception {
        MockHttpSession a = new MockHttpSession();
        json(a, "/api/state");
        for (String type : new String[]{"POWER", "CAMPAIGN", "TOWER", "ARENA", "PURGATORY", "BOSS", "RACE_TOWER_2"}) {
            JsonNode d = json(a, "/api/ranks/" + type);
            assertTrue(d.path("me").path("mine").asBoolean(), type);
            assertFalse(d.path("me").path("valueText").asText().isBlank(), type);
            for (JsonNode e : d.path("entries")) {
                assertTrue(e.path("avatarFrameIcon").asInt() >= 1, type);
                assertFalse(e.path("valueText").asText().isBlank(), type);
            }
        }
        assertTrue(json(a, "/api/ranks/GUILD").path("me").isNull());

        mvc.perform(post("/api/guild/create").session(a).with(csrf()).contentType("application/json")
                .content("{\"name\":\"RankGuild\",\"bannerIcon\":\"x\",\"notice\":\"n\"}")).andExpect(status().isOk());
        JsonNode guild = json(a, "/api/ranks/GUILD");
        JsonNode mine = guild.path("me");
        assertEquals("RankGuild", mine.path("name").asText());
        assertEquals(json(a, "/api/state").path("profile").path("username").asText(),
                mine.path("guild").path("leaderName").asText());
        assertEquals(json(a, "/api/ranks/POWER").path("me").path("score").asLong(), mine.path("score").asLong());
        long prev = Long.MAX_VALUE;
        for (JsonNode e : guild.path("entries")) {
            assertTrue(e.path("score").asLong() <= prev, "Xếp theo tổng lực chiến");
            prev = e.path("score").asLong();
        }
    }
}
