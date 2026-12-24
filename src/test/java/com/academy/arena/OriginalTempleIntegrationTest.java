package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalTempleSeatRepository;
import com.academy.arena.repository.OriginalTempleStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalTempleService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.OriginalMonsterBattleService;
import com.academy.arena.service.StatCalculatorService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.within;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Thánh Điện Dũng Sĩ: điều kiện, chiếm ghế, tiến hóa, chờ sau khi thua, mất ghế và tôn hiệu cộng thuộc tính. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:temple_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalTempleIntegrationTest {

    private static final String API = "/api/original/temple";
    private static final LocalDate DAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalTempleStateRepository stateRepo;
    @Autowired private OriginalTempleSeatRepository seatRepo;
    @Autowired private OriginalTempleService service;
    @Autowired private GuestCleanupService cleanup;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private CombatEngineService engine;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private StatCalculatorService statCalc;
    @MockitoBean private OriginalMonsterBattleService battles;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    private long monsterStat = 1L;
    /** Đội nhận được ở trận gần nhất, để kiểm hệ số công của sân. */
    private CombatTeamBuilderService.TeamBuild lastTeam;

    @BeforeEach
    void setUp() throws Exception {
        OriginalMonsterBattleService real = new OriginalMonsterBattleService(teamBuilder, engine, adapter, statCalc);
        when(battles.fightWithTeam(any(), anyString(), any(), any(), any(), anyInt(), anyString(), anyString(), anyInt(), anyBoolean(), anyLong()))
                .thenAnswer(i -> {
                    lastTeam = i.getArgument(0);
                    LongFunction<Monster> source = i.getArgument(3);
                    LongFunction<Monster> scaled = id -> {
                        Monster m = source.apply(id);
                        return new Monster(m.id(), m.name(), m.level(), m.heroType(), m.quality(), m.star(), m.race(), m.normalAttackId(),
                                List.of(), m.shapeId(), m.monsterType(), m.size(), m.fightValue(), Map.of(2, monsterStat, 3, monsterStat, 5, 1L));
                    };
                    return real.fightWithTeam(i.getArgument(0), i.getArgument(1), i.getArgument(2), scaled, i.getArgument(4), i.getArgument(5),
                            i.getArgument(6), i.getArgument(7), i.getArgument(8), i.getArgument(9), i.getArgument(10));
                });
        on(DAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        level(110);
    }

    @AfterEach
    void restoreClock() {
        service.setClock(Clock.system(GameTime.zone()));
        stateRepo.deleteAll();
        seatRepo.deleteAll();
    }

    private void on(LocalDate day) {
        service.setClock(Clock.fixed(day.atTime(12, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone()));
    }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private void conflict(String url) throws Exception {
        mockMvc.perform(post(url).session(session).with(csrf())).andExpect(status().isConflict());
    }

    private void level(int lv) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(1_000L);
        playerRepo.save(p);
    }

    private long atk() {
        return teamBuilder.buildActiveFormationTeam(playerRepo.findById(playerId).orElseThrow()).units().get(0).getEffectiveAtk();
    }

    @Test
    void winningTakesTheSeatEvolvesTheBossAndGrantsWearableTitle() throws Exception {
        level(34);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        conflict(API + "/6/challenge?evolve=1");
        level(40);
        assertThat(json(get(API)).path("seats")).hasSize(6);
        mockMvc.perform(post(API + "/6/challenge?evolve=7").session(session).with(csrf())).andExpect(status().isBadRequest());

        // thua: chờ 20 phút, ghế không đổi
        monsterStat = 100_000_000L;
        assertThat(json(post(API + "/6/challenge?evolve=1")).path("temple").path("waitSeconds").asInt()).isEqualTo(1200);
        monsterStat = 1L;
        conflict(API + "/6/challenge?evolve=1");
        on(DAY.plusDays(1));

        long before = atk();
        JsonNode win = json(post(API + "/6/challenge?evolve=10"));
        assertThat(win.path("victory").asBoolean()).isTrue();
        assertThat(win.path("title").path("id").asInt()).isEqualTo(103);
        JsonNode boss = json(get(API + "/6"));
        assertThat(boss.path("seat").path("evolution").asInt()).isEqualTo(10);
        assertThat(boss.path("seat").path("holder").path("me").asBoolean()).isTrue();
        assertThat(boss.path("logs")).hasSize(2);
        assertThat(boss.path("logs").get(0).path("heroes")).isNotEmpty();
        assertThat(boss.path("power").get(2).asLong()).isGreaterThan(boss.path("power").get(0).asLong());
        conflict(API + "/6/challenge?evolve=1"); // đang giữ

        json(post("/api/profile-card/title/T103"));
        assertThat((double) atk() / before).isBetween(1.005, 1.02); // +1% công
        conflict("/api/profile-card/title/T101");

        // người khác thắng: mất ghế, mất tôn hiệu, nhận thư
        MockHttpSession other = new MockHttpSession();
        long otherId = mapper.readTree(mockMvc.perform(get("/api/state").session(other)).andReturn().getResponse()
                .getContentAsString(StandardCharsets.UTF_8)).path("profile").path("id").asLong();
        mockMvc.perform(get("/api/original-heroes/collection").session(other));
        mockMvc.perform(get("/api/original-heroes/formation").session(other));
        PlayerProfile o = playerRepo.findById(otherId).orElseThrow();
        o.setPlayerLevel(40);
        playerRepo.save(o);
        mockMvc.perform(post(API + "/6/challenge?evolve=1").session(other).with(csrf())).andExpect(status().isOk());
        assertThat(json(get(API)).path("holding").asBoolean()).isFalse();
        assertThat(atk()).isEqualTo(before);
        assertThat(json(get("/api/original/mail")).toString()).contains("Đổi tôn hiệu");

        assertThat(cleanup.purgeOrphanGuest(otherId)).isTrue();
        assertThat(seatRepo.findById(6).orElseThrow().getHolderId()).isNull();
        assertThat(seatRepo.findById(6).orElseThrow().getEvolution()).isEqualTo(11);
    }
}
