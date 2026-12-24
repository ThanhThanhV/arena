package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.BeanUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.LocalDate;
import java.util.List;
import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.junit.jupiter.api.Assertions.*;
import com.academy.arena.domain.catalog.OriginalNationalCatalog;
import com.academy.arena.service.OriginalNationalService;
import com.academy.arena.service.OriginalNationalService.Run;
import com.academy.arena.service.OriginalNationalService.Team;
import java.time.DayOfWeek;
import java.time.temporal.TemporalAdjusters;

/** Đấu Trường Toàn Dân: tướng mượn theo bậc, bắt cặp, đánh luân phiên nhiều đội, điểm hai bên, xem lại, thưởng mùa. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:national_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalNationalIntegrationTest {

    private static final String API = "/api/original/national";

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalNationalCatalog catalog;
    @Autowired private OriginalNationalService service;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        at(LocalDate.now(GameTime.zone()).with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)).plusDays(2), 12);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(60);
        p.setGems(10_000);
        playerRepo.save(p);
    }

    @AfterEach
    void clear() {
        runRepo.deleteAll();
        service.setClock(Clock.system(GameTime.zone()));
    }

    private void at(LocalDate day, int hour) { service.setClock(Clock.fixed(day.atTime(hour, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        var res = mockMvc.perform(req.session(session).with(csrf())).andReturn().getResponse();
        String body = res.getContentAsString(StandardCharsets.UTF_8);
        assertEquals(200, res.getStatus(), body);
        return mapper.readTree(body);
    }

    private JsonNode go(String url) throws Exception { return json(post(API + url)); }

    private void conflict(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().isConflict()); }

    private JsonNode lineup(int index, List<Integer> slots, int relief) throws Exception {
        return json(post(API + "/lineup?index=" + index).contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(new Team("APK_RING_WIND", slots, relief, 2))));
    }

    private OriginalModeRun row(long id) { return runRepo.findByPlayerIdAndMode(id, "NATIONAL").orElseThrow(); }

    private Run run(long id) { return store.read(row(id), Run.class); }

    private void edit(long id, java.util.function.Consumer<Run> change) {
        OriginalModeRun row = row(id);
        Run r = store.read(row, Run.class);
        change.accept(r);
        row.setScore(r.fought ? r.score : 0);
        store.save(row, row.getPeriodDay(), r);
    }

    @Test
    void everyoneBorrowsHeroesAtTheTierLevel() throws Exception {
        JsonNode v = json(get(API));
        assertEquals(1200, v.path("score").asInt());
        assertEquals(1, v.path("tier").asInt());
        assertEquals(5, v.path("tries").asInt());
        assertEquals(9, v.path("tiers").size());
        JsonNode heroes = json(get(API + "/heroes"));
        assertEquals(63, heroes.size());
        JsonNode h = json(get(API + "/hero?id=11512"));
        assertEquals(5, h.path("hero").path("stars").asInt());
        assertEquals(2, h.path("talents").size());
        assertTrue(h.path("stats").path("hp").asLong() > 0);
        conflict("/match");
        lineup(0, List.of(11512, 12515, 13509, 14510, 12516), 11513);
        // chuyển tướng sang đội 2 thì đội 1 bỏ trống ô đó
        assertEquals(0, lineup(1, List.of(11512, 0, 0, 0, 0), 0).path("teams").get(0).path("slots").get(0).asInt());
    }

    @Test
    void matchFightAndReplayAreConsistent() throws Exception {
        lineup(0, List.of(11512, 12515, 13509, 14510, 12516), 11513);
        JsonNode m = go("/match");
        assertEquals(4, m.path("tries").asInt());
        assertEquals(1, m.path("rival").path("teams").size());
        go("/match"); go("/match"); go("/match");
        conflict("/match");
        assertEquals(4, json(get(API)).path("tries").asInt());
        JsonNode f = go("/fight");
        int delta = f.path("after").asInt() - f.path("before").asInt();
        assertTrue(f.path("victory").asBoolean() ? delta > 0 : delta <= 0);
        assertFalse(f.path("award").isEmpty());
        conflict("/fight");
        JsonNode log = json(get(API + "/logs")).get(0);
        assertEquals(delta, log.path("me").path("delta").asInt());
        JsonNode again = json(get(API + "/replay?id=" + log.path("id").asLong() + "&bout=0"));
        assertEquals(f.path("battles").get(0).path("events"), again.path("events"));
        assertEquals(f.path("battles").get(0).path("totalRounds"), again.path("totalRounds"));
        JsonNode t = go("/task?index=0");
        assertFalse(t.path("award").isEmpty());
        conflict("/task?index=0");
        conflict("/task?index=2");
    }

    @Test
    void threeTeamsRelayAgainstARealPlayerWhoseScoreAlsoMoves() throws Exception {
        List<List<Integer>> teams = List.of(List.of(11512, 12515, 13509, 14510, 12516), List.of(21512, 22513, 23508, 24510, 22514), List.of(31511, 32515, 33508, 34509, 31512));
        for (int i = 0; i < 3; i++) lineup(i, teams.get(i), 0);
        edit(playerId, r -> { r.score = 5000; r.loseStreak = 3; });
        PlayerProfile other = new PlayerProfile();
        BeanUtils.copyProperties(playerRepo.findById(playerId).orElseThrow(), other, "id", "version", "accountId", "guestKey");
        other.setUsername("Đối thủ thật");
        other.setPlayerLevel(70);
        long foeId = playerRepo.save(other).getId();
        OriginalModeRun row = store.row(foeId, "NATIONAL");
        Run foe = new Run();
        foe.score = 5000;
        foe.fought = true;
        foe.teams = run(playerId).teams;
        row.setScore(5000);
        store.save(row, row(playerId).getPeriodDay(), foe);
        JsonNode m = go("/match");
        // bắt cặp có trọng số, đôi khi ra máy; bắt lại tới khi gặp người thật
        for (int i = 0; i < 40 && !"Đối thủ thật".equals(m.path("rival").path("info").path("name").asText()); i++) {
            edit(playerId, r -> { r.rival = null; r.used = 0; });
            m = go("/match");
        }
        assertTrue(m.path("loseBuff").asBoolean());
        assertEquals("Đối thủ thật", m.path("rival").path("info").path("name").asText());
        assertEquals(3, m.path("rival").path("teams").size());
        JsonNode f = go("/fight");
        int bouts = f.path("bouts").size();
        assertTrue(bouts >= 3 && bouts <= 5, "số trận " + bouts);
        assertEquals(bouts, f.path("battles").size());
        long won = 0;
        for (JsonNode b : f.path("bouts")) if (b.path("win").asBoolean()) won++;
        assertEquals(f.path("victory").asBoolean() ? 3 : bouts - 3, won);
        Run after = run(foeId);
        assertTrue(f.path("victory").asBoolean() ? after.score < 5000 : after.score > 5000);
        assertTrue(after.redLog);
        assertFalse(after.logs.get(0).attack());
        assertEquals(1, json(get(API + "/people?tier=" + catalog.tierOf(after.score).id())).size() > 0 ? 1 : 0);
        assertFalse(go("/box?tier=7").path("award").isEmpty());
        conflict("/box?tier=7");
        conflict("/box?tier=9");
    }

    @Test
    void seasonEndMailsPercentAndMissedTierRewardsOnceThenResets() throws Exception {
        lineup(0, List.of(11512, 12515, 13509, 14510, 12516), 0);
        edit(playerId, r -> { r.score = 2500; r.fought = true; });
        LocalDate monday = LocalDate.ofEpochDay(row(playerId).getPeriodDay());
        at(monday.plusDays(6), 23);
        service.settleSeason();
        service.settleSeason();
        assertEquals(Long.valueOf(monday.toEpochDay()), row(playerId).getSettledDay());
        conflict("/match");
        at(monday.plusDays(7), 6);
        JsonNode v = json(get(API));
        assertEquals(1200, v.path("score").asInt());
        assertEquals(11512, v.path("teams").get(0).path("slots").get(0).asInt());
        go("/buy");
        assertEquals(6, json(get(API)).path("tries").asInt());
        assertEquals(9_980, playerRepo.findById(playerId).orElseThrow().getGems());
    }
}
