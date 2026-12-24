package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalChaosCatalog;
import com.academy.arena.domain.entity.OriginalChaosState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.repository.OriginalChaosStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalChaosService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.OriginalHeroStatCalculatorService;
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

/** Thế Giới Hỗn Loạn: lịch mở, lượt, vượt tầng, càn quét, khiêu chiến nhanh, mua lượt và tổng kết tuần. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:chaos_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalChaosIntegrationTest {

    private static final String API = "/api/original/chaos";
    /** Thứ Hai: chỉ Thế Giới Ma Pháp (2) mở. */
    private static final LocalDate MONDAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalChaosStateRepository stateRepo;
    @Autowired private OriginalChaosCatalog catalog;
    @Autowired private OriginalChaosService service;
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
        when(battles.fightWithTeam(any(), anyString(), any(), any(), any(), anyInt(), anyString(), anyString(), anyInt(), anyBoolean(), anyLong(), anyInt(), any()))
                .thenAnswer(i -> {
                    lastTeam = i.getArgument(0);
                    LongFunction<Monster> source = i.getArgument(3);
                    LongFunction<Monster> scaled = id -> {
                        Monster m = source.apply(id);
                        return new Monster(m.id(), m.name(), m.level(), m.heroType(), m.quality(), m.star(), m.race(), m.normalAttackId(),
                                List.of(), m.shapeId(), m.monsterType(), m.size(), m.fightValue(), Map.of(2, monsterStat, 3, monsterStat, 5, 1L));
                    };
                    return real.fightWithTeam(i.getArgument(0), i.getArgument(1), i.getArgument(2), scaled, i.getArgument(4), i.getArgument(5),
                            i.getArgument(6), i.getArgument(7), i.getArgument(8), i.getArgument(9), i.getArgument(10), i.getArgument(11), i.getArgument(12));
                });
        on(MONDAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        level(110);
    }

    @AfterEach
    void restoreClock() {
        service.setClock(Clock.system(GameTime.zone()));
        stateRepo.deleteAll();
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

    private OriginalChaosState state() { return stateRepo.findByPlayerId(playerId).orElseThrow(); }

    @Test
    void worldsOpenByWeekdayAndOnlyWinsCostAttempts() throws Exception {
        level(77);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        conflict(API + "/2/1/challenge");
        level(78);

        JsonNode o = json(get(API));
        assertThat(o.path("open").asBoolean()).isTrue();
        assertThat(o.path("count").asInt()).isEqualTo(10);
        assertThat(o.path("secondsToMidnight").asLong()).isEqualTo(12 * 3600);
        for (JsonNode w : o.path("worlds")) assertThat(w.path("openToday").asBoolean()).isEqualTo(w.path("race").asInt() == 2);
        assertThat(o.path("worlds").get(0).path("openText").asText()).isEqualTo("Thứ 6, cuối tuần mở");
        assertThat(o.path("worlds").get(0).path("levels")).hasSize(10);
        on(MONDAY.plusDays(5));
        for (JsonNode w : json(get(API)).path("worlds")) assertThat(w.path("openToday").asBoolean()).isTrue();
        on(MONDAY);

        conflict(API + "/1/1/challenge");   // chưa tới ngày
        conflict(API + "/2/2/challenge");   // chưa vượt tầng 1
        conflict(API + "/2/1/sweep?count=1");

        monsterStat = 100_000_000L;
        JsonNode lose = json(post(API + "/2/1/challenge"));
        assertThat(lose.path("victory").asBoolean()).isFalse();
        assertThat(lose.path("chaos").path("count").asInt()).isEqualTo(10);

        monsterStat = 1L;
        JsonNode win = json(post(API + "/2/1/challenge"));
        assertThat(win.path("victory").asBoolean()).isTrue();
        assertThat(win.path("award")).isNotEmpty();
        assertThat(win.path("chaos").path("count").asInt()).isEqualTo(9);
        assertThat(win.path("chaos").path("weekClears").asInt()).isEqualTo(1);
        conflict(API + "/2/1/challenge");   // vượt rồi thì phải càn quét

        // Thế Giới Ma Pháp: tướng hệ Chiến Đấu của phe ta +50% công, hệ khác giữ nguyên
        var boosted = OriginalHeroStatCalculatorService.mapRaceToFaction(catalog.world(2).boostRace());
        List<CombatUnit> plain = teamBuilder.buildModeFormationTeam(playerRepo.findById(playerId).orElseThrow(), OriginalLineupType.CHAOS.getCode()).units();
        assertThat(plain).isNotEmpty();
        CombatUnit probe = plain.get(0);
        long before = probe.getEffectiveAtk();
        probe.setFieldAtkPct(0.5);
        assertThat((double) probe.getEffectiveAtk() / before).isCloseTo(1.5, within(0.01));
        assertThat(lastTeam.units()).allSatisfy(u ->
                assertThat(u.getFieldAtkPct()).isEqualTo(u.getTemplate().faction() == boosted ? 0.5 : 0.0));
        assertThat(boosted).isEqualTo(com.academy.arena.domain.enums.Faction.COMBAT);

        // Boss thế giới Khoa Học (12531) gây thêm 25% sát thương lên tướng Chiến Đấu
        CombatUnit boss = new OriginalMonsterBattleService(teamBuilder, engine, adapter, statCalc)
                .monsterUnit(catalog.monster(51011), 2, false, catalog::skill);
        assertThat(lastTeam.units()).allSatisfy(u -> assertThat(boss.slayerBonusAgainst(u))
                .isEqualTo(u.getTemplate().faction() == boosted ? 0.25 : 0.0));

        JsonNode sweep = json(post(API + "/2/1/sweep?count=4"));
        assertThat(sweep.path("sweeps").asInt()).isEqualTo(4);
        assertThat(sweep.path("chaos").path("count").asInt()).isEqualTo(5);
        assertThat(sweep.path("chaos").path("weekClears").asInt()).isEqualTo(1);
        conflict(API + "/2/1/sweep?count=6");
    }

    @Test
    void fastRunNeedsFullClearOnceThenSpendsAllAttempts() throws Exception {
        json(get(API));
        conflict(API + "/2/fast");
        OriginalChaosState st = new OriginalChaosState();
        st.setPlayerId(playerId);
        st.setWeekStart(MONDAY);
        st.setLevel(2, 10);
        st.clearLevels();
        st.setLevel(2, 6);
        stateRepo.save(st);

        JsonNode r = json(post(API + "/2/fast"));
        assertThat(r.path("firstClears").asInt()).isEqualTo(4);
        assertThat(r.path("sweeps").asInt()).isEqualTo(6);
        assertThat(r.path("chaos").path("count").asInt()).isZero();
        assertThat(state().level(2)).isEqualTo(10);
        assertThat(state().getWeekClears()).isEqualTo(4);
        conflict(API + "/2/fast");

        // mua: 20 + 30 Kim Cương, mỗi ngày 2 lượt
        long gems = playerRepo.findById(playerId).orElseThrow().getGems();
        conflict(API + "/buy?count=3");
        JsonNode b = json(post(API + "/buy?count=2"));
        assertThat(b.path("count").asInt()).isEqualTo(2);
        assertThat(b.path("buyLeft").asInt()).isZero();
        assertThat(playerRepo.findById(playerId).orElseThrow().getGems()).isEqualTo(gems - 50);
        conflict(API + "/buy?count=1");

        on(MONDAY.plusDays(1));
        JsonNode next = json(get(API));
        assertThat(next.path("count").asInt()).isEqualTo(10);
        assertThat(next.path("buyLeft").asInt()).isEqualTo(2);
        assertThat(next.path("worlds").get(1).path("level").asInt()).isEqualTo(10);
    }

    @Test
    void newWeekMailsRankRewardOnceAndClearsProgress() throws Exception {
        json(post(API + "/2/1/challenge"));
        OriginalChaosState other = new OriginalChaosState();
        other.setPlayerId(-5L);
        other.setWeekStart(MONDAY);
        other.setWeekClears(3);
        other.setLevel(2, 3);
        stateRepo.save(other);
        int mails = json(get("/api/original/mail")).path("mails").size();

        on(MONDAY.plusDays(7));
        JsonNode o = json(get(API));
        assertThat(o.path("weekClears").asInt()).isZero();
        assertThat(o.path("worlds").get(1).path("level").asInt()).isZero();
        assertThat(o.path("worlds").get(1).path("maxLevel").asInt()).isEqualTo(1);
        JsonNode inbox = json(get("/api/original/mail")).path("mails");
        assertThat(inbox.size()).isEqualTo(mails + 1);
        assertThat(inbox.toString()).contains("Thế Giới Hỗn Loạn").contains("hạng 2");
        json(get(API));
        assertThat(json(get("/api/original/mail")).path("mails").size()).isEqualTo(mails + 1);

        assertThat(json(get(API + "/rank-rewards"))).hasSize(6);
        assertThat(cleanup.purgeOrphanGuest(playerId)).isTrue();
        assertThat(stateRepo.findByPlayerId(playerId)).isEmpty();
    }
}
