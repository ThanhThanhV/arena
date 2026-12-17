package com.academy.arena;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Epic 13 (BL-59, BL-60, BL-61): Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện. */
@SpringBootTest
@AutoConfigureMockMvc
class Epic13ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private PlayerProfileRepository playerRepo;
    @Autowired
    private HeroInstanceRepository heroRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private long pid(MockHttpSession s) throws Exception {
        return getJson(s, "/api/state").get("profile").get("id").asLong();
    }

    @Test
    void treasureWheelSpinRefreshAndLuckMilestone() throws Exception {
        MockHttpSession s = new MockHttpSession();
        JsonNode st = getJson(s, "/api/treasure");
        assertEquals(8, st.get("normalWheel").size());
        assertEquals(8, st.get("premiumWheel").size());
        assertTrue(st.get("freeRefreshAvailable").asBoolean());

        long goldBefore = st.get("gold").asLong();
        JsonNode r = postJson(s, "/api/treasure/spin?premium=false&count=1");
        assertEquals(1, r.get("hitIndexes").size());
        assertEquals(2, r.get("state").get("luck").asInt());
        assertTrue(r.get("state").get("history").size() >= 1);

        JsonNode r10 = postJson(s, "/api/treasure/spin?premium=true&count=10");
        assertEquals(10, r10.get("rewards").size());
        assertEquals(102, r10.get("state").get("luck").asInt());
        assertTrue(r10.get("state").get("milestones").get(0).get("claimable").asBoolean());
        JsonNode claimed = postJson(s, "/api/treasure/milestone/0/claim");
        assertTrue(claimed.get("milestones").get(0).get("claimed").asBoolean());
        mockMvc.perform(post("/api/treasure/milestone/0/claim").session(s).with(csrf())).andExpect(status().isConflict());

        JsonNode ref = postJson(s, "/api/treasure/refresh");
        assertFalse(ref.get("freeRefreshAvailable").asBoolean());
        assertTrue(ref.get("secondsToFreeRefresh").asLong() > 0);
        assertTrue(goldBefore >= 0);
    }

    @Test
    void factionSummonTransmuteAndShop() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long id = pid(s);
        mockMvc.perform(post("/api/faction-summon").param("faction", "MAGIC").session(s).with(csrf()))
                .andExpect(status().isConflict()); // chưa có Bảo Thạch Ma Lực
        PlayerProfile p = playerRepo.findById(id).orElseThrow();
        p.setMagicCrystals(2);
        p.setTransmuteOrders(5);
        p.setHeroCards(290);
        playerRepo.save(p);

        JsonNode res = postJson(s, "/api/faction-summon?faction=MAGIC&count=1");
        assertEquals("MAGIC", res.get("pulls").get(0).get("faction").asText());
        assertEquals(1, res.get("state").get("magicCrystals").asInt());
        assertEquals(300, res.get("state").get("heroCards").asInt());

        // Chuyển đổi tướng vừa nhận (không ở đội hình)
        List<HeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(id);
        HeroInstance newestHero = heroes.get(heroes.size() - 1);
        long newest = newestHero.getId();
        String beforeCode = newestHero.getTemplateCode();
        JsonNode t = objectMapper.readTree(mockMvc.perform(post("/api/faction-summon/transmute/" + newest).session(s).with(csrf()))
                .andReturn().getResponse().getContentAsString());
        if (t.has("state")) {
            List<HeroInstance> after = heroRepo.findByPlayerIdOrderByIdAsc(id);
            String afterCode = after.get(after.size() - 1).getTemplateCode();
            assertNotEquals(beforeCode, afterCode);
        }

        // Tiệm hệ: 300 Thẻ Anh Hùng đổi 1 tướng 5★
        String ssr = res.get("state").get("shop").get(0).get("templateCode").asText();
        JsonNode bought = postJson(s, "/api/faction-summon/shop/" + ssr);
        assertEquals(ssr, bought.get("pulls").get(0).get("templateCode").asText());
        assertEquals(0, bought.get("state").get("heroCards").asInt());
    }

    @Test
    void bountyBoardQuickDispatchAndClaim() throws Exception {
        MockHttpSession s = new MockHttpSession();
        long id = pid(s);
        HeroInstance dispatchHero = new HeroInstance();
        dispatchHero.setPlayerId(id);
        dispatchHero.setTemplateCode("SCI_AEGIS");
        dispatchHero.setLevel(5);
        dispatchHero.setTier(1);
        dispatchHero.setStars(3);
        dispatchHero.setShards(0);
        heroRepo.save(dispatchHero);
        JsonNode board = getJson(s, "/api/bounty");
        assertEquals(6, board.get("quests").size());

        // Tìm nhiệm vụ 1★ (1 tướng ≥3★, không yêu cầu hệ) — tạo nếu bảng không có
        int questId = -1;
        for (JsonNode q : board.get("quests")) {
            if (q.get("heroSlots").asInt() == 1 && q.get("requiredFactions").size() == 0) {
                questId = q.get("id").asInt();
                break;
            }
        }
        if (questId < 0) {
            PlayerProfile p = playerRepo.findById(id).orElseThrow();
            p.setBountyBoard("99|1|60|1|3|||0|0");
            playerRepo.save(p);
            questId = 99;
        }
        JsonNode after = postJson(s, "/api/bounty/" + questId + "/quick");
        JsonNode q = find(after, questId);
        assertEquals("RUNNING", q.get("status").asText());
        assertEquals(1, after.get("busyHeroIds").size());
        mockMvc.perform(post("/api/bounty/" + questId + "/claim").session(s).with(csrf())).andExpect(status().isConflict());

        // Tua thời gian: đặt startEpoch về 0 rồi nhận thưởng
        PlayerProfile p = playerRepo.findById(id).orElseThrow();
        List<String> parts = new ArrayList<>();
        for (String e : p.getBountyBoard().split(";")) {
            String[] f = e.split("\\|", -1);
            if (Integer.parseInt(f[0]) == questId) {
                f[7] = "0";
            }
            parts.add(String.join("|", f));
        }
        p.setBountyBoard(String.join(";", parts));
        playerRepo.save(p);
        JsonNode claimed = postJson(s, "/api/bounty/" + questId + "/claim");
        assertEquals("CLAIMED", find(claimed, questId).get("status").asText());
        assertEquals(0, claimed.get("busyHeroIds").size());
    }

    private static JsonNode find(JsonNode board, int questId) {
        for (JsonNode q : board.get("quests")) {
            if (q.get("id").asInt() == questId) {
                return q;
            }
        }
        throw new AssertionError("quest " + questId + " not found");
    }
}
