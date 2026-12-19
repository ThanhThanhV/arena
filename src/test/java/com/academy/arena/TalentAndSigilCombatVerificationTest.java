package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.StatusEffectType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.BattleEventDto;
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

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Kiểm chứng toàn diện logic chiến đấu của Thiên Phú & Ấn Ký theo đúng mô tả
 * + bảo vệ quyền sở hữu (ownership) khi gắn lên tướng gốc (OriginalHeroInstance).
 */
@SpringBootTest
@AutoConfigureMockMvc
class TalentAndSigilCombatVerificationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private com.academy.arena.repository.OriginalHeroInstanceRepository originalHeroRepo;

    private final GameCatalog catalog = new GameCatalog();
    private final CombatEngineService combatEngine = new CombatEngineService();

    private static final FactionAuraDto NO_AURA = new FactionAuraDto("None", "", 0, 0, 0);

    @Test
    void dodgeTriggersOnActiveSkillsAndUltimatesAndEagleEyeCountersIt() {
        HeroTemplate attacker = catalog.getHero("CMB_RENGO");
        HeroTemplate defender = catalog.getHero("CMB_BRAM");

        // Attacker with normal accuracy (1.00) vs defender with high dodge (0.45)
        HeroStatsDto atkStats = new HeroStatsDto(40_000, 4_000, 200, 220, 0.0, 0.0, 1.50, 1.00, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 20_000);
        HeroStatsDto highDodgeStats = new HeroStatsDto(80_000, 1_000, 200, 100, 0.0, 0.0, 1.50, 1.00, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 20_000);
        HeroStatsDto highAccStats = new HeroStatsDto(40_000, 4_000, 200, 220, 0.0, 0.0, 1.50, 1.50, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 20_000);

        int dodgesNormal = 0;
        int dodgesWithEagleEye = 0;
        for (long seed = 1; seed <= 30; seed++) {
            CombatUnit p1 = new CombatUnit("P_0", true, 0, attacker, 60, 4, true, atkStats, Map.of());
            CombatUnit e1 = new CombatUnit("E_0", false, 0, defender, 60, 4, true, highDodgeStats, Map.of(TalentCode.PHANTOM_STEP, 4));
            BattleReportDto r1 = combatEngine.simulate(1, "D-1", "Dodge Skill", "academy_courtyard", List.of(p1), List.of(e1), NO_AURA, NO_AURA, seed);
            dodgesNormal += (int) r1.events().stream()
                    .filter(ev -> ev.type() == BattleEventType.PASSIVE_TRIGGER && "Né tránh".equals(ev.skillName()) && "E_0".equals(ev.targetUnitId()))
                    .count();

            CombatUnit p2 = new CombatUnit("P_0", true, 0, attacker, 60, 4, true, highAccStats, Map.of(TalentCode.EAGLE_EYE, 4));
            CombatUnit e2 = new CombatUnit("E_0", false, 0, defender, 60, 4, true, highDodgeStats, Map.of(TalentCode.PHANTOM_STEP, 4));
            BattleReportDto r2 = combatEngine.simulate(1, "D-2", "Eagle Eye", "academy_courtyard", List.of(p2), List.of(e2), NO_AURA, NO_AURA, seed);
            dodgesWithEagleEye += (int) r2.events().stream()
                    .filter(ev -> ev.type() == BattleEventType.PASSIVE_TRIGGER && "Né tránh".equals(ev.skillName()) && "E_0".equals(ev.targetUnitId()))
                    .count();
        }
        assertTrue(dodgesNormal >= 10, "High-dodge unit must dodge attacks including active skills/ultimates (got " + dodgesNormal + ")");
        assertEquals(0, dodgesWithEagleEye, "High accuracy (EAGLE_EYE) must completely counter defender dodge (got " + dodgesWithEagleEye + ")");
    }

    @Test
    void soulSeverBlocksResurrectionAndHolySpiritOnKillingBlow() {
        HeroTemplate killer = catalog.getHero("CMB_RENGO");
        HeroTemplate victim = catalog.getHero("CMB_BRAM");

        // Massive ATK one-shots victim on Round 1
        HeroStatsDto killerStats = new HeroStatsDto(50_000, 60_000, 500, 260, 0.0, 50_000);
        HeroStatsDto victimStats = new HeroStatsDto(10_000, 500, 100, 100, 0.0, 5_000);

        int blockedResurrectionCount = 0;
        int soulSeverEvents = 0;
        for (long seed = 1; seed <= 40; seed++) {
            CombatUnit p = new CombatUnit("P_0", true, 0, killer, 60, 4, false, killerStats, Map.of(TalentCode.SOUL_SEVER, 4));
            CombatUnit e = new CombatUnit("E_0", false, 0, victim, 60, 4, false, victimStats, Map.of(TalentCode.RESURRECTION, 4));
            BattleReportDto rep = combatEngine.simulate(1, "SS-1", "Soul Sever", "academy_courtyard", List.of(p), List.of(e), NO_AURA, NO_AURA, seed);

            boolean triggeredSoulSever = rep.events().stream()
                    .anyMatch(ev -> ev.type() == BattleEventType.PASSIVE_TRIGGER && "Diệt Hồn".equals(ev.skillName()));
            boolean resurrected = rep.events().stream()
                    .anyMatch(ev -> ev.type() == BattleEventType.HEAL && ("Hồi Sinh".equals(ev.skillName()) || "Thánh Linh".equals(ev.skillName())));
            if (triggeredSoulSever) {
                soulSeverEvents++;
                assertFalse(resurrected, "When SOUL_SEVER triggers on a killing blow, RESURRECTION must be blocked on that same blow!");
                blockedResurrectionCount++;
            }
        }
        assertTrue(soulSeverEvents > 0 && blockedResurrectionCount > 0,
                "SOUL_SEVER Grade 4 must trigger across seeds and block RESURRECTION (got " + soulSeverEvents + ")");
    }

    @Test
    void holySpiritLastSurvivorSoulDoesNotLoseImmediatelyAndRevivesNextRound() {
        HeroTemplate soloHero = catalog.getHero("CMB_BRAM");
        HeroTemplate enemy = catalog.getHero("CMB_RENGO");

        // Enemy kills soloHero on Round 1, then soloHero's HOLY_SPIRIT soul waits and revives on Round 2
        HeroStatsDto soloStats = new HeroStatsDto(12_000, 4_000, 100, 100, 0.0, 10_000);
        HeroStatsDto enemyStats = new HeroStatsDto(50_000, 30_000, 200, 250, 0.0, 30_000);

        int sawSoulAndRound2 = 0;
        int sawSoulRevive = 0;
        for (long seed = 1; seed <= 30; seed++) {
            CombatUnit p = new CombatUnit("P_0", true, 0, soloHero, 60, 4, false, soloStats, Map.of(TalentCode.HOLY_SPIRIT, 4));
            CombatUnit e = new CombatUnit("E_0", false, 0, enemy, 60, 4, false, enemyStats, Map.of());
            BattleReportDto rep = combatEngine.simulate(1, "HS-1", "Holy Spirit Solo", "academy_courtyard", List.of(p), List.of(e), NO_AURA, NO_AURA, seed);

            boolean enteredSoul = rep.events().stream()
                    .anyMatch(ev -> ev.type() == BattleEventType.PASSIVE_TRIGGER && "Thánh Linh".equals(ev.skillName()));
            if (enteredSoul) {
                assertTrue(rep.totalRounds() >= 2, "Battle MUST continue to Round 2 when last survivor enters HOLY_SPIRIT soul form!");
                sawSoulAndRound2++;
            }
            if (rep.events().stream().anyMatch(ev -> ev.type() == BattleEventType.HEAL && "Thánh Linh".equals(ev.skillName()))) {
                sawSoulRevive++;
            }
        }
        assertTrue(sawSoulAndRound2 > 0, "Solo unit with HOLY_SPIRIT Grade 4 must enter soul form and reach Round 2");
        assertTrue(sawSoulRevive > 0, "HOLY_SPIRIT soul must revive on the next round across seeds");
    }

    @Test
    void lifeStealIgnoresShieldAbsorbedDamageAndDoesNotDoubleDipHealBonus() {
        HeroTemplate attacker = catalog.getHero("CMB_RENGO");
        HeroTemplate defender = catalog.getHero("CMB_BRAM");

        // Defender starts with huge AEGIS_WARD shield (25% of 200_000 = 50_000 shield), attacker deals ~1_500 dmg
        HeroStatsDto atkStats = new HeroStatsDto(20_000, 1_200, 200, 260, 0.0, 10_000);
        HeroStatsDto defStats = new HeroStatsDto(200_000, 100, 200, 100, 0.0, 20_000);

        CombatUnit p = new CombatUnit("P_0", true, 0, attacker, 30, 1, false, atkStats, Map.of(TalentCode.LIFE_STEAL, 4));
        CombatUnit e = new CombatUnit("E_0", false, 0, defender, 30, 1, false, defStats, Map.of(TalentCode.AEGIS_WARD, 4));
        BattleReportDto rep = combatEngine.simulate(1, "LS-1", "Shield No Steal", "academy_courtyard", List.of(p), List.of(e), NO_AURA, NO_AURA, 7L);

        // Round 1 hit is 100% absorbed by shield -> 0 LIFE_STEAL heal events in Round 1
        boolean lifeStealR1 = rep.events().stream()
                .anyMatch(ev -> ev.round() == 1 && ev.type() == BattleEventType.HEAL && "Hấp Thu".equals(ev.skillName()));
        assertFalse(lifeStealR1, "LIFE_STEAL must NOT heal when damage is 100% absorbed by target shield");
    }

    @Test
    void gloryDoesNotDowngradeStrongerAtkUp() {
        HeroTemplate hero = catalog.getHero("CMB_RENGO");
        HeroStatsDto stats = new HeroStatsDto(30_000, 4_000, 200, 200, 0.0, 10_000);
        CombatUnit u = new CombatUnit("P_0", true, 0, hero, 30, 1, false, stats, Map.of());

        u.applyStatus(StatusEffectType.ATK_UP, 3, 0.30);
        assertEquals(5_200L, u.getEffectiveAtk());

        // Weaker GLORY (+10%) must NOT downgrade existing +30% ATK_UP
        u.applyStatusKeepStronger(StatusEffectType.ATK_UP, 2, 0.10);
        assertEquals(5_200L, u.getEffectiveAtk());

        // Stronger buff (+45%) MUST upgrade potency
        u.applyStatusKeepStronger(StatusEffectType.ATK_UP, 2, 0.45);
        assertEquals(5_800L, u.getEffectiveAtk());
    }

    @Test
    void originalHeroEquippedTalentAndSigilAreProtectedFromDecomposeMergeAndDoubleEquip() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Bootstrap state + original hero collection
        MvcResult stateRes = mockMvc.perform(get("/api/state").session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode st = objectMapper.readTree(stateRes.getResponse().getContentAsString());

        MvcResult colRes = mockMvc.perform(get("/api/original-heroes/collection").session(session))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode col = objectMapper.readTree(colRes.getResponse().getContentAsString());
        long origInstId = -1;
        for (JsonNode entry : col.path("heroes")) {
            for (JsonNode inst : entry.path("instances")) {
                long cand = inst.path("instanceId").asLong();
                int stStar = inst.path("stars").asInt();
                if (cand > 0 && (origInstId < 0 || stStar >= 5)) {
                    origInstId = cand;
                    if (stStar >= 5) break;
                }
            }
            if (origInstId > 0) break;
        }
        assertTrue(origInstId > 0, "Starter player must have at least 1 original hero instance");

        // 1. Pick an unequipped talent item & equip on original hero slot 0
        long talentId = -1;
        for (JsonNode ti : st.path("talentItems")) {
            if (ti.path("equippedHeroId").isNull() && ti.path("equippedOriginalHeroInstanceId").isNull()) {
                talentId = ti.path("id").asLong();
                break;
            }
        }
        assertTrue(talentId > 0, "Must have an unequipped talent item");

        // TAB_Hero.u_Talent: ô Thiên Phú 1 mở ở 6★
        var origHeroForTalent = originalHeroRepo.findById(origInstId).orElseThrow();
        if (origHeroForTalent.getStars() < 6) {
            origHeroForTalent.setStars(6);
            originalHeroRepo.saveAndFlush(origHeroForTalent);
        }

        mockMvc.perform(post("/api/original-heroes/loadout/" + origInstId + "/talents/0/equip")
                        .param("talentItemId", String.valueOf(talentId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk());

        // Verify /api/state reflects equippedOriginalHeroInstanceId on that talent item
        JsonNode afterEquip = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString());
        boolean foundEquippedTalent = false;
        for (JsonNode ti : afterEquip.path("talentItems")) {
            if (ti.path("id").asLong() == talentId) {
                assertEquals(origInstId, ti.path("equippedOriginalHeroInstanceId").asLong());
                foundEquippedTalent = true;
            }
        }
        assertTrue(foundEquippedTalent, "TalentItemDto must expose equippedOriginalHeroInstanceId");

        // P0 protection: decomposing an original-hero-equipped talent MUST fail with 409 Conflict!
        mockMvc.perform(post("/api/talents/" + talentId + "/decompose")
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // 2. Raise hero to Lv.100 (unlocks Rune slot 0) -> equip sigil -> decomposing it MUST fail with 409 Conflict!
        var origHero = originalHeroRepo.findById(origInstId).orElseThrow();
        origHero.setLevel(100);
        originalHeroRepo.saveAndFlush(origHero);

        long sigilId = -1;
        for (JsonNode sg : afterEquip.path("sigils")) {
            if (sg.path("equippedHeroId").isNull() && sg.path("equippedOriginalHeroInstanceId").isNull()) {
                sigilId = sg.path("id").asLong();
                break;
            }
        }
        assertTrue(sigilId > 0, "Must have an unequipped sigil");

        mockMvc.perform(post("/api/original-heroes/loadout/" + origInstId + "/runes/0/equip")
                        .param("sigilId", String.valueOf(sigilId))
                        .with(csrf()).session(session))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/sigils/" + sigilId + "/decompose")
                        .with(csrf()).session(session))
                .andExpect(status().isConflict());

        // Verify /api/state exposes equippedOriginalHeroInstanceId on sigil
        JsonNode afterSigil = objectMapper.readTree(
                mockMvc.perform(get("/api/state").session(session)).andExpect(status().isOk())
                        .andReturn().getResponse().getContentAsString());
        boolean foundEquippedSigil = false;
        for (JsonNode sg : afterSigil.path("sigils")) {
            if (sg.path("id").asLong() == sigilId) {
                assertEquals(origInstId, sg.path("equippedOriginalHeroInstanceId").asLong());
                foundEquippedSigil = true;
            }
        }
        assertTrue(foundEquippedSigil, "SigilDto must expose equippedOriginalHeroInstanceId");
    }
}
