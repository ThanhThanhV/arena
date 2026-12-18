package com.academy.arena;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.HeroCodexEntryDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CodexService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.hamcrest.Matchers.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class GameApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private CodexService codexService;

    @Test
    void fullCoreLoopEndpointsWork() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Thymeleaf root page
        mockMvc.perform(get("/").session(session))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("classicRoot")));

        // 2. Initial state on isolated guest session (D1: 0 tướng prototype trong /api/state)
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.profile.username").value("Học Viên #01"))
                .andExpect(jsonPath("$.heroes", hasSize(0)))
                .andExpect(jsonPath("$.formationSlots", hasSize(5)))
                .andExpect(jsonPath("$.formationPatterns", hasSize(6)))
                .andExpect(jsonPath("$.stages", hasSize(15)))
                .andExpect(jsonPath("$.equipments", hasSize(greaterThanOrEqualTo(6))))
                .andExpect(jsonPath("$.artifacts", hasSize(3)))
                .andReturn();

        // 2b. Bản gọn chỉ trả tài nguyên & cấp độ cho thanh tiêu đề
        mockMvc.perform(get("/api/state/summary").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.username").value("Học Viên #01"))
                .andExpect(jsonPath("$.playerLevel").isNumber())
                .andExpect(jsonPath("$.gold").isNumber())
                .andExpect(jsonPath("$.gems").isNumber());

        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long playerId = stateJson.get("profile").get("id").asLong();
        HeroInstance seededFirst = new HeroInstance();
        seededFirst.setPlayerId(playerId);
        seededFirst.setTemplateCode("SCI_AEGIS");
        seededFirst.setLevel(5);
        seededFirst.setTier(1);
        seededFirst.setStars(3);
        seededFirst.setShards(0);
        seededFirst = heroRepo.save(seededFirst);

        HeroInstance seededSecond = new HeroInstance();
        seededSecond.setPlayerId(playerId);
        seededSecond.setTemplateCode("CMB_KIRA");
        seededSecond.setLevel(5);
        seededSecond.setTier(1);
        seededSecond.setStars(3);
        seededSecond.setShards(0);
        seededSecond = heroRepo.save(seededSecond);

        long firstHeroId = seededFirst.getId();
        long secondHeroId = seededSecond.getId();
        int startShards = seededFirst.getShards();
        long eq0Id = stateJson.get("equipments").get(0).get("id").asLong();
        long eq1Id = stateJson.get("equipments").get(1).get("id").asLong();
        long eq2Id = stateJson.get("equipments").get(2).get("id").asLong();

        // 3. Claim AFK rewards
        mockMvc.perform(post("/api/afk/claim").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.goldGained", greaterThan(0)));

        // 4. Level up hero & buy shards + star up
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/level-up").param("times", "2").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level", greaterThanOrEqualTo(7)));

        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/buy-shards").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shards").value(startShards + 25));
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/buy-shards").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shards").value(startShards + 50));
        mockMvc.perform(post("/api/heroes/" + firstHeroId + "/star-up").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars", greaterThanOrEqualTo(4)));

        // 5. Equipment equip, enhance, unequip-safe forge (+0 prioritized over +2 unequipped)
        mockMvc.perform(post("/api/equipment/" + eq0Id + "/equip").param("heroId", String.valueOf(firstHeroId)).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equippedHeroId").value(firstHeroId));
        mockMvc.perform(post("/api/equipment/" + eq2Id + "/enhance").param("times", "2").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.enhanceLevel").value(2));
        mockMvc.perform(post("/api/equipment/" + eq1Id + "/forge").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.grade").value("BLUE"));
        mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equipments[?(@.id==" + eq2Id + ")].enhanceLevel", hasItem(2)));

        // 6. Artifacts unlock, equip, upgrade
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/unlock").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unlocked").value(true));
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/equip").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equipped").value(true));
        mockMvc.perform(post("/api/artifacts/ART_AEGIS_CORE/upgrade").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value(2));

        // 7. Update formation (5-slot 3x3 geometric ARROW 1-2-2 formation with only firstHeroId deployed)
        String formationBody = """
                {
                  "pattern": "ARROW",
                  "slots": [
                    {"slotIndex": 0, "heroInstanceId": %d},
                    {"slotIndex": 1, "heroInstanceId": null},
                    {"slotIndex": 2, "heroInstanceId": null},
                    {"slotIndex": 3, "heroInstanceId": null},
                    {"slotIndex": 4, "heroInstanceId": null}
                  ]
                }
                """.formatted(firstHeroId);
        mockMvc.perform(put("/api/formation")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(formationBody))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.profile.formationPattern").value("ARROW"))
                .andExpect(jsonPath("$.formationSlots[0].gridCell").value(1));

        mockMvc.perform(post("/api/heroes/" + secondHeroId + "/dismantle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.soulCoinsGained", greaterThan(0)));

        // 8. Summon x10
        mockMvc.perform(post("/api/summon").param("count", "10").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pulls", hasSize(10)));

        // 9. Battle Stage 1 (với đội hình tướng gốc canonical) & malformed JSON error handler
        mockMvc.perform(get("/api/original-heroes/collection").session(session)).andExpect(status().isOk());
        mockMvc.perform(get("/api/original-heroes/formation").session(session)).andExpect(status().isOk());
        mockMvc.perform(post("/api/campaign/battle/1").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageNumber").value(1))
                .andExpect(jsonPath("$.events", hasSize(greaterThan(0))));

        mockMvc.perform(put("/api/formation")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{invalid-json"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message", not(emptyString())));
    }

    @Test
    void heroCodexReturnsAllHeroesAndClaimsFirstTimeGemRewards() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.codex", hasSize(0)))
                .andReturn();

        JsonNode root = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long playerId = root.get("profile").get("id").asLong();
        long gemsBefore = root.get("profile").get("gems").asLong();

        HeroInstance owned = new HeroInstance();
        owned.setPlayerId(playerId);
        owned.setTemplateCode("SCI_AEGIS");
        owned.setLevel(5);
        owned.setTier(1);
        owned.setStars(3);
        owned.setShards(0);
        heroRepo.save(owned);

        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        List<HeroCodexEntryDto> codexEntries = codexService.buildCodexList(
                profile, heroRepo.findByPlayerIdOrderByIdAsc(playerId));
        org.junit.jupiter.api.Assertions.assertEquals(19, codexEntries.size());
        String claimableCode = null;
        long expectedReward = 0L;
        String unownedCode = null;
        for (HeroCodexEntryDto c : codexEntries) {
            if (c.canClaimReward() && claimableCode == null) {
                claimableCode = c.templateCode();
                expectedReward = c.rewardGems();
            }
            if (!c.owned() && unownedCode == null) {
                unownedCode = c.templateCode();
            }
        }
        org.junit.jupiter.api.Assertions.assertNotNull(claimableCode, "Starter profile must have claimable codex entry");
        org.junit.jupiter.api.Assertions.assertNotNull(unownedCode, "Starter profile must have unowned codex entries");

        // Claim first-time reward for owned hero
        mockMvc.perform(post("/api/codex/claim/" + claimableCode).session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.templateCode").value(claimableCode))
                .andExpect(jsonPath("$.gemsGained").value(expectedReward))
                .andExpect(jsonPath("$.totalGems").value(gemsBefore + expectedReward));

        // Duplicate claim must be rejected (IllegalStateException -> 409 Conflict)
        mockMvc.perform(post("/api/codex/claim/" + claimableCode).session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Claiming unowned hero must be rejected (IllegalStateException -> 409 Conflict)
        mockMvc.perform(post("/api/codex/claim/" + unownedCode).session(session).with(csrf()))
                .andExpect(status().isConflict());
    }

    @Test
    void tenPullSummonAlwaysGuaranteesAtLeastOneFiveStarHero() throws Exception {
        MockHttpSession session = new MockHttpSession();
        // Run 5 consecutive x10 summons; every single x10 batch MUST contain at least 1 SSR (5★) hero
        for (int batch = 1; batch <= 5; batch++) {
            MvcResult res = mockMvc.perform(post("/api/summon")
                            .param("count", "10")
                            .session(session)
                            .with(csrf()))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.pulls", hasSize(10)))
                    .andReturn();
            JsonNode pulls = objectMapper.readTree(res.getResponse().getContentAsString()).get("pulls");
            int fiveStarCount = 0;
            for (JsonNode p : pulls) {
                if ("SSR".equals(p.get("rarity").asText())) {
                    fiveStarCount++;
                }
            }
            org.junit.jupiter.api.Assertions.assertTrue(fiveStarCount >= 1,
                    "Batch #" + batch + " of x10 summon must guarantee at least 1 5★ (SSR) card");
        }
    }
}
