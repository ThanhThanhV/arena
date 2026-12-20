package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalResonanceStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroLiberationService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.ResonanceService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f20_resonance_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F20OriginalResonanceIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalEquipmentInstanceRepository equipRepo;
    @Autowired private OriginalEquipmentCatalog equipmentCatalog;
    @Autowired private OriginalResonanceStateRepository resonanceStateRepo;
    @Autowired private ResonanceSlotRepository resonanceSlotRepo;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private ResonanceService resonanceService;
    @Autowired private OriginalHeroLiberationService liberationService;
    @Autowired private GuestCleanupService guestCleanupService;

    @Test
    void fullResonanceAmplificationCooldownEquipInheritanceLiberationAndCleanup() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        long playerId = mapper.readTree(stateRes.getResponse().getContentAsString()).path("profile").path("id").asLong();

        // Prepare player Lv.180 + ample resources (1014 Resonance Stones, 1171 Inherit Crystals, 1001 Stones, Gold, EXP, Gems)
        PlayerProfile me = playerRepo.findById(playerId).orElseThrow();
        me.setPlayerLevel(180);
        me.setGems(10_000L);
        me.setGold(500_000_000L);
        me.setHeroExp(500_000_000L);
        me.setBreakthroughStones(500_000L);
        playerRepo.save(me);
        rewardService.addStack(playerId, 1014, 10_000L); // Đá Cộng Hưởng
        rewardService.addStack(playerId, 1171, 50L);     // Thủy Tinh Kế Thừa

        // Seed 6 pillars (13★ Lv.340) + 2 trainees (11★ Lv.1 & 5★ Lv.1)
        heroRepo.deleteByPlayerId(playerId);
        long[] pillarIds = {11512L, 11513L, 11514L, 21512L, 22513L, 31510L};
        List<OriginalHeroInstance> pillars = new ArrayList<>();
        for (long hid : pillarIds) {
            OriginalHeroInstance h = new OriginalHeroInstance();
            h.setPlayerId(playerId);
            h.setOriginalHeroId(hid);
            h.setLevel(340);
            h.setBreakthrough(12);
            h.setStars(13);
            h.setShards(0);
            pillars.add(heroRepo.save(h));
        }
        OriginalHeroInstance child11 = new OriginalHeroInstance();
        child11.setPlayerId(playerId);
        child11.setOriginalHeroId(31511L);
        child11.setLevel(1);
        child11.setBreakthrough(0);
        child11.setStars(11);
        child11.setShards(0);
        child11 = heroRepo.save(child11);

        OriginalHeroInstance trainee5 = new OriginalHeroInstance();
        trainee5.setPlayerId(playerId);
        trainee5.setOriginalHeroId(12516L);
        trainee5.setLevel(1);
        trainee5.setBreakthrough(0);
        trainee5.setStars(5);
        trainee5.setShards(0);
        trainee5 = heroRepo.save(trainee5);

        // 1. Overview before amplify: 6 pillars at Lv.340 -> canAmplify=true
        JsonNode ov = getJson(session, "/api/resonance");
        assertEquals(340, ov.path("resonanceLevel").asInt());
        assertFalse(ov.path("amplified").asBoolean());
        assertTrue(ov.path("canAmplify").asBoolean());
        assertTrue(ov.path("nextSlotStoneCost").asInt() > 0);

        // 2. Assign slot 0, preview-remove, remove -> enters 24h CD, blocks immediate reassign (409), clean-cd (100 KC) clears CD
        JsonNode assigned = postJson(session, "/api/resonance/slots/0/assign?instanceId=" + trainee5.getId());
        assertEquals(1, assigned.path("usedSlots").asInt());
        assertTrue(resonanceService.isHeroInResonance(playerId, trainee5.getId()));

        JsonNode preview = getJson(session, "/api/resonance/slots/0/remove-preview");
        assertEquals(1, preview.path("restoredBaseLevel").asInt());
        assertEquals(86400L, preview.path("cooldownSeconds").asLong());

        JsonNode removed = deleteJson(session, "/api/resonance/slots/0");
        assertTrue(removed.path("slots").get(0).path("cooldownRemainingSeconds").asLong() > 0);
        mockMvc.perform(post("/api/resonance/slots/0/assign?instanceId=" + trainee5.getId()).session(session).with(csrf()))
                .andExpect(status().isConflict());

        long gemsBeforeCd = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode cleaned = postJson(session, "/api/resonance/slots/0/clean-cd");
        assertEquals(0L, cleaned.path("slots").get(0).path("cooldownRemainingSeconds").asLong());
        assertEquals(gemsBeforeCd - 100L, playerRepo.findById(playerId).orElseThrow().getGems());

        // 3. Unlock slot 7 using Đá Cộng Hưởng (1014, useGems=false) -> gems unchanged, unlockedSlots=7
        long gemsBeforeUnlock = playerRepo.findById(playerId).orElseThrow().getGems();
        JsonNode unlocked = postJson(session, "/api/resonance/slots/unlock?useGems=false");
        assertEquals(7, unlocked.path("unlockedSlots").asInt());
        assertEquals(gemsBeforeUnlock, playerRepo.findById(playerId).orElseThrow().getGems());

        // 4. Activate Tăng Biên Độ (340 -> 440) -> amplified=true, amplifiedLevel=340, levelUp -> 341
        JsonNode amp = postJson(session, "/api/resonance/amplify");
        assertTrue(amp.path("amplified").asBoolean());
        assertEquals(340, amp.path("amplifiedLevel").asInt());
        assertTrue(amp.path("maxAmplifiedLevel").asInt() > 340, "6x 13★ heroes raise max amplified cap above 340");

        JsonNode leveled = postJson(session, "/api/resonance/level-up");
        assertEquals(341, leveled.path("amplifiedLevel").asInt());

        // F12 integration: Liberation must read amplifiedLevel (341), NOT pillar base level 1!
        JsonNode libStatus = getJson(session, "/api/original-heroes/liberation/" + pillars.get(0).getId() + "/next");
        assertEquals(341, libStatus.path("resonanceLevel").asInt(), "F12 must read amplified Resonance level 341");

        // History (RESONATE_HISTORY) lists 6x 13★ heroes (+4 cap each = +24)
        JsonNode hist = getJson(session, "/api/resonance/history");
        assertTrue(hist.path("amplified").asBoolean());
        assertEquals(341, hist.path("currentLevel").asInt());
        assertEquals(6, hist.path("count13PlusStar").asInt());
        assertEquals(24, hist.path("totalBonusLevels").asInt());

        // 5. Tab 2 — Kế Thừa Trang Bị (Luật 108): assign parent (13★), assign child 1 (11★), unlock child 2 (1171), detail & toggle
        int qualEquipConfigId = equipmentCatalog.getAll().stream()
                .filter(ResonanceService::isQualifyingEquipment)
                .findFirst()
                .orElseThrow()
                .configId();
        OriginalEquipmentInstance eq = new OriginalEquipmentInstance();
        eq.setPlayerId(playerId);
        eq.setConfigId(qualEquipConfigId);
        eq.setEquippedOriginalHeroInstanceId(pillars.get(0).getId());
        eq.setEquippedSlotIndex(0);
        equipRepo.save(eq);

        JsonNode eqOv = getJson(session, "/api/resonance/equip");
        assertEquals(6, eqOv.path("groups").size());
        assertEquals(50L, eqOv.path("playerInheritCrystals").asLong());

        JsonNode withParent = postJson(session, "/api/resonance/equip/groups/1/parent?instanceId=" + pillars.get(0).getId());
        assertEquals(pillars.get(0).getId().longValue(), withParent.path("groups").get(0).path("parentHero").path("instanceId").asLong());

        JsonNode withChild = postJson(session, "/api/resonance/equip/groups/1/children/1?instanceId=" + child11.getId());
        assertEquals(1, withChild.path("activeChildCount").asInt());

        // Unlock child slot #2 using Thủy Tinh Kế Thừa (1171)
        JsonNode unlockedChild2 = postJson(session, "/api/resonance/equip/groups/1/children/2/unlock");
        assertTrue(unlockedChild2.path("groups").get(0).path("children").get(1).path("unlocked").asBoolean());
        assertTrue(unlockedChild2.path("playerInheritCrystals").asLong() < 50L);

        // Detail endpoint (UIResonanceShow) + toggle (PUT /toggle) + I2/I3 resolveInheritedLoadout
        JsonNode detailBefore = getJson(session, "/api/resonance/equip/groups/1/children/1/detail");
        assertEquals(pillars.get(0).getId().longValue(), detailBefore.path("parentHeroInstanceId").asLong());
        assertEquals(child11.getId().longValue(), detailBefore.path("childHeroInstanceId").asLong());
        assertTrue(detailBefore.path("inheritRune").asBoolean());
        assertEquals(1, detailBefore.path("equips").size());
        assertTrue(detailBefore.path("equips").get(0).path("inherited").asBoolean());
        var overlay = resonanceService.resolveInheritedLoadout(playerId, child11.getId());
        assertNotNull(overlay);
        assertEquals(1, overlay.equips().size());

        mockMvc.perform(put("/api/resonance/equip/groups/1/children/1/toggle?inheritRune=false&inheritTreasure=false")
                        .session(session).with(csrf()))
                .andExpect(status().isOk());
        JsonNode detailAfter = getJson(session, "/api/resonance/equip/groups/1/children/1/detail");
        assertFalse(detailAfter.path("inheritRune").asBoolean());
        assertFalse(detailAfter.path("inheritTreasure").asBoolean());

        // Lineup conflict (Luật 108 #1): parent & child cannot deploy in same single-team formation
        assertNotNull(resonanceService.findInheritLineupConflict(playerId, Set.of(pillars.get(0).getId(), child11.getId())));

        // I13: releasing hero removes child from inheritance cleanly
        resonanceService.releaseHeroFromEquipInheritance(playerId, child11.getId());
        assertNull(resonanceService.findInheritLineupConflict(playerId, Set.of(pillars.get(0).getId(), child11.getId())));

        // 6. I10: GuestCleanupService removes resonance_slots & original_resonance_states
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(resonanceStateRepo.findByPlayerId(playerId).isEmpty());
        assertTrue(resonanceSlotRepo.findByPlayerIdOrderBySlotIndexAsc(playerId).isEmpty());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(post(url).session(session).with(csrf())).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode deleteJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(delete(url).session(session).with(csrf())).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
