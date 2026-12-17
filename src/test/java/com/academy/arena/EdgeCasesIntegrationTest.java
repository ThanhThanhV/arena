package com.academy.arena;

import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.InventoryItemRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class EdgeCasesIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Autowired
    private FormationSlotRepository slotRepo;

    @Autowired
    private EquipmentInstanceRepository equipmentRepo;

    @Autowired
    private PveProgressRepository pveRepo;

    @Autowired
    private InventoryItemRepository inventoryRepo;

    @Test
    void csrfProtectionBlocksMissingTokenAndLeaderboardSortsDescending() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Missing CSRF token must be rejected with 403 Forbidden
        mockMvc.perform(post("/api/afk/quick-battle").session(session))
                .andExpect(status().isForbidden());

        MvcResult ovRes = mockMvc.perform(get("/api/arena/overview").session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode ov = objectMapper.readTree(ovRes.getResponse().getContentAsString());

        JsonNode lb = ov.get("leaderboard");
        assertTrue(lb.size() >= 7);
        int expectedPlayerRank = -1;
        for (int i = 0; i < lb.size(); i++) {
            JsonNode row = lb.get(i);
            assertEquals(i + 1, row.get("rank").asInt());
            if (row.get("isPlayer").asBoolean()) {
                expectedPlayerRank = i + 1;
            }
            if (i > 0) {
                JsonNode prev = lb.get(i - 1);
                int prevRating = prev.get("rating").asInt();
                int curRating = row.get("rating").asInt();
                assertTrue(prevRating >= curRating,
                        "Leaderboard must be descending: " + prevRating + " vs " + curRating);
                if (prevRating == curRating) {
                    assertTrue(prev.get("combatPower").asInt() >= row.get("combatPower").asInt());
                }
            }
        }
        assertEquals(expectedPlayerRank, ov.get("playerRank").asInt());

        int limit = ov.get("dailyAttemptsLimit").asInt();
        for (int i = 0; i < limit; i++) {
            mockMvc.perform(post("/api/arena/challenge/0").session(session).with(csrf()))
                    .andExpect(status().isOk());
        }
        mockMvc.perform(post("/api/arena/challenge/0").session(session).with(csrf()))
                .andExpect(status().isConflict());
    }

    @Test
    void losingDungeonDeductsAttemptAndEndlessTowerScalesContinuously() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("id").asLong();

        List<FormationSlot> originalSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
        List<Long> savedSlotHeroIds = new ArrayList<>();
        for (FormationSlot s : originalSlots) {
            savedSlotHeroIds.add(s.getHeroInstanceId());
        }

        HeroInstance soloWeak = new HeroInstance();
        soloWeak.setPlayerId(playerId);
        soloWeak.setTemplateCode("DIV_AURORA");
        soloWeak.setLevel(1);
        soloWeak.setTier(1);
        soloWeak.setStars(Rarity.R.getBaseStars());
        soloWeak.setShards(0);
        soloWeak = heroRepo.save(soloWeak);

        for (int i = 0; i < originalSlots.size(); i++) {
            FormationSlot s = originalSlots.get(i);
            s.setHeroInstanceId(i == 0 ? soloWeak.getId() : null);
            slotRepo.save(s);
        }

        // Loss on Tier 3 STONES dungeon MUST still increment usedToday
        MvcResult lossRes = mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn();
        assertFalse(objectMapper.readTree(lossRes.getResponse().getContentAsString()).get("victory").asBoolean());

        JsonNode afterOv = objectMapper.readTree(
                mockMvc.perform(get("/api/pve/overview").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertEquals(1, findDungeonUsed(afterOv, "STONES"));

        mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/pve/dungeon/STONES/battle").param("tier", "3").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Restore strong formation, then verify Endless Tower scales continuously without capping at 50/250
        for (int i = 0; i < originalSlots.size(); i++) {
            FormationSlot s = originalSlots.get(i);
            s.setHeroInstanceId(savedSlotHeroIds.get(i));
            slotRepo.save(s);
        }

        PveProgress prog = pveRepo.findByPlayerId(playerId).orElseThrow();
        prog.setHighestTowerFloor(50);
        pveRepo.save(prog);
        mockMvc.perform(post("/api/pve/tower/battle").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stageCode").value("T-51"));

        int[] checkpoints = {50, 150, 300, 600, 1500, 6000, 20000};
        long prevPower = 0L;
        for (int fl : checkpoints) {
            PveProgress p = pveRepo.findByPlayerId(playerId).orElseThrow();
            p.setHighestTowerFloor(fl);
            pveRepo.save(p);
            JsonNode ov = objectMapper.readTree(
                    mockMvc.perform(get("/api/pve/overview").session(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
            );
            assertEquals(0, ov.get("maxTowerFloor").asInt());
            long power = ov.get("nextTowerRecommendedPower").asLong();
            assertTrue(power > prevPower, "Endless Tower difficulty must keep rising: floor " + fl + " power=" + power + " prev=" + prevPower);
            prevPower = power;
        }

        // Duplicate World Boss milestone claim fails with 409
        PveProgress bossProg = pveRepo.findByPlayerId(playerId).orElseThrow();
        bossProg.setDailyBossDamage(15_000L);
        pveRepo.save(bossProg);
        mockMvc.perform(post("/api/pve/boss/claim/0").session(session).with(csrf())).andExpect(status().isOk());
        mockMvc.perform(post("/api/pve/boss/claim/0").session(session).with(csrf())).andExpect(status().isConflict());
    }

    @Test
    void guildLimitsShopInventoryHeroStarUpAndErrorHandlingWork() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("id").asLong();

        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        profile.setGold(50_000L);
        profile.setGems(2_000L);
        playerRepo.save(profile);

        // 1. Guild Donate limit (3/day) & Boss limit (2/day) inside a dedicated temporary Guild (leaves shared NPC Guilds untouched)
        String tempGuildName = "EdgeGuild_" + (System.nanoTime() % 1_000_000L);
        mockMvc.perform(post("/api/guild/create")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "name", tempGuildName,
                                "bannerIcon", "⚔️",
                                "notice", "Isolated integration test guild"
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(true));

        for (int i = 0; i < 3; i++) {
            mockMvc.perform(post("/api/guild/donate").param("type", "GOLD").session(session).with(csrf())).andExpect(status().isOk());
        }
        mockMvc.perform(post("/api/guild/donate").param("type", "GOLD").session(session).with(csrf())).andExpect(status().isConflict());

        for (int i = 0; i < 2; i++) {
            mockMvc.perform(post("/api/guild/boss/battle").session(session).with(csrf())).andExpect(status().isOk());
        }
        mockMvc.perform(post("/api/guild/boss/battle").session(session).with(csrf())).andExpect(status().isConflict());

        mockMvc.perform(post("/api/guild/leave").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false));

        // 2. Shop: duplicate offer -> 409; insufficient currency -> 409
        mockMvc.perform(post("/api/shop/buy/SHOP_STONES_100").session(session).with(csrf())).andExpect(status().isOk());
        mockMvc.perform(post("/api/shop/buy/SHOP_STONES_100").session(session).with(csrf())).andExpect(status().isConflict());

        PlayerProfile zeroSoul = playerRepo.findById(playerId).orElseThrow();
        zeroSoul.setSoulCoins(0L);
        playerRepo.save(zeroSoul);
        mockMvc.perform(post("/api/shop/buy/SOUL_STONES_150").session(session).with(csrf())).andExpect(status().isConflict());

        // 3. Inventory: missing item -> 409; invalid heroId -> 400
        mockMvc.perform(post("/api/inventory/open").param("itemCode", "EXP_POUCH").session(session).with(csrf()))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/inventory/open")
                        .param("itemCode", "SHARD_SELECTOR_25")
                        .param("heroId", "9999999")
                        .session(session)
                        .with(csrf()))
                .andExpect(status().is4xxClientError());

        // 4. Hero Star-Up: 50 shards + same-faction fodder with equipped gear
        HeroInstance targetHero = new HeroInstance();
        targetHero.setPlayerId(playerId);
        targetHero.setTemplateCode("DIV_AURORA");
        targetHero.setLevel(1);
        targetHero.setTier(1);
        targetHero.setStars(Rarity.R.getBaseStars());
        targetHero.setShards(50);
        targetHero = heroRepo.save(targetHero);

        HeroInstance fodderHero = new HeroInstance();
        fodderHero.setPlayerId(playerId);
        fodderHero.setTemplateCode("DIV_SOLARION");
        fodderHero.setLevel(1);
        fodderHero.setTier(1);
        fodderHero.setStars(Rarity.SR.getBaseStars());
        fodderHero.setShards(0);
        fodderHero = heroRepo.save(fodderHero);

        EquipmentInstance fodderGear = new EquipmentInstance();
        fodderGear.setPlayerId(playerId);
        fodderGear.setSlotType(EquipmentSlotType.WEAPON);
        fodderGear.setSetType(EquipmentSetType.VALOR);
        fodderGear.setGrade(EquipmentGrade.GREEN);
        fodderGear.setEnhanceLevel(0);
        fodderGear.setEquippedHeroId(fodderHero.getId());
        fodderGear = equipmentRepo.save(fodderGear);

        mockMvc.perform(post("/api/heroes/" + targetHero.getId() + "/star-up").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars").value(Rarity.R.getBaseStars() + 1))
                .andExpect(jsonPath("$.shards").value(0));

        mockMvc.perform(post("/api/heroes/" + targetHero.getId() + "/star-up")
                        .param("fodderHeroId", String.valueOf(fodderHero.getId()))
                        .session(session)
                        .with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars").value(Rarity.R.getBaseStars() + 2));

        assertTrue(heroRepo.findById(fodderHero.getId()).isEmpty(), "Fodder hero should be consumed");
        assertNull(equipmentRepo.findById(fodderGear.getId()).orElseThrow().getEquippedHeroId(),
                "Gear on fodder hero should be cleanly unequipped");

        // 5. Malformed enum input returns sanitized 400 message without leaking exception details
        mockMvc.perform(post("/api/pve/dungeon/INVALID_TYPE/battle").session(session).with(csrf()))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Dữ liệu gửi lên không đúng định dạng."));
    }

    @Test
    void auditFixesCover404ResetQuestCodexPersistenceAndGuildSuccession() throws Exception {
        MockHttpSession leaderSession = new MockHttpSession();
        long leaderId = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(leaderSession)).andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString()
        ).get("profile").get("id").asLong();

        // 1. Missing static resource returns 404 (not 500)
        mockMvc.perform(get("/non-existent-static-resource.ico"))
                .andExpect(status().isNotFound());

        // 2. Hero reset must NOT increment D_UPGRADE daily quest counter
        HeroInstance keeper = new HeroInstance();
        keeper.setPlayerId(leaderId);
        keeper.setTemplateCode("SCI_AEGIS");
        keeper.setLevel(1);
        keeper.setTier(1);
        keeper.setStars(3);
        keeper.setShards(0);
        heroRepo.save(keeper);

        HeroInstance resetTarget = new HeroInstance();
        resetTarget.setPlayerId(leaderId);
        resetTarget.setTemplateCode("DIV_TOHKA");
        resetTarget.setLevel(1);
        resetTarget.setTier(1);
        resetTarget.setStars(Rarity.SSR.getBaseStars());
        resetTarget.setShards(0);
        resetTarget = heroRepo.save(resetTarget);

        mockMvc.perform(post("/api/heroes/" + resetTarget.getId() + "/level-up?times=1")
                        .session(leaderSession).with(csrf()))
                .andExpect(status().isOk());
        int upgradesAfterLevelUp = findQuestProgress(
                objectMapper.readTree(mockMvc.perform(get("/api/quests/overview").session(leaderSession))
                        .andReturn().getResponse().getContentAsString()),
                "D_UPGRADE"
        );
        assertEquals(1, upgradesAfterLevelUp);

        mockMvc.perform(post("/api/heroes/" + resetTarget.getId() + "/reset")
                        .session(leaderSession).with(csrf()))
                .andExpect(status().isOk());
        int upgradesAfterReset = findQuestProgress(
                objectMapper.readTree(mockMvc.perform(get("/api/quests/overview").session(leaderSession))
                        .andReturn().getResponse().getContentAsString()),
                "D_UPGRADE"
        );
        assertEquals(1, upgradesAfterReset, "Resetting a hero must not count toward D_UPGRADE quest");

        // 3. Dismantling a hero before claiming Codex keeps it claimable
        mockMvc.perform(post("/api/heroes/" + resetTarget.getId() + "/dismantle")
                        .session(leaderSession).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/codex/claim/DIV_TOHKA")
                        .session(leaderSession).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.gemsGained").value(200));

        // 4. Guildless player cannot upgrade Guild Tech or buy Guild Shop offers
        mockMvc.perform(post("/api/guild/tech/DPS/upgrade").session(leaderSession).with(csrf()))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/guild/shop/buy/GUILD_STONES_150").session(leaderSession).with(csrf()))
                .andExpect(status().isConflict());

        // 5. Guild Leader leaving promotes next remaining member to "Hội Trưởng"
        String guildName = "Succession_" + (System.nanoTime() % 1_000_000L);
        MvcResult createdGuild = mockMvc.perform(post("/api/guild/create")
                        .session(leaderSession)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of(
                                "name", guildName,
                                "bannerIcon", "👑",
                                "notice", "Succession test"
                        ))))
                .andExpect(status().isOk())
                .andReturn();
        long guildId = objectMapper.readTree(createdGuild.getResponse().getContentAsString())
                .get("currentGuild").get("id").asLong();

        MockHttpSession memberSession = new MockHttpSession();
        mockMvc.perform(get("/api/state").session(memberSession)).andExpect(status().isOk());
        mockMvc.perform(post("/api/guild/join/" + guildId).session(memberSession).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.memberStatus.roleTitle").value("Thành Viên"));

        mockMvc.perform(post("/api/guild/leave").session(leaderSession).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false));

        mockMvc.perform(get("/api/guild/overview").session(memberSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(true))
                .andExpect(jsonPath("$.memberStatus.roleTitle").value("Hội Trưởng"));

        // Clean up temporary guild
        mockMvc.perform(post("/api/guild/leave").session(memberSession).with(csrf()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.inGuild").value(false));
    }

    private int findQuestProgress(JsonNode questsOverview, String code) {
        for (JsonNode q : questsOverview.get("daily")) {
            if (code.equals(q.get("code").asText())) {
                return q.get("progress").asInt();
            }
        }
        fail("Quest not found: " + code);
        return -1;
    }

    private int findDungeonUsed(JsonNode pveOverview, String dungeonType) {
        for (JsonNode d : pveOverview.get("dungeons")) {
            if (dungeonType.equals(d.get("type").asText())) {
                return d.get("usedToday").asInt();
            }
        }
        fail("Dungeon not found in overview: " + dungeonType);
        return -1;
    }
}
