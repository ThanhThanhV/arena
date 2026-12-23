package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.HeroService;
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

    @Autowired
    private HeroInstanceRepository heroRepo;

    @Autowired
    private com.academy.arena.repository.OriginalHeroInstanceRepository originalHeroRepo;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private HeroService heroService;

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();

    @Test
    void talentItemEquipThreeToOneMergeUnequipAndCraftWorkflow() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Load initial state: starter talent items + 48 catalog entries (49 chip gốc, Vật Liên + Pháp Liên gộp) (including ULT_RECAST) + starter ULT_RECAST sigil
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talentCatalog", hasSize(48)))
                .andExpect(jsonPath("$.talentItems", hasSize(greaterThanOrEqualTo(6))))
                .andExpect(jsonPath("$.talentItems[?(@.talentCode == 'ULT_RECAST')]", hasSize(greaterThanOrEqualTo(1))))
                .andExpect(jsonPath("$.sigils[?(@.skill1Code == 'ULT_RECAST' || @.skill2Code == 'ULT_RECAST')]", hasSize(greaterThanOrEqualTo(1))))
                .andExpect(jsonPath("$.profile.talentEssence", greaterThan(0)))
                .andReturn();
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long playerId = stateJson.get("profile").get("id").asLong();
        HeroInstance seeded0 = seedLegacyHero(playerId, "SCI_AEGIS");
        seedLegacyHero(playerId, "CMB_KIRA");

        JsonNode heroNode = findHeroNode(stateJson, seeded0.getId());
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

        // Craft 3× SLUGGISH Grade 1 items to guarantee we have plenty of copies
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "SLUGGISH")
                        .param("count", "3")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(3)));

        JsonNode afterCraft = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        List<Long> divineLv1Ids = findUnequippedTalentIds(afterCraft, "SLUGGISH", 1);
        assertTrue(divineLv1Ids.size() >= 3, "Should have at least 3 unequipped SLUGGISH Lv.1 items");
        long equippedItemId = divineLv1Ids.get(0);

        // Slot 1 (7★) must reject equip at 5★
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/1/equip")
                        .param("talentItemId", String.valueOf(equippedItemId))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Equip SLUGGISH Lv.1 onto Slot 0 -> HP & combatPower increase
        JsonNode beforeHero = findHeroNode(afterCraft, heroId);
        long hpBefore = beforeHero.get("stats").get("hp").asLong();
        long pwrBefore = beforeHero.get("stats").get("combatPower").asLong();

        MvcResult equipRes = mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(equippedItemId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talents[0].equipped").value(true))
                .andExpect(jsonPath("$.talents[0].itemId").value(equippedItemId))
                .andExpect(jsonPath("$.talents[0].talentCode").value("SLUGGISH"))
                .andExpect(jsonPath("$.talents[0].grade").value(1))
                .andExpect(jsonPath("$.talents[0].canMerge").value(true))
                .andReturn();
        JsonNode equippedHero = objectMapper.readTree(equipRes.getResponse().getContentAsString());
        long hpGrade1 = equippedHero.get("stats").get("hp").asLong();
        assertEquals(hpBefore, hpGrade1, "Chậm Chạp chỉ tăng HP khi vào trận, không đổi HP màn tướng");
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
        assertEquals(hpGrade1, hpGrade2, "Nâng Chậm Chạp không đổi HP màn tướng");

        // Star up to 7★ and confirm equipping a second SLUGGISH in Slot 1 is blocked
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
                        .param("talentCode", "SLUGGISH")
                        .param("count", "1")
                        .with(csrf()).session(session))
                .andExpect(status().isOk());
        JsonNode withExtraDivine = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        long dupDivineId = findUnequippedTalentIds(withExtraDivine, "SLUGGISH", 1).get(0);
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/1/equip")
                        .param("talentItemId", String.valueOf(dupDivineId))
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Unequip Slot 0 returns Grade 2 SLUGGISH intact to inventory
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/unequip").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.talents[0].equipped").value(false));

        JsonNode afterUnequip = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString()
        );
        List<Long> divineLv2Ids = findUnequippedTalentIds(afterUnequip, "SLUGGISH", 2);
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
    void decomposeBagTalentsIntoEssenceAndRejectEquipped() throws Exception {
        MockHttpSession session = new MockHttpSession();
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "SACRED_MEND")
                        .param("count", "3")
                        .with(csrf()).session(session))
                .andExpect(status().isOk());

        JsonNode st = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        List<Long> ids = findUnequippedTalentIds(st, "SACRED_MEND", 1);
        assertTrue(ids.size() >= 3);
        long essenceBefore = st.get("profile").get("talentEssence").asLong();
        long shardsBefore = st.get("profile").get("sigilShards").asLong();

        // Tách 2 vật phẩm Cấp I SACRED_MEND (chip gốc 2.000) -> +4.000 Mảnh Ấn Ký; Tinh Hoa không đổi
        mockMvc.perform(post("/api/talents/" + ids.get(0) + "/decompose")
                        .param("count", "2")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.decomposedCount").value(2))
                .andExpect(jsonPath("$.shardsGained").value(4000))
                .andExpect(jsonPath("$.sigilShards").value(shardsBefore + 4000));

        JsonNode after = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        assertEquals(ids.size() - 2, findUnequippedTalentIds(after, "SACRED_MEND", 1).size());
        assertEquals(essenceBefore, after.get("profile").get("talentEssence").asLong(),
                "Tách không được cộng Tinh Hoa Thiên Phú (Tinh Hoa chỉ bán trong Tiệm)");
        assertFalse(findUnequippedTalentIds(after, "SACRED_MEND", 1).contains(ids.get(0)),
                "Vật phẩm được chọn phải bị tách trước");

        // Theo chip gốc: Liên Phát 2.400, Cuồng Bạo 2.200, Sức Sống 2.000; Cấp N = 3^(N-1) × Cấp I
        assertEquals(2_400L, com.academy.arena.service.TalentService.getDecomposeShards(TalentCode.ULT_RECAST, 1));
        assertEquals(2_200L, com.academy.arena.service.TalentService.getDecomposeShards(TalentCode.FURY_CRIT, 1));
        assertEquals(6_000L, com.academy.arena.service.TalentService.getDecomposeShards(TalentCode.SACRED_MEND, 2));
        assertEquals(54_000L, com.academy.arena.service.TalentService.getDecomposeShards(TalentCode.SACRED_MEND, 4));

        // Thiên Phú đang gắn trên tướng không được tách
        long playerId = after.get("profile").get("id").asLong();
        HeroInstance seeded = seedLegacyHero(playerId, "SCI_AEGIS");
        JsonNode heroNode = findHeroNode(after, seeded.getId());
        long heroId = heroNode.get("id").asLong();
        int stars = heroNode.get("stars").asInt();
        while (stars < 5) {
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            mockMvc.perform(post("/api/heroes/" + heroId + "/buy-shards").with(csrf()).session(session))
                    .andExpect(status().isOk());
            stars = objectMapper.readTree(mockMvc.perform(post("/api/heroes/" + heroId + "/star-up").with(csrf()).session(session))
                    .andExpect(status().isOk()).andReturn().getResponse().getContentAsString()).get("stars").asInt();
        }
        long keepId = findUnequippedTalentIds(after, "SACRED_MEND", 1).get(0);
        mockMvc.perform(post("/api/heroes/" + heroId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(keepId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/talents/" + keepId + "/decompose")
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());
    }

    @Test
    void decomposeBagSigilIntoEssence() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult crafted = mockMvc.perform(post("/api/sigils/craft")
                        .param("sigilType", "LIFE")
                        .param("grade", "GREEN")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andReturn();
        long sigilId = objectMapper.readTree(crafted.getResponse().getContentAsString()).get("sigil").get("id").asLong();
        JsonNode before = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        long shardsBefore = before.get("profile").get("sigilShards").asLong();
        long essenceBefore = before.get("profile").get("talentEssence").asLong();

        mockMvc.perform(post("/api/sigils/" + sigilId + "/decompose").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.decomposedCount").value(1))
                .andExpect(jsonPath("$.shardsGained").value(300))
                .andExpect(jsonPath("$.sigilShards").value(shardsBefore + 300));

        JsonNode after = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        for (JsonNode s : after.get("sigils")) {
            assertNotEquals(sigilId, s.get("id").asLong(), "Ấn Ký đã tách phải biến mất");
        }
        assertEquals(essenceBefore, after.get("profile").get("talentEssence").asLong());

        // Bảng phân giải Ấn Ký II..VI của game gốc
        assertEquals(300L, com.academy.arena.service.SigilService.getDecomposeShards(com.academy.arena.domain.enums.SigilGrade.GREEN));
        assertEquals(1_500L, com.academy.arena.service.SigilService.getDecomposeShards(com.academy.arena.domain.enums.SigilGrade.BLUE));
        assertEquals(7_500L, com.academy.arena.service.SigilService.getDecomposeShards(com.academy.arena.domain.enums.SigilGrade.PURPLE));
        assertEquals(50_000L, com.academy.arena.service.SigilService.getDecomposeShards(com.academy.arena.domain.enums.SigilGrade.RED));
        assertEquals(50_000L, com.academy.arena.service.SigilService.getDecomposeShards(com.academy.arena.domain.enums.SigilGrade.GOLD));
    }

    @Test
    void sigilShardsBuyTalentsAndPayForSigilReforge() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode st = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        long shards0 = st.get("profile").get("sigilShards").asLong();
        long gold0 = st.get("profile").get("gold").asLong();
        long essence0 = st.get("profile").get("talentEssence").asLong();
        assertTrue(shards0 > 0, "Test-mode cấp sẵn Mảnh Ấn Ký");

        // Tiệm đổi Thiên Phú bằng Mảnh Ấn Ký: Liên Phát 3.000/cái (giá chip gốc), không tốn Vàng / Tinh Hoa
        mockMvc.perform(post("/api/talents/craft")
                        .param("talentCode", "ULT_RECAST")
                        .param("count", "2")
                        .param("currency", "SIGIL_SHARD")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(2)));
        JsonNode st1 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        assertEquals(shards0 - 6_000L, st1.get("profile").get("sigilShards").asLong());
        assertEquals(gold0, st1.get("profile").get("gold").asLong());
        assertEquals(essence0, st1.get("profile").get("talentEssence").asLong());
        assertEquals(3_000L, com.academy.arena.service.TalentService.getShardPrice(TalentCode.ULT_RECAST));
        assertEquals(2_500L, com.academy.arena.service.TalentService.getShardPrice(TalentCode.SACRED_MEND));
        assertEquals(2_750L, com.academy.arena.service.TalentService.getShardPrice(TalentCode.FURY_CRIT));
        boolean catalogHasShardCost = false;
        for (JsonNode c : st1.get("talentCatalog")) {
            if ("ULT_RECAST".equals(c.get("code").asText())) {
                assertEquals(3_000L, c.get("learnShardCost").asLong());
                catalogHasShardCost = true;
            }
        }
        assertTrue(catalogHasShardCost);

        // Đúc Lại Ấn Ký Lục tốn 150 Mảnh Ấn Ký (bảng gốc), Tinh Hoa không đổi
        MvcResult crafted = mockMvc.perform(post("/api/sigils/craft")
                        .param("sigilType", "ATTACK")
                        .param("grade", "GREEN")
                        .with(csrf()).session(session))
                .andExpect(status().isOk())
                .andReturn();
        long sigilId = objectMapper.readTree(crafted.getResponse().getContentAsString()).get("sigil").get("id").asLong();
        JsonNode st2 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        long shards2 = st2.get("profile").get("sigilShards").asLong();
        long essence2 = st2.get("profile").get("talentEssence").asLong();
        mockMvc.perform(post("/api/sigils/" + sigilId + "/reforge").with(csrf()).session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sigil.reforgeShardCost").value(150));
        JsonNode st3 = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString());
        assertEquals(shards2 - 150L, st3.get("profile").get("sigilShards").asLong());
        assertEquals(essence2, st3.get("profile").get("talentEssence").asLong());
    }

    @Test
    void combatTalentsTriggerInSimulation() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công (Hấp Thu / Thiết Giáp chỉ tác dụng với vật lý)
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        HeroStatsDto pStats = new HeroStatsDto(12_000, 3_000, 200, 200, 0.25, 10_000);
        HeroStatsDto eStats = new HeroStatsDto(50_000, 18_000, 200, 120, 0.0, 20_000);

        CombatUnit pUnit = new CombatUnit(
                "P_0", true, 0, kael, 30, 1, false, pStats,
                Map.of(TalentCode.AEGIS_WARD, 4, TalentCode.LIFE_STEAL, 4, TalentCode.GUARDIAN_LIFE, 4)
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
                && "Khiên".equals(e.skillName()) && e.appliedStatus() == StatusEffectType.SHIELD));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "Hấp Thu".equals(e.skillName())));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.PASSIVE_TRIGGER && "Phản Thương".equals(e.skillName())));
        assertTrue(report.events().stream().anyMatch(e -> e.type() == BattleEventType.HEAL && "Hộ Mệnh".equals(e.skillName())));
    }

    @Test
    void ironWallReducesDirectDamageAndComboStrikeTriggers() {
        HeroTemplate kael = catalog.getHero("CMB_RENGO"); // Vật Công (Hấp Thu / Thiết Giáp chỉ tác dụng với vật lý)
        HeroTemplate bram = catalog.getHero("CMB_BRAM");
        FactionAuraDto none = new FactionAuraDto("None", "", 0, 0, 0);

        HeroStatsDto atkStats = new HeroStatsDto(30_000, 5_000, 300, 180, 0.0, 15_000);
        HeroStatsDto defStats = new HeroStatsDto(40_000, 1_500, 600, 100, 0.0, 15_000);

        // Same seed, compare first direct damage dealt to defender with vs without IRON_WALL (Thiết Giáp) Grade 4 (-20% ST vật lý)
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
                List.of(new CombatUnit("P_0", true, 0, kael, 30, 1, false, atkStats, Map.of(TalentCode.ARMOR_PIERCE, 4))),
                List.of(new CombatUnit("E_0", false, 0, bram, 30, 1, false, defStats, Map.of())),
                none, none, 99L
        );
        long dmgPierced = withPierce.events().stream()
                .filter(e -> "P_0".equals(e.actorUnitId()) && "E_0".equals(e.targetUnitId()) && e.amount() > 0)
                .findFirst().orElseThrow().amount();
        assertTrue(dmgPierced > dmgBase, "ARMOR_PIERCE Grade 4 must increase direct damage dealt (" + dmgPierced + " vs " + dmgBase + ")");
    }

    @Test
    void extendedAttributesExposedInStateAndDodgeWorksInCombat() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        assertNotNull(stateRes.getResponse().getContentAsString());
        JsonNode stateJson = objectMapper.readTree(stateRes.getResponse().getContentAsString());
        long playerId = stateJson.get("profile").get("id").asLong();
        HeroInstance seeded = seedLegacyHero(playerId, "SCI_AEGIS");
        JsonNode heroNode = findHeroNode(stateJson, seeded.getId());
        assertTrue(heroNode.get("stats").get("critDamage").asDouble() >= 1.5);
        assertTrue(heroNode.get("stats").get("accuracy").asDouble() >= 1.0);
        assertTrue(heroNode.get("stats").get("dodge").asDouble() > 0.0);
        assertTrue(heroNode.get("stats").get("effectResist").asDouble() > 0.0);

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
        HeroInstance seeded = seedLegacyHero(init.get("profile").get("id").asLong(), "SCI_AEGIS");
        long heroId = seeded.getId();
        int stars = seeded.getStars();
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

        HeroInstance seeded = seedLegacyHero(stateJson.get("profile").get("id").asLong(), "SCI_AEGIS");
        JsonNode heroNode = findHeroNode(stateJson, seeded.getId());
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
        HeroInstance seeded = seedLegacyHero(stateJson.get("profile").get("id").asLong(), "SCI_AEGIS");
        JsonNode firstHero = findHeroNode(stateJson, seeded.getId());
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
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/original-heroes/collection").session(session)).andExpect(status().isOk());
        mockMvc.perform(get("/api/original-heroes/formation").session(session)).andExpect(status().isOk());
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

        // Đưa tướng gốc trong đội hình lên Lv.80 để luôn sống qua hiệp 4 (vì đội hình gốc không còn cộng chỉ số ảo từ Duel Disk legacy)
        originalHeroRepo.findAll().forEach(h -> {
            if (h.getLevel() < 80) {
                h.setLevel(80);
                originalHeroRepo.save(h);
            }
        });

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

    private HeroInstance seedLegacyHero(long playerId, String templateCode) {
        HeroInstance h = new HeroInstance();
        h.setPlayerId(playerId);
        h.setTemplateCode(templateCode);
        h.setLevel(5);
        h.setTier(1);
        h.setStars(3);
        h.setShards(0);
        return heroRepo.save(h);
    }

    private JsonNode findHeroNode(JsonNode stateJson, long heroId) {
        long playerId = stateJson.get("profile").get("id").asLong();
        PlayerProfile profile = playerRepo.findById(playerId).orElseThrow();
        HeroInstance hero = heroRepo.findById(heroId)
                .orElseThrow(() -> new AssertionError("Hero #" + heroId + " not found"));
        return objectMapper.valueToTree(heroService.toDto(hero, profile));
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
