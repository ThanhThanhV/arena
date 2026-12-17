package com.academy.arena;

import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.repository.HeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.hamcrest.Matchers.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class Epic7ApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Test
    void pveModesInventoryAndShopWorkEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Ensure starter player exists on isolated guest session and get hero id
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        mockMvc.perform(get("/api/original-heroes/collection").session(session)).andExpect(status().isOk());
        mockMvc.perform(get("/api/original-heroes/formation").session(session)).andExpect(status().isOk());
        long playerId = stateJson.get("profile").get("id").asLong();
        HeroInstance legacyHero = new HeroInstance();
        legacyHero.setPlayerId(playerId);
        legacyHero.setTemplateCode("SCI_AEGIS");
        legacyHero.setLevel(5);
        legacyHero.setTier(1);
        legacyHero.setStars(3);
        legacyHero.setShards(0);
        long heroId = heroRepo.save(legacyHero).getId();

        // 1. PvE Overview
        MvcResult ovRes = mockMvc.perform(get("/api/pve/overview").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.maxTowerFloor").value(0))
                .andExpect(jsonPath("$.factionTowers", hasSize(5)))
                .andExpect(jsonPath("$.dungeons", hasSize(4)))
                .andExpect(jsonPath("$.dungeons[0].tiers[0].recommendedPower", greaterThan(0)))
                .andExpect(jsonPath("$.boss.milestones", hasSize(5)))
                .andReturn();
        JsonNode ovJson = objectMapper.readTree(ovRes.getResponse().getContentAsString());
        String availableFaction = "SCIENCE";
        for (JsonNode ft : ovJson.get("factionTowers")) {
            if (ft.get("ownedHeroCount").asInt() > 0) {
                availableFaction = ft.get("faction").asText();
                break;
            }
        }

        // 2. Endless Tower floor 1
        mockMvc.perform(post("/api/pve/tower/battle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageCode").value("T-1"))
                .andExpect(jsonPath("$.events", hasSize(greaterThan(0))));

        // 3. Faction Tower (for an owned faction)
        mockMvc.perform(post("/api/pve/faction-tower/" + availableFaction + "/battle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageCode").value(availableFaction.substring(0, 3) + "-1"));

        // 4. Daily Dungeons (GOLD & SHARDS tier 1 -> bonusNote check if victorious)
        mockMvc.perform(post("/api/pve/dungeon/GOLD/battle").param("tier", "1").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageCode").value("PB-1"));

        MvcResult shardDunRes = mockMvc.perform(post("/api/pve/dungeon/SHARDS/battle").param("tier", "1").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageCode").value("PB-1"))
                .andReturn();
        JsonNode shardDunJson = objectMapper.readTree(shardDunRes.getResponse().getContentAsString());
        if (shardDunJson.get("victory").asBoolean()) {
            org.junit.jupiter.api.Assertions.assertTrue(
                    shardDunJson.get("rewards").get("bonusNote").asText().contains("Mảnh cho tướng"));
        }

        // 5. World Boss battle (verify breakthroughStones +30 granted & claim milestone 0 if damage >= 10,000)
        long stonesBeforeBoss = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("breakthroughStones").asLong();
        MvcResult bossRes = mockMvc.perform(post("/api/pve/boss/battle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.damageDealt", greaterThan(0)))
                .andExpect(jsonPath("$.report.events", hasSize(greaterThan(0))))
                .andReturn();
        long stonesAfterBoss = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("breakthroughStones").asLong();
        org.junit.jupiter.api.Assertions.assertEquals(stonesBeforeBoss + 30L, stonesAfterBoss);
        JsonNode bossJson = objectMapper.readTree(bossRes.getResponse().getContentAsString());
        if (bossJson.get("dailyTotalDamage").asLong() >= 10_000L) {
            mockMvc.perform(post("/api/pve/boss/claim/0").session(session).with(csrf()))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.gems").value(80));
        }

        // 6. Inventory: starter gets GEAR_CHEST_BLUE and SHARD_SELECTOR_25
        mockMvc.perform(get("/api/inventory").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items", hasSize(greaterThanOrEqualTo(2))));

        mockMvc.perform(post("/api/inventory/open").param("itemCode", "GEAR_CHEST_BLUE").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.droppedEquipment.id", notNullValue()));

        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "SHARD_SELECTOR_25")
                        .param("heroId", String.valueOf(heroId))
                        .session(session)
                        .with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shardsGained").value(25));

        // 7. Shop: get (7 standard + 4 Diamond selector gift chests = 11), buy, refresh
        mockMvc.perform(get("/api/shop").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.generalOffers", hasSize(21)))
                .andExpect(jsonPath("$.soulOffers", hasSize(5)));

        mockMvc.perform(post("/api/shop/buy/SHOP_STONES_100").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.offerCode").value("SHOP_STONES_100"));

        // Buy & open all 4 Diamond selector gift chests (Red Equip Set, Red Sigil, Red Relic Set, 5★ Hero 50-Shard Box)
        mockMvc.perform(post("/api/shop/buy/SHOP_RED_EQUIP_SET_BOX").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "RED_EQUIP_SET_BOX")
                        .param("choiceCode", "VALOR")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.droppedEquipment.grade").value("RED"));

        mockMvc.perform(post("/api/shop/buy/SHOP_RED_SIGIL_BOX").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "RED_SIGIL_BOX")
                        .param("choiceCode", "ATTACK")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/shop/buy/SHOP_RED_RELIC_SET_BOX").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "RED_RELIC_SET_BOX")
                        .param("choiceCode", "CRIMSON_FLAME")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/shop/buy/SHOP_HERO_5STAR_SHARD_BOX").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "HERO_5STAR_SHARD_BOX")
                        .param("choiceCode", "DIV_TOHKA")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shardsGained").value(50));

        mockMvc.perform(post("/api/inventory/fuse-shards")
                        .param("templateCode", "DIV_TOHKA")
                        .session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.targetHeroName").value("Tohka"));

        mockMvc.perform(post("/api/shop/refresh").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.refreshesUsedToday").value(1));
    }
}
