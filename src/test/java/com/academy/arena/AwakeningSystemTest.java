package com.academy.arena;

import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.EquipmentSetType;
import com.academy.arena.domain.enums.EquipmentSlotType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.AwakeningRequest;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.HeroService;
import com.academy.arena.service.SummonService;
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

import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.greaterThan;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class AwakeningSystemTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Autowired
    private EquipmentInstanceRepository equipmentRepo;

    @Autowired
    private TalentItemRepository talentItemRepo;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private FormationSlotRepository slotRepo;

    @Autowired
    private HeroService heroService;

    @Test
    void awakenFiveToSixStarConsumesRecipeRefundsFodderAndBoostsStatsAndSkillLevel() throws Exception {
        MockHttpSession session = new MockHttpSession();

        MvcResult initRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode initJson = objectMapper.readTree(initRes.getResponse().getContentAsString());
        long playerId = initJson.get("profile").get("id").asLong();

        // Create a 5★ DIV_TOHKA (target) + partner DIV_AURORA (leveled with gear, not deployed) + DIV_SOLARION (shards)
        HeroInstance tohka = new HeroInstance();
        tohka.setPlayerId(playerId);
        tohka.setTemplateCode("DIV_TOHKA");
        tohka.setLevel(10);
        tohka.setTier(1);
        tohka.setStars(5);
        tohka.setShards(50); // 1 self copy
        tohka = heroRepo.save(tohka);

        HeroInstance aurora = new HeroInstance();
        aurora.setPlayerId(playerId);
        aurora.setTemplateCode("DIV_AURORA");
        aurora.setLevel(15);
        aurora.setTier(1);
        aurora.setStars(3);
        aurora.setShards(0);
        aurora = heroRepo.save(aurora);

        EquipmentInstance auroraGear = new EquipmentInstance();
        auroraGear.setPlayerId(playerId);
        auroraGear.setSlotType(EquipmentSlotType.WEAPON);
        auroraGear.setSetType(EquipmentSetType.VALOR);
        auroraGear.setGrade(EquipmentGrade.BLUE);
        auroraGear.setEnhanceLevel(2);
        auroraGear.setEquippedHeroId(aurora.getId());
        auroraGear = equipmentRepo.save(auroraGear);

        HeroInstance solarion = new HeroInstance();
        solarion.setPlayerId(playerId);
        solarion.setTemplateCode("DIV_SOLARION");
        solarion.setLevel(1);
        solarion.setTier(1);
        solarion.setStars(4);
        solarion.setShards(90); // 3 × 30 shards = 3 same-faction fodder units
        solarion = heroRepo.save(solarion);

        // Fetch preview and confirm 5★ -> 6★ shows maxLv 100 -> 145, skillLv 1 -> 2, +40%/+50%, partner DIV_AURORA, 3 faction fodders
        JsonNode beforeState = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        JsonNode tohkaBefore = findHero(beforeState, tohka.getId());
        JsonNode aw = tohkaBefore.get("awakening");
        assertEquals(5, aw.get("currentStars").asInt());
        assertEquals(6, aw.get("nextStars").asInt());
        assertEquals(100, aw.get("currentMaxLevel").asInt());
        assertEquals(145, aw.get("nextMaxLevel").asInt());
        assertEquals(1, aw.get("currentSkillLevel").asInt());
        assertEquals(2, aw.get("nextSkillLevel").asInt());
        assertEquals(40, aw.get("atkBonusPct").asInt());
        assertEquals(50, aw.get("hpBonusPct").asInt());
        assertEquals("DIV_AURORA", aw.get("partnerTemplateCode").asText());
        assertEquals(3, aw.get("factionFoddersNeeded").asInt());
        assertTrue(aw.get("quickReady").asBoolean());

        long atkBefore = tohkaBefore.get("stats").get("atk").asLong();
        long hpBefore = tohkaBefore.get("stats").get("hp").asLong();
        long expBefore = beforeState.get("profile").get("heroExp").asLong();

        // Reject if wrong number of faction fodders (only 2 instead of 3)
        AwakeningRequest badReq = new AwakeningRequest(true, List.of(), List.of(solarion.getId(), solarion.getId()));
        mockMvc.perform(post("/api/heroes/" + tohka.getId() + "/awaken")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(badReq))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Execute Awakening: self 50 shards + sacrifice partner DIV_AURORA + 3×30 shards from DIV_SOLARION
        AwakeningRequest goodReq = new AwakeningRequest(
                true,
                List.of(),
                List.of(solarion.getId(), solarion.getId(), solarion.getId())
        );
        MvcResult awRes = mockMvc.perform(post("/api/heroes/" + tohka.getId() + "/awaken")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(goodReq))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars").value(6))
                .andExpect(jsonPath("$.skillLevel").value(2))
                .andExpect(jsonPath("$.shards").value(0))
                .andReturn();
        JsonNode tohkaAfter = objectMapper.readTree(awRes.getResponse().getContentAsString());

        assertTrue(tohkaAfter.get("stats").get("atk").asLong() > atkBefore * 1.30, "6★ ATK should jump ~+40%");
        assertTrue(tohkaAfter.get("stats").get("hp").asLong() > hpBefore * 1.40, "6★ HP should jump ~+50%");

        // Partner DIV_AURORA consumed, its gear unequipped cleanly back to bag, and its EXP refunded 100%
        assertTrue(heroRepo.findById(aurora.getId()).isEmpty(), "Sacrificed partner hero must be consumed");
        assertNull(equipmentRepo.findById(auroraGear.getId()).orElseThrow().getEquippedHeroId(),
                "Equipment on sacrificed partner must return cleanly to bag");
        assertEquals(0, heroRepo.findById(solarion.getId()).orElseThrow().getShards(),
                "90 faction shards should be deducted from DIV_SOLARION");

        JsonNode afterState = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertTrue(afterState.get("profile").get("heroExp").asLong() > expBefore,
                "100% Hero EXP invested in sacrificed fodder must be refunded");
    }

    @Test
    void summonCreatesRealCopiesAndSplitToShardsEnforcesAllFourRules() throws Exception {
        MockHttpSession session = new MockHttpSession();

        JsonNode before = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
        );
        long playerId = before.get("profile").get("id").asLong();
        HeroInstance deployedMain = new HeroInstance();
        deployedMain.setPlayerId(playerId);
        deployedMain.setTemplateCode("SCI_AEGIS");
        deployedMain.setLevel(5);
        deployedMain.setTier(1);
        deployedMain.setStars(6);
        deployedMain.setShards(0);
        deployedMain = heroRepo.save(deployedMain);
        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId);
        slots.get(0).setHeroInstanceId(deployedMain.getId());
        slotRepo.save(slots.get(0));
        long initialCount = heroRepo.countByPlayerId(playerId);

        // 1. Summon x10 always creates 10 real HeroInstance copies (no auto-conversion to shards)
        mockMvc.perform(post("/api/summon").param("count", "10").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pulls[0].shardsGained").value(0));

        assertEquals(initialCount + 10L, heroRepo.countByPlayerId(playerId),
                "Summon x10 must create 10 real HeroInstance copies");

        // 2. Test strict Split-to-Shards rules on a duplicate copy of deployed hero SCI_AEGIS
        long mainId = deployedMain.getId();
        String mainTpl = deployedMain.getTemplateCode();

        // Create duplicate Lv 2 copy -> blocked by Lv > 1
        HeroInstance dup = new HeroInstance();
        dup.setPlayerId(playerId);
        dup.setTemplateCode(mainTpl);
        dup.setLevel(2);
        dup.setTier(1);
        dup.setStars(5);
        dup.setShards(0);
        dup = heroRepo.save(dup);

        // Deployed starter -> blocked by deployedInFormation (and Lv > 1)
        mockMvc.perform(post("/api/heroes/" + mainId + "/split-to-shards").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Duplicate Lv.2 -> blocked by Lv > 1
        mockMvc.perform(post("/api/heroes/" + dup.getId() + "/split-to-shards").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Reset duplicate to Lv.1, equip gear -> blocked by equipped gear
        dup.setLevel(1);
        dup = heroRepo.save(dup);
        EquipmentInstance gear = new EquipmentInstance();
        gear.setPlayerId(playerId);
        gear.setSlotType(EquipmentSlotType.WEAPON);
        gear.setSetType(EquipmentSetType.VALOR);
        gear.setGrade(EquipmentGrade.GREEN);
        gear.setEnhanceLevel(0);
        gear.setEquippedHeroId(dup.getId());
        gear = equipmentRepo.save(gear);

        mockMvc.perform(post("/api/heroes/" + dup.getId() + "/split-to-shards").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Unequip gear, equip Talent -> blocked by equipped Talent
        gear.setEquippedHeroId(null);
        equipmentRepo.save(gear);
        TalentItemInstance tal = new TalentItemInstance();
        tal.setPlayerId(playerId);
        tal.setTalentCode(TalentCode.FURY_CRIT);
        tal.setGrade(1);
        tal.setEquippedHeroId(dup.getId());
        tal.setEquippedSlotIndex(0);
        tal = talentItemRepo.save(tal);

        mockMvc.perform(post("/api/heroes/" + dup.getId() + "/split-to-shards").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Unequip Talent -> now Lv.1, no gear, no talent, not deployed, >=2 copies -> SUCCEEDS (+50 shards to main copy)
        tal.setEquippedHeroId(null);
        tal.setEquippedSlotIndex(null);
        talentItemRepo.save(tal);

        int shardsBeforeSplit = heroRepo.findById(mainId).orElseThrow().getShards();
        mockMvc.perform(post("/api/heroes/" + dup.getId() + "/split-to-shards").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.shardsGained").value(50))
                .andExpect(jsonPath("$.recipientHeroId").value(mainId));

        assertTrue(heroRepo.findById(dup.getId()).isEmpty(), "Split copy must be deleted");
        assertEquals(shardsBeforeSplit + 50, heroRepo.findById(mainId).orElseThrow().getShards(),
                "Main copy must receive +50 shards from split copy");

        // 3. Hero slot capacity check before summon: leave only 5 free slots -> summon x10 blocked (409), x1 succeeds
        long curTotal = heroRepo.countByPlayerId(playerId);
        long fullThreshold = SummonService.MAX_HERO_SLOTS - 5L;
        for (long k = curTotal; k < fullThreshold; k++) {
            HeroInstance filler = new HeroInstance();
            filler.setPlayerId(playerId);
            filler.setTemplateCode("DIV_AURORA");
            filler.setLevel(1);
            filler.setTier(1);
            filler.setStars(3);
            filler.setShards(0);
            heroRepo.save(filler);
        }
        int ticketsBefore = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("summonTickets").asInt();

        mockMvc.perform(post("/api/summon").param("count", "10").with(csrf()).session(session))
                .andExpect(status().isConflict());

        int ticketsAfterBlocked = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        ).get("profile").get("summonTickets").asInt();
        assertEquals(ticketsBefore, ticketsAfterBlocked, "Blocked summon must not deduct tickets");

        mockMvc.perform(post("/api/summon").param("count", "1").with(csrf()).session(session))
                .andExpect(status().isOk());
        assertEquals(SummonService.MAX_HERO_SLOTS - 4L, heroRepo.countByPlayerId(playerId));

        // 4. Batch Quick Return (Điều trả nhanh): SPLIT 3 duplicate DIV_AURORA + DISMANTLE 4 filler heroes
        List<HeroInstance> allNow = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        List<Long> auroraCopies = allNow.stream()
                .filter(h -> "DIV_AURORA".equals(h.getTemplateCode()) && h.getLevel() == 1)
                .map(HeroInstance::getId)
                .toList();
        assertTrue(auroraCopies.size() >= 8);

        // Batch SPLIT 3 copies -> +150 shards onto primary DIV_AURORA
        String splitBody = objectMapper.writeValueAsString(Map.of(
                "mode", "SPLIT",
                "heroIds", auroraCopies.subList(1, 4)
        ));
        mockMvc.perform(post("/api/heroes/batch-return")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(splitBody)
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.processedCount").value(3))
                .andExpect(jsonPath("$.shardsGained").value(150));

        // Batch DISMANTLE 4 copies -> +Soul Coins & 4 slots freed
        String dismantleBody = objectMapper.writeValueAsString(Map.of(
                "mode", "DISMANTLE",
                "heroIds", auroraCopies.subList(4, 8)
        ));
        mockMvc.perform(post("/api/heroes/batch-return")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(dismantleBody)
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.processedCount").value(4))
                .andExpect(jsonPath("$.soulCoinsGained", greaterThan(0)));
        assertEquals(SummonService.MAX_HERO_SLOTS - 11L, heroRepo.countByPlayerId(playerId));
    }

    @Test
    void crescentMoonAndSunAwakeningTiersWorkUpToTwentyStars() throws Exception {
        MockHttpSession session = new MockHttpSession();

        JsonNode initJson = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
        );
        long playerId = initJson.get("profile").get("id").asLong();

        // 1. 10★ -> 11★ (Trăng Khuyết 1): needs 2 self copies (100 shards), partner, 3 faction fodders, 200 stones
        HeroInstance tohka = new HeroInstance();
        tohka.setPlayerId(playerId);
        tohka.setTemplateCode("DIV_TOHKA");
        tohka.setLevel(100);
        tohka.setTier(6);
        tohka.setStars(10);
        tohka.setShards(100);
        tohka = heroRepo.save(tohka);

        HeroInstance aurora = new HeroInstance();
        aurora.setPlayerId(playerId);
        aurora.setTemplateCode("DIV_AURORA");
        aurora.setLevel(1);
        aurora.setTier(1);
        aurora.setStars(3);
        aurora.setShards(100);
        aurora = heroRepo.save(aurora);

        HeroInstance solarion = new HeroInstance();
        solarion.setPlayerId(playerId);
        solarion.setTemplateCode("DIV_SOLARION");
        solarion.setLevel(1);
        solarion.setTier(1);
        solarion.setStars(4);
        solarion.setShards(300);
        solarion = heroRepo.save(solarion);

        JsonNode state10 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        JsonNode aw10 = findHero(state10, tohka.getId()).get("awakening");
        assertTrue(aw10.get("canAwakenFurther").asBoolean());
        assertEquals(11, aw10.get("nextStars").asInt());
        assertEquals("Trăng Khuyết 1", aw10.get("nextStarLabel").asText());
        assertEquals(270, aw10.get("nextMaxLevel").asInt());
        assertEquals(200L, aw10.get("stoneCost").asLong());
        assertEquals(50, aw10.get("atkBonusPct").asInt());

        long stonesBefore = state10.get("profile").get("breakthroughStones").asLong();
        AwakeningRequest reqMoon1 = new AwakeningRequest(
                false, List.of(), List.of(solarion.getId(), solarion.getId(), solarion.getId())
        );
        mockMvc.perform(post("/api/heroes/" + tohka.getId() + "/awaken")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqMoon1))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars").value(11))
                .andExpect(jsonPath("$.awakening.currentStarLabel").value("Trăng Khuyết 1"))
                .andExpect(jsonPath("$.awakening.nextStarLabel").value("Trăng Khuyết 2"));

        JsonNode afterMoon1 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertEquals(stonesBefore - 200L, afterMoon1.get("profile").get("breakthroughStones").asLong(),
                "10★ -> Trăng Khuyết 1 must deduct 200 breakthrough stones");

        // 2. 15★ (Trăng Khuyết 5) -> 16★ (Mặt Trời 1): needs 3 self copies (150 shards), partner, 4 faction fodders, 900 stones
        HeroInstance reloaded = heroRepo.findById(tohka.getId()).orElseThrow();
        reloaded.setStars(15);
        reloaded.setShards(150);
        heroRepo.save(reloaded);

        JsonNode state15 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        JsonNode aw15 = findHero(state15, tohka.getId()).get("awakening");
        assertEquals("Trăng Khuyết 5", aw15.get("currentStarLabel").asText());
        assertEquals("Mặt Trời 1", aw15.get("nextStarLabel").asText());
        assertEquals(375, aw15.get("nextMaxLevel").asInt());
        assertEquals(7, aw15.get("nextSkillLevel").asInt());
        assertEquals(900L, aw15.get("stoneCost").asLong());

        AwakeningRequest reqSun1 = new AwakeningRequest(
                false, List.of(), List.of(solarion.getId(), solarion.getId(), solarion.getId(), solarion.getId())
        );
        mockMvc.perform(post("/api/heroes/" + tohka.getId() + "/awaken")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqSun1))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stars").value(16))
                .andExpect(jsonPath("$.skillLevel").value(7))
                .andExpect(jsonPath("$.awakening.currentStarLabel").value("Mặt Trời 1"));

        // 3. 20★ (Mặt Trời 5): max cap reached (Lv.500, Skill Lv.9, further awaken blocked)
        HeroInstance maxed = heroRepo.findById(tohka.getId()).orElseThrow();
        maxed.setStars(20);
        heroRepo.save(maxed);

        JsonNode state20 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        JsonNode aw20 = findHero(state20, tohka.getId()).get("awakening");
        assertFalse(aw20.get("canAwakenFurther").asBoolean());
        assertEquals("Mặt Trời 5", aw20.get("currentStarLabel").asText());
        assertEquals(500, aw20.get("currentMaxLevel").asInt());
        assertEquals(9, aw20.get("currentSkillLevel").asInt());

        mockMvc.perform(post("/api/heroes/" + tohka.getId() + "/awaken")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqSun1))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());
    }

    private JsonNode findHero(JsonNode stateJson, long heroId) {
        long playerId = stateJson.get("profile").get("id").asLong();
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        HeroInstance hero = heroRepo.findById(heroId)
                .orElseThrow(() -> new AssertionError("Hero #" + heroId + " not found"));
        return objectMapper.valueToTree(heroService.toDto(hero, profile));
    }
}
