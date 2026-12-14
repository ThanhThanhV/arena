package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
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
class TalentSystemTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();

    @Test
    void talentItemEquipThreeToOneMergeUnequipAndCraftWorkflow() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Load initial state: starter talent items + 19 catalog entries
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talentCatalog", hasSize(19)))
                .andExpect(jsonPath("$.talentItems", hasSize(greaterThanOrEqualTo(6))))
                .andExpect(jsonPath("$.profile.talentEssence", greaterThan(0)))
                .andReturn();
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());

        JsonNode heroNode = stateJson.get("heroes").get(0);
        long heroId = heroNode.get("id").asLong();
        int stars = heroNode.get("stars").asInt();

        // Star up to 5★ so Slot 0 is unlocked, Slot 1 (7★) stays locked
        while (stars < 5) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            MvcResult su = mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk())
                    .andReturn();
            stars = objectMapper.readTree(su.getResponse().getContentAsString()).get("stars").asInt();
        }

        // Craft 3× DIVINE_BODY Grade 1 items to guarantee we have plenty of copies
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "DIVINE_BODY")
                        .param("count", "3")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)));

        JsonNode afterCraft = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        List<Long> divineLv1Ids = findUnequippedTalentIds(afterCraft, "DIVINE_BODY", 1);
        assertTrue(divineLv1Ids.size() >= 3, "Should have at least 3 unequipped DIVINE_BODY Lv.1 items");
        long equippedItemId = divineLv1Ids.get(0);

        // Slot 1 (7★) must reject equip at 5★
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/1/equip")
                        .param("talentItemId", String.valueOf(equippedItemId))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Equip DIVINE_BODY Lv.1 onto Slot 0 -> HP & combatPower increase
        JsonNode beforeHero = findHeroNode(afterCraft, heroId);
        long hpBefore = beforeHero.get("stats").get("hp").asLong();
        long pwrBefore = beforeHero.get("stats").get("combatPower").asLong();

        MvcResult equipRes = mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(equippedItemId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talents[0].equipped").value(true))
                .andExpect(jsonPath("$.talents[0].itemId").value(equippedItemId))
                .andExpect(jsonPath("$.talents[0].talentCode").value("DIVINE_BODY"))
                .andExpect(jsonPath("$.talents[0].grade").value(1))
                .andExpect(jsonPath("$.talents[0].canMerge").value(true))
                .andReturn();
        JsonNode equippedHero = objectMapper.readTree(equipRes.getResponse().getContentAsString());
        long hpGrade1 = equippedHero.get("stats").get("hp").asLong();
        assertTrue(hpGrade1 > hpBefore);
        assertTrue(equippedHero.get("stats").get("combatPower").asLong() > pwrBefore);

        // Cross-hero equip guard: equipping an item already worn by hero #1 onto hero #2 must return 409 Conflict
        if (afterCraft.get("heroes").size() >= 2) {
            long secondHeroId = afterCraft.get("heroes").get(1).get("id").asLong();
            int secondStars = afterCraft.get("heroes").get(1).get("stars").asInt();
            while (secondStars < 5) {
                mockMvc.perform(post("/api/heroes/" + secondHeroId + "/buy-shards").with(csrf()).session(session))
                        .andExpect(status().isOk());
                mockMvc.perform(post("/api/heroes/" + secondHeroId + "/buy-shards").with(csrf()).session(session))
                        .andExpect(status().isOk());
                MvcResult su2 = mockMvc.perform(post("/api/heroes/" + secondHeroId + "/star-up").with(csrf()).session(session))
                        .andExpect(status().isOk())
                        .andReturn();
                secondStars = objectMapper.readTree(su2.getResponse().getContentAsString()).get("stars").asInt();
            }
            mockMvc.perform(post("/api/heroes/" + secondHeroId + "/talents/0/equip")
                            .param("talentItemId", String.valueOf(equippedItemId))
                            .with(csrf()).session(session))
                    .andExpect(status().isConflict());
        }

        // Merge 3-to-1 on the equipped item (consumes 2 unequipped Lv.1 copies -> equipped item becomes Grade 2!)
        int totalBeforeMerge = afterCraft.get("talentItems").size();
        mockMvc.perform(post("/api/talents/" + equippedItemId + "/merge").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mergedCount").value(1))
                .andExpect(jsonPath("$.resultItem.id").value(equippedItemId))
                .andExpect(jsonPath("$.resultItem.grade").value(2))
                .andExpect(jsonPath("$.resultItem.equippedHeroId").value(heroId));

        JsonNode afterMerge = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertEquals(totalBeforeMerge - 2, afterMerge.get("talentItems").size(), "3-to-1 merge must consume exactly 2 fodder copies");
        long hpGrade2 = findHeroNode(afterMerge, heroId).get("stats").get("hp").asLong();
        assertTrue(hpGrade2 > hpGrade1, "Upgrading equipped DIVINE_BODY from Lv.1 to Lv.2 must increase HP");

        // Star up to 7★ and confirm equipping a second DIVINE_BODY in Slot 1 is blocked
        while (stars < 7) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            MvcResult su = mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk())
                    .andReturn();
            stars = objectMapper.readTree(su.getResponse().getContentAsString()).get("stars").asInt();
        }
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "DIVINE_BODY")
                        .param("count", "1")
                        .with(csrf()).session(session))
                .andExpect(status().isOk());
        JsonNode withExtraDivine = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        long dupDivineId = findUnequippedTalentIds(withExtraDivine, "DIVINE_BODY", 1).get(0);
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/1/equip")
                        .param("talentItemId", String.valueOf(dupDivineId))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Unequip Slot 0 returns Grade 2 DIVINE_BODY intact to inventory
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/unequip").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talents[0].equipped").value(false));

        JsonNode afterUnequip = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        List<Long> divineLv2Ids = findUnequippedTalentIds(afterUnequip, "DIVINE_BODY", 2);
        assertTrue(divineLv2Ids.contains(equippedItemId), "Unequipped Grade 2 item must be back in inventory");

        // Craft 3× SWIFT_WIND Lv.1 and test merge-all
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "SWIFT_WIND")
                        .param("count", "3")
                        .with(csrf()).session(session))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/talents/merge-all").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mergedCount", greaterThanOrEqualTo(1)));
    }

    @Test
    void combatTalentsTriggerInSimulation() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        HeroStatsDto pStats = new HeroStatsDto(12_000, 3_000, 200, 200, 0.25, 10_000);
        HeroStatsDto eStats = new HeroStatsDto(50_000, 18_000, 200, 120, 0.0, 20_000);

        CombatUnit pUnit = new CombatUnit(
                "P_0", true, 0, kael, 30, 1, false, pStats,
                Map.of(TalentCode.AEGIS_WARD, 4, TalentCode.LIFE_STEAL, 4, TalentCode.RESURRECTION, 4)
        );
        CombatUnit eUnit = new CombatUnit(
                "E_0", false, 0, bram, 30, 1, false, eStats,
                Map.of(TalentCode.THORNS_REFLECT, 4)
        );

        BattleReportDto report = combatEngine.simulate(
                1, "T-1", "Talent Test", "academy_courtyard",
                List.of(pUnit), List.of(eUnit), none, none, 42L
        );

        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER
                && "Hộ Thuẫn".equals(e.skillName()) && e.appliedStatus() == StatusEffectType.SHIELD));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "Hút Máu".equals(e.skillName())));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && "Phản Chấn".equals(e.skillName())));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "Hồi Sinh".equals(e.skillName())));
    }

    @Test
    void ironWallReducesDirectDamageAndComboStrikeTriggers() {
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        HeroStatsDto atkStats = new HeroStatsDto(30_000, 5_000, 300, 180, 0.0, 15_000);
        HeroStatsDto defStats = new HeroStatsDto(40_000, 1_500, 600, 100, 0.0, 15_000);

        // Same seed, compare first direct damage dealt to defender with vs without IRON_WALL Grade 4 (-22%)
        BattleReportDto baseline = combatEngine.simulate(
                1, "T-IW-0", "No Iron Wall", "academy_courtyard",
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, atkStats, Map.of())),
                List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, defStats, Map.of())),
                none, none, 99L
        );
        BattleReportDto withIronWall = combatEngine.simulate(
                1, "T-IW-1", "With Iron Wall", "academy_courtyard",
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, atkStats, Map.of())),
                List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, defStats, Map.of(TalentCode.IRON_WALL, 4))),
                none, none, 99L
        );

        long dmgBase = baseline.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0)
                .findFirst().orElseThrow().amount();
        long dmgMitigated = withIronWall.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0)
                .findFirst().orElseThrow().amount();
        assertTrue(dmgMitigated < dmgBase, "IRON_WALL Grade 4 must reduce direct damage taken (" + dmgMitigated + " vs " + dmgBase + ")");

        // Also verify ARMOR_PIERCE increases damage dealt against high DEF target
        BattleReportDto withPierce = combatEngine.simulate(
                1, "T-AP-1", "With Armor Pierce", "academy_courtyard",
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, atkStats, Map.of(TalentCode.ARMOR_PIERCE, 4, TalentCode.COMBO_STRIKE, 4))),
                List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, defStats, Map.of())),
                none, none, 99L
        );
        long dmgPierced = withPierce.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0)
                .findFirst().orElseThrow().amount();
        assertTrue(dmgPierced > dmgBase, "ARMOR_PIERCE Grade 4 must increase direct damage dealt (" + dmgPierced + " vs " + dmgBase + ")");
        assertTrue(withPierce.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && "Liên Kích".equals(e.skillName())),
                "COMBO_STRIKE Grade 4 should trigger Liên Kích across combat rounds");
    }

    @Test
    void extendedAttributesExposedInStateAndDodgeWorksInCombat() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.heroes[0].stats.critDamage", greaterThanOrEqualTo(1.5)))
                .andExpect(jsonPath("$.heroes[0].stats.accuracy", greaterThanOrEqualTo(1.0)))
                .andExpect(jsonPath("$.heroes[0].stats.dodge", greaterThan(0.0)))
                .andExpect(jsonPath("$.heroes[0].stats.effectResist", greaterThan(0.0)))
                .andReturn();
        assertNotNull(stateRes.getResponse().getContentAsString());

        // Combat Dodge verification: target with 35% dodge vs attacker with 100% accuracy
        HeroTemplate kael = catalog.getHero("SCI_KAEL");
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);
        HeroStatsDto atkStats = new HeroStatsDto(40_000, 1_500, 300, 150, 0.10,
                0.0, 1.50, 1.00, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 10_000);
        HeroStatsDto dodgyStats = new HeroStatsDto(40_000, 1_500, 300, 120, 0.10,
                0.10, 1.50, 1.00, 0.35, 0.0, 0.0, 0.10, 0.0, 0.10, 0.0, 0.0, 10_000);
        BattleReportDto report = combatEngine.simulate(
                1, "T-DODGE", "Dodge Test", "academy_courtyard",
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, atkStats, Map.of())),
                List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, dodgyStats, Map.of())),
                none, none, 7L
        );
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && "Né tránh".equals(e.skillName())),
                "Target with 35% dodge should trigger Né tránh during combat");

        // Equip newly added extended-attribute talent (PHANTOM_STEP -> dodge, DAMAGE_AMP -> damageBonus)
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        JsonNode heroNode = stateJson.get("heroes").get(0);
        long heroId = heroNode.get("id").asLong();
        double dodgeBefore = heroNode.get("stats").get("dodge").asDouble();
        List<Long> phantomIds = findUnequippedTalentIds(stateJson, "PHANTOM_STEP", 1);
        assertFalse(phantomIds.isEmpty(), "Starter inventory in test mode must include PHANTOM_STEP");

        int stars = heroNode.get("stars").asInt();
        while (stars < 5) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            MvcResult su = mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk())
                    .andReturn();
            stars = objectMapper.readTree(su.getResponse().getContentAsString()).get("stars").asInt();
        }

        MvcResult eqPhantom = mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(phantomIds.get(0)))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andReturn();
        double dodgeAfter = objectMapper.readTree(eqPhantom.getResponse().getContentAsString())
                .get("stats").get("dodge").asDouble();
        assertTrue(dodgeAfter > dodgeBefore, "Equipping PHANTOM_STEP must increase hero dodge stat (" + dodgeAfter + " vs " + dodgeBefore + ")");
    }

    @Test
    void quickMergeSupportsCategoryMaxGradeFilterAndSingleItemCascade() throws Exception {
        MockHttpSession session = new MockHttpSession();

        JsonNode init = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString()
        );
        long heroId = init.get("heroes").get(0).get("id").asLong();
        int stars = init.get("heroes").get(0).get("stars").asInt();
        while (stars < 5) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session)).andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session)).andExpect(status().isOk());
            MvcResult su = mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk()).andReturn();
            stars = objectMapper.readTree(su.getResponse().getContentAsString()).get("stars").asInt();
        }

        // 1. Filtered merge-all: category=UTILITY, maxTargetGrade=2 -> only UTILITY items merge to Grade 2; DEFENSE stays Grade 1
        mockMvc.perform(post("/api/talents/merge-all")
                        .param("category", "UTILITY")
                        .param("maxTargetGrade", "2")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mergedCount", greaterThanOrEqualTo(5)));

        JsonNode afterUtilMerge = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertFalse(findUnequippedTalentIds(afterUtilMerge, "SWIFT_WIND", 2).isEmpty(), "UTILITY talent SWIFT_WIND must merge to Grade 2");
        assertTrue(findUnequippedTalentIds(afterUtilMerge, "SWIFT_WIND", 3).isEmpty(), "maxTargetGrade=2 must cap merges at Grade 2");
        assertEquals(6, findUnequippedTalentIds(afterUtilMerge, "IRON_WALL", 1).size(), "DEFENSE talent IRON_WALL must remain untouched at Grade 1");

        // 2. Single-item cascade quick-merge on equipped DAMAGE_AMP: equip 1 Lv.1, add 3 more Lv.1 (total 8 in bag) -> 1 click jumps Grade 1 -> Grade 3!
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "DAMAGE_AMP")
                        .param("count", "3")
                        .with(csrf()).session(session))
                .andExpect(status().isOk());
        JsonNode beforeCascade = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        List<Long> dmgAmpLv1 = findUnequippedTalentIds(beforeCascade, "DAMAGE_AMP", 1);
        assertEquals(9, dmgAmpLv1.size(), "Should have 9 unequipped DAMAGE_AMP Lv.1 (6 starter + 3 crafted)");
        long equippedDmgAmpId = dmgAmpLv1.get(0);

        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(equippedDmgAmpId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/talents/" + equippedDmgAmpId + "/quick-merge").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mergedCount").value(4))
                .andExpect(jsonPath("$.resultItem.id").value(equippedDmgAmpId))
                .andExpect(jsonPath("$.resultItem.grade").value(3))
                .andExpect(jsonPath("$.resultItem.equippedHeroId").value(heroId));

        JsonNode afterCascade = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        assertTrue(findUnequippedTalentIds(afterCascade, "DAMAGE_AMP", 1).isEmpty(),
                "All 8 unequipped Lv.1 fodders must be cascaded into Grade 3 target");
        assertEquals(3, findHeroNode(afterCascade, heroId).get("talents").get(0).get("grade").asInt());
    }

    @Test
    void sigilEquipReforgeSynthesizeCraftAndUnequipWorkflow() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Starter state contains 14 sigils in test mode (6 GREEN, 3 BLUE, 3 PURPLE, 1 RED, 1 GOLD)
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigils", hasSize(14)))
                .andReturn();
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());

        JsonNode heroNode = stateJson.get("heroes").get(0);
        long heroId = heroNode.get("id").asLong();
        int stars = heroNode.get("stars").asInt();
        while (stars < 5) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session)).andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session)).andExpect(status().isOk());
            MvcResult su = mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk()).andReturn();
            stars = objectMapper.readTree(su.getResponse().getContentAsString()).get("stars").asInt();
        }

        // Find starter PURPLE sigil (which has 2 other PURPLE fodders in bag) & GOLD sigil (max grade, 2 skills)
        long purpleSigilId = -1;
        long goldSigilId = -1;
        for (JsonNode sg : stateJson.get("sigils")) {
            if ("PURPLE".equals(sg.get("grade").asText()) && purpleSigilId < 0) {
                purpleSigilId = sg.get("id").asLong();
            }
            if ("GOLD".equals(sg.get("grade").asText()) && goldSigilId < 0) {
                goldSigilId = sg.get("id").asLong();
                assertFalse(sg.get("skill2Code").isNull(), "GOLD sigil must have 2 skills");
            }
        }
        assertTrue(purpleSigilId > 0 && goldSigilId > 0);

        // Slot 1 (9★) must reject at 5★
        mockMvc.perform(post("/api/heroes/" + heroId + "/sigils/1/equip")
                        .param("sigilId", String.valueOf(goldSigilId))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Equip GOLD sigil on Slot 0 -> combatPower increases & equipped slot populated
        JsonNode beforeEquip = findHeroNode(
                objectMapper.readTree(mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()),
                heroId
        );
        long pwrBefore = beforeEquip.get("stats").get("combatPower").asLong();

        MvcResult eqRes = mockMvc.perform(post("/api/heroes/" + heroId + "/sigils/0/equip")
                        .param("sigilId", String.valueOf(goldSigilId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigils[0].equipped").value(true))
                .andExpect(jsonPath("$.sigils[0].sigil.id").value(goldSigilId))
                .andReturn();
        assertTrue(objectMapper.readTree(eqRes.getResponse().getContentAsString()).get("stats").get("combatPower").asLong() > pwrBefore);

        // Reforge equipped GOLD sigil -> creates pending preview without overwriting active skills yet, pity 0 -> 1/25
        MvcResult refRes1 = mockMvc.perform(post("/api/sigils/" + goldSigilId + "/reforge").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.reforgePity").value(1))
                .andExpect(jsonPath("$.sigil.reforgePityMax").value(25))
                .andExpect(jsonPath("$.sigil.pendingReforge.skill1Code", notNullValue()))
                .andExpect(jsonPath("$.sigil.pendingReforge.skill2Code", notNullValue()))
                .andReturn();
        assertNotNull(refRes1);

        // Lucky reforge -> pity increments by +2 (1 -> 3/25)
        MvcResult refLucky = mockMvc.perform(post("/api/sigils/" + goldSigilId + "/reforge")
                        .param("lucky", "true")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.reforgePity").value(3))
                .andExpect(jsonPath("$.sigil.pendingReforge.sigilType", notNullValue()))
                .andReturn();
        JsonNode luckyPending = objectMapper.readTree(refLucky.getResponse().getContentAsString()).get("sigil").get("pendingReforge");
        String expectedType = luckyPending.get("sigilType").asText();
        String expectedSkill1 = luckyPending.get("skill1Code").asText();

        // Save pending reforge -> commits pending type & skills to active and clears pendingReforge
        mockMvc.perform(post("/api/sigils/" + goldSigilId + "/save-reforge").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.sigilType").value(expectedType))
                .andExpect(jsonPath("$.sigil.skill1Code").value(expectedSkill1))
                .andExpect(jsonPath("$.sigil.pendingReforge").value(nullValue()));

        // Synthesize 3x PURPLE of the SAME sigilType (CRIT) -> 1x RED (unlocks skill2Code)
        mockMvc.perform(post("/api/sigils/" + purpleSigilId + "/synthesize").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.grade").value("RED"))
                .andExpect(jsonPath("$.sigil.skill2Code", notNullValue()));

        // Synthesize GREEN sigil with only 1 copy per sigilType must FAIL (cannot consume different SigilType as fodder!)
        long greenSigilId = -1;
        for (JsonNode sg : stateJson.get("sigils")) {
            if ("GREEN".equals(sg.get("grade").asText())) {
                greenSigilId = sg.get("id").asLong();
                break;
            }
        }
        assertTrue(greenSigilId > 0);
        mockMvc.perform(post("/api/sigils/" + greenSigilId + "/synthesize").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Craft new BLUE SPEED sigil
        mockMvc.perform(post("/api/sigils/craft")
                        .param("sigilType", "SPEED")
                        .param("grade", "BLUE")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.sigilType").value("SPEED"))
                .andExpect(jsonPath("$.sigil.grade").value("BLUE"));

        // Unequip Slot 0 -> returns cleanly to bag
        mockMvc.perform(post("/api/heroes/" + heroId + "/sigils/0/unequip").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigils[0].equipped").value(false));
    }

    @Test
    void relicQuickEquipSetBonusEnhanceStarUpExploreAndShopWorkflow() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.relics", hasSize(14)))
                .andReturn();

        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        JsonNode firstHero = stateJson.get("heroes").get(0);
        long heroId = firstHero.get("id").asLong();
        long pwrBefore = firstHero.get("stats").get("combatPower").asLong();

        // 1. Quick-equip best 4-piece Hoàn mỹ set onto hero -> 4 relics equipped + 4-piece set bonus active + combatPower surges
        MvcResult qRes = mockMvc.perform(post("/api/heroes/" + heroId + "/relics/quick-equip").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equippedRelics", hasSize(4)))
                .andExpect(jsonPath("$.activeRelicSetBonuses[0].fourPieceActive").value(true))
                .andReturn();
        JsonNode heroAfterQuick = objectMapper.readTree(qRes.getResponse().getContentAsString());
        long pwrAfterQuick = heroAfterQuick.get("stats").get("combatPower").asLong();
        assertTrue(pwrAfterQuick > pwrBefore, "Quick-equipping 4-piece Hoàn mỹ Bảo Khí must significantly boost combatPower");

        // 2. Enhance equipped PERFECT relic (+0 -> +1)
        long firstRelicId = heroAfterQuick.get("equippedRelics").get(0).get("id").asLong();
        mockMvc.perform(post("/api/relics/" + firstRelicId + "/enhance").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.relic.enhanceLevel").value(1));

        // 3. Star-up equipped PERFECT CROWN (4★ -> 5★ consuming 1 unequipped SAME-TYPE PERFECT CROWN fodder in bag)
        mockMvc.perform(post("/api/relics/" + firstRelicId + "/star-up").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.relic.stars").value(5));

        // 3b. Star-up equipped PERFECT TOME must FAIL because bag only has PERFECT CHALICE (different slot/type!)
        long tomeRelicId = -1;
        for (JsonNode rl : heroAfterQuick.get("equippedRelics")) {
            if ("TOME".equals(rl.get("slotType").asText())) {
                tomeRelicId = rl.get("id").asLong();
                break;
            }
        }
        assertTrue(tomeRelicId > 0);
        mockMvc.perform(post("/api/relics/" + tomeRelicId + "/star-up").with(csrf()).session(session))
                .andExpect(status().isConflict());

        // 4. Explore Bảo Khí (Thánh Điện Hoàng Kim x5) -> returns 5 new relics
        mockMvc.perform(post("/api/relics/explore")
                        .param("zone", "SANCTUARY")
                        .param("count", "5")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.rewards", hasSize(5)));

        // 5. Shop buy targeted Bảo Khí (STORM_TEMPEST / TOME / LEGENDARY)
        mockMvc.perform(post("/api/relics/shop/buy")
                        .param("setType", "STORM_TEMPEST")
                        .param("slotType", "TOME")
                        .param("grade", "LEGENDARY")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.relic.setType").value("STORM_TEMPEST"))
                .andExpect(jsonPath("$.relic.slotType").value("TOME"))
                .andExpect(jsonPath("$.relic.grade").value("LEGENDARY"));

        // 6. Unequip all relics -> returns cleanly to bag (0 equipped)
        mockMvc.perform(post("/api/heroes/" + heroId + "/relics/unequip-all").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.equippedRelics", hasSize(0)));
    }

    @Test
    void duelDiskLevelUpBreakthroughRotateAppraiseAndMonsterUpgradeWorkflow() throws Exception {
        MockHttpSession session = new MockHttpSession();
        mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.duelDisk.level").value(30))
                .andExpect(jsonPath("$.duelDisk.tier").value(2))
                .andExpect(jsonPath("$.duelDisk.inheritancePct").value(15))
                .andExpect(jsonPath("$.duelDisk.slots", hasSize(4)))
                .andExpect(jsonPath("$.duelDisk.slots[0].monster.code").value("RA_PHOENIX"))
                .andExpect(jsonPath("$.duelDisk.monsters", hasSize(8)));

        // 1. Level up +5 (30 -> 35)
        mockMvc.perform(post("/api/duel-disk/level-up").param("times", "5").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.duelDisk.level").value(35));

        // 2. Rotate skill order -> Slot 0 becomes DARK_MAGICIAN
        mockMvc.perform(post("/api/duel-disk/rotate-skills").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.duelDisk.slots[0].monster.code").value("DARK_MAGICIAN"));

        // 3. Deploy RA_PHOENIX back to Slot 0 (swaps cleanly with Slot 3)
        mockMvc.perform(post("/api/duel-disk/slots/0").param("monsterCode", "RA_PHOENIX").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.duelDisk.slots[0].monster.code").value("RA_PHOENIX"));

        // 4. Appraise x5 -> returns 5 drops
        mockMvc.perform(post("/api/duel-disk/appraise").param("count", "5").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.drops", hasSize(5)));

        // 5. Level up to tier 2 cap (60) then breakthrough -> tier 3 (inheritance 20%)
        for (int i = 0; i < 3; i++) {
            mockMvc.perform(post("/api/duel-disk/level-up").param("times", "10").with(csrf()).session(session))
                    .andExpect(status().isOk());
        }
        mockMvc.perform(post("/api/duel-disk/breakthrough").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.duelDisk.tier").value(3))
                .andExpect(jsonPath("$.duelDisk.inheritancePct").value(20));

        // 6. Battle World Boss (guaranteed multi-round fight) -> verify DUEL_DISK_SKILL fires in battle report & rotates monsters!
        MvcResult bossRes = mockMvc.perform(post("/api/pve/boss/battle").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode bossEvents = objectMapper.readTree(bossRes.getResponse().getContentAsString())
                .get("report").get("events");
        int duelEventCount = 0;
        boolean sawRaRound1 = false;
        boolean sawDarkMagician = false;
        int firstDuelR1Idx = -1;
        int firstHeroActionR1Idx = -1;
        for (int i = 0; i < bossEvents.size(); i++) {
            JsonNode ev = bossEvents.get(i);
            String type = ev.get("type").asText();
            int round = ev.get("round").asInt();
            if ("DUEL_DISK_SKILL".equals(type)) {
                duelEventCount++;
                String actor = ev.get("actorUnitId").asText("");
                if ("DUEL:RA_PHOENIX".equals(actor) && round == 1) {
                    sawRaRound1 = true;
                    if (firstDuelR1Idx < 0) firstDuelR1Idx = i;
                }
                if ("DUEL:DARK_MAGICIAN".equals(actor)) sawDarkMagician = true;
            } else if (round == 1 && firstHeroActionR1Idx < 0
                    && ("BASIC_ATTACK".equals(type) || "ACTIVE_SKILL".equals(type) || "ULTIMATE".equals(type))) {
                firstHeroActionR1Idx = i;
            }
        }
        assertTrue(duelEventCount > 0, "Duel Disk must cast DUEL_DISK_SKILL events during combat");
        assertTrue(sawRaRound1, "Round 1 must cast Slot 0 monster (RA_PHOENIX)");
        assertTrue(sawDarkMagician, "Subsequent round must rotate to DARK_MAGICIAN");
        assertTrue(firstDuelR1Idx >= 0 && firstHeroActionR1Idx > firstDuelR1Idx,
                "Duel Disk must trigger at the START of each round BEFORE hero turns!");
    }

    private JsonNode findHeroNode(JsonNode stateJson, long heroId) {
        for (JsonNode h : stateJson.get("heroes")) {
            if (h.get("id").asLong() == heroId) {
                return h;
            }
        }
        throw new AssertionError("Hero #" + heroId + " not found");
    }

    private List<Long> findUnequippedTalentIds(JsonNode stateJson, String code, int grade) {
        List<Long> ids = new ArrayList<>();
        for (JsonNode ti : stateJson.get("talentItems")) {
            if (ti.get("equippedHeroId").isNull()
                    && code.equals(ti.get("talentCode").asText())
                    && ti.get("grade").asInt() == grade) {
                ids.add(ti.get("id").asLong());
            }
        }
        return ids;
    }
}
