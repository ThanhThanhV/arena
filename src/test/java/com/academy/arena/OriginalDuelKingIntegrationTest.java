package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalDuelKingService;
import com.academy.arena.service.OriginalDuelKingService.Run;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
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
import java.time.LocalDateTime;
import java.util.function.Consumer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Vương Quốc Quyết Đấu: tướng tính theo sao, thẻ mượn, điểm theo hiệp và tử vong, vượt tầng, càn quét, thưởng tuần. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:duelking_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalDuelKingIntegrationTest {

    private static final String API = "/api/original/duelking";
    private static final LocalDate MONDAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalDuelKingService service;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(MONDAY.atTime(6, 0));
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(120);
        playerRepo.save(p);
    }

    @AfterEach
    void restoreClock() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDateTime t) { service.setClock(Clock.fixed(t.atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private JsonNode go(String url) throws Exception { return json(post(API + url)); }

    private void fails(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().is4xxClientError()); }

    private JsonNode line(int index, String slots) throws Exception {
        return json(post(API + "/lineup?index=" + index).contentType(MediaType.APPLICATION_JSON).content("{\"pattern\":\"BALANCED\",\"slots\":" + slots + "}"));
    }

    private void edit(Consumer<Run> change) {
        OriginalModeRun row = runRepo.findByPlayerIdAndMode(playerId, "DUELKING").orElseThrow();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, row.getPeriodDay(), r);
    }

    private long hero(long kind, int stars) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(kind);
        h.setStars(stars);
        h.setLevel(1);
        return heroRepo.save(h).getId();
    }

    @Test
    void winningGivesCardsAndClearingTheFloorPaysOnce() throws Exception {
        JsonNode d = json(get(API));
        assertThat(d.path("floors")).hasSize(1);
        assertThat(d.path("floors").get(0).path("levels")).hasSize(5);
        assertThat(d.path("floors").get(0).path("buffs")).hasSize(1);
        fails("/fight?floor=1&level=0"); // chưa bày trận
        fails("/fight?floor=2&level=0");

        // tướng 13 sao cấp 1 chỉ được tính bằng 5 sao ở tầng 1
        long a = hero(43513L, 13);
        long b = hero(11512L, 13);
        JsonNode helpers = json(get(API + "/helpers?floor=1"));
        assertThat(helpers.size()).isGreaterThan(40);
        int helper = helpers.get(0).path("heroId").asInt();
        go("/helper?floor=1&heroId=" + helper);
        fails("/helper?floor=1&heroId=" + helpers.get(1).path("heroId").asInt()); // mỗi tầng chọn một lần
        assertThat(line(0, "[" + a + "," + b + ",-1,null,null]").path("teams")).hasSize(1);
        assertThat(line(1, "[" + a + ",null,null,null,null]").path("teams").get(0).path("slots").get(0).isNull()).isTrue(); // tướng rời đội cũ
        line(0, "[" + a + "," + b + ",-1,null,null]");

        JsonNode f = go("/fight?floor=1&level=0");
        assertThat(f.path("battles")).hasSize(1);
        assertThat(f.path("battles").get(0).path("maxRounds").asInt()).isEqualTo(15);
        if (f.path("victory").asBoolean()) {
            int expect = 16000 - 1000 * f.path("rounds").asInt() - 100 * f.path("deaths").asInt();
            assertThat(f.path("points").asInt()).isEqualTo(Math.max(0, expect));
            assertThat(f.path("duelKing").path("floors").get(0).path("rolls")).hasSize(2);
        }

        // còn một thủ vệ: hạ nốt thì qua tầng, nhận thưởng một lần, mở tầng 2
        edit(r -> { r.floors.get(0).done = 0b11110; r.floors.get(0).points = new int[]{0, 12000, 12000, 12000, 12000}; r.floors.get(0).rolls.clear();
            r.floors.get(0).cards = new java.util.ArrayList<>(java.util.List.of(1710101, 1710201, 1710401, 1720101)); });
        boolean won = false;
        for (int i = 0; i < 12 && !won; i++) {
            f = go("/fight?floor=1&level=0");
            won = f.path("victory").asBoolean();
        }
        assertThat(won).as("5 sao có trợ chiến và 4 thẻ hạ được thủ vệ 79 nghìn lực chiến").isTrue();
        assertThat(f.path("floorCleared").asBoolean()).isTrue();
        assertThat(f.path("award")).hasSize(3);
        d = f.path("duelKing");
        assertThat(d.path("floors")).hasSize(2);
        int best = d.path("floors").get(0).path("best").asInt();
        assertThat(best).isBetween(48000, 64000);
        assertThat(d.path("floors").get(0).path("rank").asInt()).isEqualTo(1);

        d = go("/reset?floor=1");
        assertThat(d.path("floors").get(0).path("best").asInt()).isEqualTo(best);
        assertThat(d.path("floors").get(0).path("cards")).isEmpty();
        assertThat(d.path("floors").get(0).path("cleared").asBoolean()).isTrue();

        JsonNode rank = json(get(API + "/floor-rank?floor=1"));
        assertThat(rank).hasSize(1);
        assertThat(rank.get(0).path("heroes")).isNotEmpty();
        assertThat(json(get("/api/ranks/DUELKING")).path("me").path("valueText").asLong()).isEqualTo(best * 100L + 1);
        assertThat(json(get(API + "/rewards")).path("floors")).hasSize(11);
    }

    @Test
    void cardMustBeChosenBeforeTheNextFight() throws Exception {
        json(get(API));
        line(0, "[" + hero(43513L, 5) + ",null,null,null,null]");
        edit(r -> r.floors.get(0).rolls = new java.util.ArrayList<>(java.util.List.of(1710101, 1710201)));
        fails("/fight?floor=1&level=1");
        fails("/card?floor=1&index=2");
        JsonNode d = go("/card?floor=1&index=1");
        assertThat(d.path("floors").get(0).path("cards").get(0).path("itemId").asInt()).isEqualTo(1710201);
        assertThat(d.path("floors").get(0).path("rolls")).isEmpty();
    }

    @Test
    void weekEndPaysMailAndNextWeekCanSweep() throws Exception {
        json(get(API));
        edit(r -> {
            OriginalDuelKingService.FloorRun one = r.floors.get(0);
            r.floors.clear();
            for (int i = 0; i < 4; i++) {
                OriginalDuelKingService.FloorRun f = new OriginalDuelKingService.FloorRun();
                f.buffs = one.buffs;
                f.cleared = true;
                f.best = 50_000 + i;
                r.floors.add(f);
            }
        });
        OriginalModeRun row = runRepo.findByPlayerIdAndMode(playerId, "DUELKING").orElseThrow();
        row.setScore(200_006 * 100L + 4);
        runRepo.save(row);
        on(MONDAY.plusDays(6).atTime(23, 5));
        assertThat(json(get(API)).path("running").asBoolean()).isFalse();
        fails("/reset?floor=1");
        assertThat(json(get("/api/original/mail")).toString()).contains("Vương Quốc Quyết Đấ");

        on(MONDAY.plusDays(7).atTime(5, 0));
        JsonNode d = json(get(API));
        assertThat(d.path("floors")).hasSize(1);
        assertThat(d.path("lastReached").asInt()).isEqualTo(4);
        assertThat(d.path("autoTo").asInt()).isEqualTo(3);
        JsonNode a = go("/auto");
        assertThat(a.path("award")).isNotEmpty();
        assertThat(a.path("duelKing").path("floors")).hasSize(4);
        assertThat(a.path("duelKing").path("floors").get(2).path("best").asInt()).isEqualTo(50_002);
        assertThat(a.path("duelKing").path("autoTo").asInt()).isZero();
        fails("/auto");
    }
}
