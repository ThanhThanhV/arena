package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.OriginalMonsterBattleService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Thiên phú chạy đúng trong So Tài thật (cả Viện Quân, tự hồi sinh) và trên quái TAB_Monster. */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:talent_integrity_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=60",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalTalentIntegrityTest {

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private FormationSlotRepository slotRepo;
    @Autowired private TalentItemRepository talentRepo;
    @Autowired private OriginalSupportStateRepository supportRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private OriginalCampaignCatalog campaign;
    @Autowired private OriginalMonsterBattleService monsterBattle;

    private JsonNode call(MockHttpSession s, MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mvc.perform(req.session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private OriginalHeroInstance hero(long player, long heroId, int level) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player);
        h.setOriginalHeroId(heroId);
        h.setLevel(level);
        h.setStars(10);
        return heroRepo.save(h);
    }

    private List<OriginalHeroInstance> team(long player, int level, long... ids) {
        slotRepo.deleteAll(slotRepo.findByPlayerIdOrderBySlotIndexAsc(player));
        List<OriginalHeroInstance> list = new ArrayList<>();
        for (int i = 0; i < ids.length; i++) {
            OriginalHeroInstance h = hero(player, ids[i], level);
            FormationSlot s = new FormationSlot();
            s.setPlayerId(player);
            s.setSlotIndex(i);
            s.setOriginalHeroInstanceId(h.getId());
            slotRepo.save(s);
            list.add(h);
        }
        return list;
    }

    private void equip(long player, List<OriginalHeroInstance> heroes, TalentCode... codes) {
        talentRepo.deleteAll(talentRepo.findByPlayerIdOrderByIdAsc(player));
        for (OriginalHeroInstance h : heroes) {
            for (int i = 0; i < codes.length; i++) {
                TalentItemInstance t = new TalentItemInstance();
                t.setPlayerId(player);
                t.setTalentCode(codes[i]);
                t.setGrade(4);
                t.setEquippedOriginalHeroInstanceId(h.getId());
                t.setEquippedSlotIndex(i);
                talentRepo.save(t);
            }
        }
    }

    private static long count(JsonNode events, String actor, TalentCode code) {
        long n = 0;
        for (JsonNode e : events) {
            if (e.path("actorUnitId").asText().equals(actor) && e.path("message").asText().contains("Thiên Phú [" + code.getDisplayName() + "]")) n++;
        }
        return n;
    }

    @Test
    void sparAppliesTalentsToReliefAndSelfRevivesAndTotalStats() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        long idA = call(a, get("/api/state")).path("profile").path("id").asLong();
        long idB = call(b, get("/api/state")).path("profile").path("id").asLong();
        List<OriginalHeroInstance> mine = team(idA, 100, 51519L, 33508L, 42509L, 44506L, 53516L); // Asta, Akuma...
        team(idB, 200, 51502L, 42509L, 44506L, 54514L, 53516L);
        OriginalHeroInstance relief = hero(idA, 43517L, 100);
        call(a, get("/api/original/support"));
        OriginalSupportState sup = supportRepo.findByPlayerId(idA).orElseThrow();
        sup.setVehicleReformLevel(7);
        sup.setVehicleStrengLevel(83);
        sup.setReliefOriginalHeroInstanceId(relief.getId());
        supportRepo.save(sup);
        List<OriginalHeroInstance> all = new ArrayList<>(mine);
        all.add(relief);

        // % HP / Công / Tốc tính trên tổng chỉ số (gồm Chiến Xa), không đổi lực chiến
        equip(idA, all);
        var plain = teamBuilder.buildActiveFormationTeam(playerRepo.findById(idA).orElseThrow());
        equip(idA, all, TalentCode.SLUGGISH, TalentCode.DIVINE_PARDON);
        var boosted = teamBuilder.buildActiveFormationTeam(playerRepo.findById(idA).orElseThrow());
        for (int i = 0; i < 5; i++) {
            CombatUnit p = plain.units().get(i);
            CombatUnit q = boosted.units().get(i);
            assertEquals(1.15, (double) q.getMaxHp() / p.getMaxHp(), 0.001);
            assertEquals(1.04, (double) q.getEffectiveAtk() / p.getEffectiveAtk(), 0.001);
            assertEquals(0.90, (double) q.getEffectiveSpd() / p.getEffectiveSpd(), 0.01);
        }

        sup = supportRepo.findByPlayerId(idA).orElseThrow();
        sup.setVehicleReformLevel(1);
        sup.setVehicleStrengLevel(1);
        supportRepo.save(sup);
        equip(idA, all, TalentCode.START_GUARD, TalentCode.AEGIS_WARD, TalentCode.ECHO_DODGE);
        JsonNode events = call(a, post("/api/friends/" + idB + "/spar")).path("events");
        long entered = 0;
        for (JsonNode e : events) if (e.path("type").asText().equals("REINFORCEMENT_ENTER") && e.path("actorUnitId").asText().startsWith("P_")) entered++;
        assertEquals(1, entered, "Viện Quân phải vào sân");
        assertEquals(1, count(events, "P_RELIEF", TalentCode.START_GUARD));
        assertTrue(count(events, "P_RELIEF", TalentCode.AEGIS_WARD) >= 1);
        int selfRevives = 0;
        for (JsonNode e : events) {
            String msg = e.path("message").asText();
            if (e.path("actorUnitId").asText().startsWith("P_") && (msg.contains("[Đồng Hóa Ác Ma]!") || msg.contains("Akuma hồi sinh"))) {
                selfRevives++;
                assertEquals(1, count(events, e.path("actorUnitId").asText(), TalentCode.ECHO_DODGE), msg);
            }
        }
        assertTrue(selfRevives >= 1, "Asta hoặc Akuma phải tự hồi sinh");
        assertEquals(0.01, TalentCode.GUARDIAN_LIFE.getSecondaryValue(4), 1e-9);
    }

    @Test
    void monstersCarryTheirOriginalTalents() {
        int withTalent = 0;
        int total = 0;
        for (int lv = 1; lv <= campaign.maxLevelId(); lv += 7) {
            for (var spawn : campaign.level(lv).monsters()) {
                var m = campaign.monster(spawn.monsterId());
                if (m == null) continue;
                CombatUnit u = monsterBattle.monsterUnit(m, spawn.position(), false, campaign::skill);
                total++;
                if (u.hasAnyTalent()) withTalent++;
                for (long id : m.skillIds()) {
                    TalentCode code = TalentCode.ofMonsterSkill(id, u.isMagicDamage());
                    if (code != null) assertTrue(u.getTalentGrade(code) >= Math.min(4, id % 10), m.name() + " " + id);
                }
                if (u.hasTalent(TalentCode.CRIT_WARD)) {
                    assertEquals(TalentCode.CRIT_WARD.getPrimaryValue(u.getTalentGrade(TalentCode.CRIT_WARD)), u.getEffectiveCritResist(), 0.001);
                }
                if (u.hasTalent(TalentCode.SWIFT_WIND)) {
                    assertTrue(u.getEffectiveSpd() > m.attributes().getOrDefault(5, 0L), m.name());
                }
            }
        }
        assertTrue(withTalent > total / 2, withTalent + "/" + total);
        assertEquals(TalentCode.ULT_RECAST, TalentCode.ofMonsterSkill(6109023L, false));
        assertNull(TalentCode.ofMonsterSkill(6109023L, true), "Vật Liên không cho đòn ma pháp");
        assertNull(TalentCode.ofMonsterSkill(6350113L, false));
    }
}
