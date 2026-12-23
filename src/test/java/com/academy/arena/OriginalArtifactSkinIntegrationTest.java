package com.academy.arena;

import com.academy.arena.domain.entity.OriginalArtifactState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.OriginalArtifactService;
import com.academy.arena.service.OriginalMissionService;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Thần Khí Ảo Hóa (TAB_ArtifactTrans) và nhiệm vụ mở khóa Thần Khí (TAB_ArtifactOpen). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalArtifactSkinIntegrationTest {

    private static final String API = "/api/original/artifacts";
    private static final int TESSAIGA = 3;

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalRewardService rewards;
    @Autowired private OriginalArtifactService artifacts;
    @Autowired private OriginalArtifactStateRepository stateRepo;
    @Autowired private OriginalMissionService missions;
    @Autowired private PlayerProfileRepository players;

    private JsonNode call(MockHttpSession s, boolean post, String url) throws Exception {
        var req = post ? post(url).session(s).with(csrf()) : get(url).session(s);
        return mapper.readTree(mockMvc.perform(req).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }

    private void refused(MockHttpSession s, String url) throws Exception {
        mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().is4xxClientError());
    }

    private static JsonNode skin(JsonNode overview, int type) {
        for (JsonNode n : overview.path("skins")) if (n.path("type").asInt() == type) return n;
        throw new AssertionError("Thiếu loại " + type);
    }

    private void setStock(long pid, int item, long count) {
        rewards.addStack(pid, item, count - rewards.stackCount(pid, item));
    }

    @Test
    void activateLevelWearAndBattleShape() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long pid = call(s, false, "/api/state").path("profile").path("id").asLong();
        JsonNode ov = call(s, false, API + "/skins");
        assertEquals(9, ov.path("skins").size(), "Loại 2 bị ẩn trong bảng gốc (Ifhide = 0)");
        assertEquals(5, skin(ov, TESSAIGA).path("maxLevel").asInt());

        setStock(pid, 1054, 5_999);
        refused(s, API + "/skins/" + TESSAIGA + "/activate");
        refused(s, API + "/1/skin?type=" + TESSAIGA);
        setStock(pid, 1054, 7_000);
        setStock(pid, 1134, 100);
        Map<Integer, Long> before = artifacts.computeTeamAttrMap(pid);
        call(s, true, API + "/skins/" + TESSAIGA + "/activate");
        assertEquals(1_000, rewards.stackCount(pid, 1054));
        Map<Integer, Long> after = artifacts.computeTeamAttrMap(pid);
        assertEquals(before.getOrDefault(105, 0L) + 300, after.get(105), "Mở khóa là cộng ngay, chưa cần mang");
        assertEquals(before.getOrDefault(106, 0L) + 600, after.get(106));

        call(s, true, API + "/skins/" + TESSAIGA + "/level-up?cost=0"); // 1.000 Huyễn Hồn Thần
        JsonNode lv3 = call(s, true, API + "/skins/" + TESSAIGA + "/level-up?cost=1"); // 100 Ảo Hồn khuyết thiếu
        assertEquals(3, skin(lv3, TESSAIGA).path("level").asInt());
        assertEquals(0, rewards.stackCount(pid, 1054));
        assertEquals(0, rewards.stackCount(pid, 1134));
        assertEquals(before.getOrDefault(105, 0L) + 400, artifacts.computeTeamAttrMap(pid).get(105));
        refused(s, API + "/skins/" + TESSAIGA + "/level-up?cost=0");

        assertEquals(60001, artifacts.getEquippedCombatSpec(pid).shape());
        JsonNode worn = call(s, true, API + "/1/skin?type=" + TESSAIGA);
        assertEquals(1, skin(worn, TESSAIGA).path("wornBy").asInt());
        CombatEngineService.ArtifactCombatSpec spec = artifacts.getEquippedCombatSpec(pid);
        assertEquals(60007, spec.shape());
        assertEquals("Tessaiga", spec.name());
        assertEquals("ORIG_ART_1", spec.definition().code(), "Kỹ năng vẫn là của Thần Khí gốc");
        assertEquals(60007, call(s, false, API).path("artifacts").get(0).path("shape").asInt());
        call(s, true, API + "/1/skin?type=0");
        assertEquals(60001, artifacts.getEquippedCombatSpec(pid).shape());
        refused(s, API + "/2/skin?type=" + TESSAIGA); // Thần Khí 2 chưa mở
    }

    @Test
    void trialExpiresAndRefunds() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long pid = call(s, false, "/api/state").path("profile").path("id").asLong();
        call(s, false, API + "/skins");
        setStock(pid, 1534, 1);
        setStock(pid, 1054, 60_000);
        JsonNode ov = call(s, true, API + "/skins/" + TESSAIGA + "/trial");
        assertTrue(skin(ov, TESSAIGA).path("expiresAt").asLong() > System.currentTimeMillis() + 167 * 3_600_000L);
        assertEquals(0, rewards.stackCount(pid, 1534));
        call(s, true, API + "/1/skin?type=" + TESSAIGA);
        refused(s, API + "/skins/" + TESSAIGA + "/level-up?cost=0");

        OriginalArtifactState st = stateRepo.findByPlayerId(pid).orElseThrow();
        st.setSkinsJson(st.getSkinsJson().replaceAll("\"until\":\\d+", "\"until\":1000"));
        stateRepo.save(st);
        assertEquals(60001, artifacts.getEquippedCombatSpec(pid).shape(), "Hết hạn thì trở về hình gốc trong trận");
        assertFalse(skin(call(s, false, API + "/skins"), TESSAIGA).path("owned").asBoolean());
        assertEquals(60_300, rewards.stackCount(pid, 1054), "u_Return trả 300 Huyễn Hồn Thần");
    }

    @Test
    void openTasksUnlockInOrder() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long pid = call(s, false, "/api/state").path("profile").path("id").asLong();
        assertEquals(4, call(s, false, API).path("artifacts").get(1).path("openTasks").size());
        refused(s, API + "/3/tasks/10/claim"); // phải mở Thần Khí 2 trước
        PlayerProfile p = players.findById(pid).orElseThrow();
        p.setPlayerLevel(Math.max(10, p.getPlayerLevel()));
        p.setHighestClearedStage(16);
        p.setGems(1_000);
        players.save(p);
        refused(s, API + "/2/tasks/7/claim");
        missions.recordProgress(pid, OriginalMissionService.TYPE_ARENA_BATTLE, 3);
        missions.recordProgress(pid, OriginalMissionService.TYPE_RISKS, 1);
        for (int task = 5; task <= 7; task++) {
            assertFalse(call(s, true, API + "/2/tasks/" + task + "/claim").path("overview").path("artifacts").get(1).path("unlocked").asBoolean());
        }
        refused(s, API + "/2/tasks/5/claim");
        assertTrue(call(s, true, API + "/2/tasks/8/claim").path("overview").path("artifacts").get(1).path("unlocked").asBoolean());
        assertEquals(1_200, players.findById(pid).orElseThrow().getGems(), "Mỗi nhiệm vụ thưởng 50 Kim Cương (TAB_Drop 29100)");
    }
}
