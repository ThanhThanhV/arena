package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class Epic8ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Test
    void arenaAndGuildEndToEndWorkAndBoostTeamPower() throws Exception {
        // Ensure starter state & sufficient resources regardless of test execution order
        MvcResult stateRes = mockMvc.perform(get("/api/state"))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        if (profile.getGold() < 10_000L) {
            profile.setGold(10_000L);
        }
        if (profile.getGems() < 1_000L) {
            profile.setGems(1_000L);
        }
        playerRepo.save(profile);

        // Determine a deployed hero role & valid defense hero IDs
        long firstOwnedId = stateJson.get("heroes").get(0).get("id").asLong();
        String deployedRole = "DPS";
        long deployedHeroId = firstOwnedId;
        for (JsonNode slot : stateJson.get("formationSlots")) {
            if (!slot.get("heroInstanceId").isNull()) {
                deployedHeroId = slot.get("heroInstanceId").asLong();
                break;
            }
        }
        for (JsonNode h : stateJson.get("heroes")) {
            if (h.get("id").asLong() == deployedHeroId) {
                deployedRole = h.get("role").asText();
                break;
            }
        }

        // 1. Arena overview
        MvcResult initialArenaOv = mockMvc.perform(get("/api/arena/overview"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.opponents", hasSize(3)))
                .andExpect(jsonPath("$.leaderboard", hasSize(greaterThanOrEqualTo(7))))
                .andExpect(jsonPath("$.leaderboard[?(@.isPlayer == true)]", hasSize(1)))
                .andExpect(jsonPath("$.shopOffers", hasSize(4)))
                .andReturn();
        int initialOpp0Power = objectMapper.readTree(initialArenaOv.getResponse().getContentAsString())
                .get("opponents").get(0).get("combatPower").asInt();

        // 2. Arena defense validation (empty rejected, valid saved; opponent scaling stays consistent with attack power)
        mockMvc.perform(put("/api/arena/defense")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(java.util.Map.of("slotHeroIds", List.of()))))
                .andExpect(status().is4xxClientError());

        MvcResult updatedDefRes = mockMvc.perform(put("/api/arena/defense")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(java.util.Map.of("slotHeroIds", List.of(deployedHeroId)))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.defenseSlotHeroIds[0]").value(deployedHeroId))
                .andExpect(jsonPath("$.defensePower", greaterThan(0)))
                .andReturn();
        int opp0PowerAfterDefChange = objectMapper.readTree(updatedDefRes.getResponse().getContentAsString())
                .get("opponents").get(0).get("combatPower").asInt();
        assertEquals(initialOpp0Power, opp0PowerAfterDefChange);

        // 3. Challenge Arena Opponent 0 + Claim Daily Reward
        MvcResult challengeRes = mockMvc.perform(post("/api/arena/challenge/0"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.report.events", hasSize(greaterThan(0))))
                .andExpect(jsonPath("$.arenaCoinsGained", greaterThan(0)))
                .andReturn();
        JsonNode challengeJson = objectMapper.readTree(challengeRes.getResponse().getContentAsString());
        assertTrue(challengeJson.get("newRating").asInt() >= 800);

        mockMvc.perform(post("/api/arena/claim-daily"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.offerCode").value("DAILY_RANK_REWARD"));
        mockMvc.perform(post("/api/arena/claim-daily"))
                .andExpect(status().is4xxClientError());

        // 4. Buy Arena Shop offer (stones = 90 coins; daily gives >= 80 + challenge >= 20 -> >= 100 coins)
        long stonesBefore = bootstrapService.getOrCreateDefaultPlayer().getBreakthroughStones();
        mockMvc.perform(post("/api/arena/shop/buy/ARENA_STONES_120"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.offerCode").value("ARENA_STONES_120"));
        long stonesAfterArena = bootstrapService.getOrCreateDefaultPlayer().getBreakthroughStones();
        assertEquals(stonesBefore + 120L, stonesAfterArena);

        mockMvc.perform(get("/api/arena/overview"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.dailyAttemptsUsed").value(1))
                .andExpect(jsonPath("$.dailyRewardClaimed").value(true))
                .andExpect(jsonPath("$.shopOffers[?(@.code=='ARENA_STONES_120')].purchased").value(contains(true)));

        // 5. Guild overview -> Join NPC -> Leave -> Create own Guild
        MvcResult guildOvRes = mockMvc.perform(get("/api/guild/overview"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false))
                .andExpect(jsonPath("$.directory", hasSize(greaterThanOrEqualTo(2))))
                .andExpect(jsonPath("$.techs", hasSize(4)))
                .andExpect(jsonPath("$.shopOffers", hasSize(4)))
                .andReturn();
        JsonNode guildOvJson = objectMapper.readTree(guildOvRes.getResponse().getContentAsString());
        long npcGuildId = guildOvJson.get("directory").get(0).get("id").asLong();

        mockMvc.perform(post("/api/guild/join/" + npcGuildId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(true));

        mockMvc.perform(post("/api/guild/leave"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false));

        String uniqueGuildName = "Học Viện Bá Vương " + (System.nanoTime() % 10000);
        mockMvc.perform(post("/api/guild/create")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(java.util.Map.of(
                                "name", uniqueGuildName,
                                "bannerIcon", "🔥",
                                "notice", "Chinh phục đỉnh cao"
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(true))
                .andExpect(jsonPath("$.currentGuild.name").value(uniqueGuildName))
                .andExpect(jsonPath("$.memberStatus.roleTitle").value("Hội Trưởng"));

        // 6. Check-in + Gold & Gem donations
        mockMvc.perform(post("/api/guild/check-in"))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/guild/donate").param("type", "GOLD"))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/guild/donate").param("type", "GEMS"))
                .andExpect(status().isOk());

        // 7. Battle Guild Boss -> persistent HP or stage advance, plus +1200 heroExp granted
        long expBeforeGuildBoss = bootstrapService.getOrCreateDefaultPlayer().getHeroExp();
        MvcResult preBossGuild = mockMvc.perform(get("/api/guild/overview")).andReturn();
        JsonNode preBossJson = objectMapper.readTree(preBossGuild.getResponse().getContentAsString());
        long hpBefore = preBossJson.get("currentGuild").get("bossCurrentHp").asLong();
        int stageBefore = preBossJson.get("currentGuild").get("bossStage").asInt();

        MvcResult guildBossRes = mockMvc.perform(post("/api/guild/boss/battle"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.damageDealt", greaterThan(0)))
                .andExpect(jsonPath("$.guildCoinsGained", greaterThan(0)))
                .andExpect(jsonPath("$.report.events", hasSize(greaterThan(0))))
                .andReturn();
        assertEquals(expBeforeGuildBoss + 1200L, bootstrapService.getOrCreateDefaultPlayer().getHeroExp());
        JsonNode gbJson = objectMapper.readTree(guildBossRes.getResponse().getContentAsString());
        boolean defeated = gbJson.get("bossDefeated").asBoolean();

        MvcResult postBossGuild = mockMvc.perform(get("/api/guild/overview")).andReturn();
        JsonNode postBossJson = objectMapper.readTree(postBossGuild.getResponse().getContentAsString());
        if (defeated) {
            assertEquals(stageBefore + 1, postBossJson.get("currentGuild").get("bossStage").asInt());
        } else {
            assertTrue(postBossJson.get("currentGuild").get("bossCurrentHp").asLong() < hpBefore);
        }

        // 8. Guild Tech upgrade increases totalTeamPower in /api/state
        MvcResult beforeTechState = mockMvc.perform(get("/api/state")).andReturn();
        int powerBefore = objectMapper.readTree(beforeTechState.getResponse().getContentAsString())
                .get("totalTeamPower").asInt();

        mockMvc.perform(post("/api/guild/tech/" + deployedRole + "/upgrade"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.techs[?(@.role=='" + deployedRole + "')].level").value(contains(1)));

        MvcResult afterTechState = mockMvc.perform(get("/api/state")).andReturn();
        int powerAfter = objectMapper.readTree(afterTechState.getResponse().getContentAsString())
                .get("totalTeamPower").asInt();
        assertTrue(powerAfter > powerBefore, "Guild Tech upgrade should raise totalTeamPower: " + powerBefore + " -> " + powerAfter);

        // 9. Buy Guild Shop offer (60 + 80 + 150 + >=80 - 60 = >= 310 coins >= 100)
        mockMvc.perform(post("/api/guild/shop/buy/GUILD_STONES_150"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.offerCode").value("GUILD_STONES_150"));
        assertEquals(stonesAfterArena + 150L, bootstrapService.getOrCreateDefaultPlayer().getBreakthroughStones());

        // 10. Leaving an empty player-created guild cleans it up from directory
        mockMvc.perform(post("/api/guild/leave"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false))
                .andExpect(jsonPath("$.directory[?(@.name=='" + uniqueGuildName + "')]", hasSize(0)));
    }
}
