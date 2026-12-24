package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalChessCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalChessService;
import com.academy.arena.service.OriginalChessService.Run;
import com.academy.arena.service.OriginalRewardService;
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

/** Mê Cung Bàn Cờ: xúc xắc, nhặt quân cờ, đánh Thủ Vệ, vũ khí chuyên thuộc tạm thời, lùi tầng và thưởng tuần. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:chess_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalChessIntegrationTest {

    private static final String API = "/api/original/chess";
    /** Thứ Hai. */
    private static final LocalDate MONDAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalRewardService rewards;
    @Autowired private OriginalChessService service;
    @Autowired private OriginalChessCatalog catalog;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(MONDAY.atTime(6, 0));
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        level(70);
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

    private void conflict(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().isConflict()); }

    private void level(int lv) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(10_000L);
        playerRepo.save(p);
    }

    private OriginalModeRun row() { return runRepo.findByPlayerIdAndMode(playerId, "CHESS").orElseThrow(); }

    private Run run() { return store.read(row(), Run.class); }

    private void edit(Consumer<Run> change) {
        OriginalModeRun row = row();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, row.getPeriodDay(), r);
    }

    @Test
    void diceMovesCollectPiecesAndLosingKeepsThemForTheRetry() throws Exception {
        level(69);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        level(70);
        JsonNode d = json(get(API));
        assertThat(d.path("dice").asInt()).isEqualTo(5);
        assertThat(d.path("cells")).hasSize(17);
        assertThat(d.path("bossReward")).hasSize(2);
        conflict("/challenge");

        long redId = catalog.redDice();
        int cell = 1;
        while (cell < 17) {
            if (run().dice == 0) edit(r -> r.dice = 5);
            JsonNode s = go("/move");
            assertThat(s.path("from").asInt()).isEqualTo(cell);
            assertThat(s.path("red").asBoolean()).isFalse();
            cell = Math.min(17, cell + s.path("rolled").asInt());
            d = s.path("chess");
            assertThat(d.path("cell").asInt()).isEqualTo(cell);
            boolean chest = catalog.event(1, cell).type() == OriginalChessCatalog.CHEST;
            assertThat(s.path("award").isEmpty()).isEqualTo(!chest); // rương chỉ mở khi dừng đúng ô
        }
        conflict("/move");
        int pieces = 0;
        for (int i = 1; i <= 17; i++) if (catalog.event(1, i).type() == OriginalChessCatalog.PIECE) pieces++;
        assertThat(count(d)).isEqualTo(pieces);

        // tầng 1 có 86.255 lực chiến nên tài khoản mới thua: về ô đầu, quân cờ cộng dồn
        JsonNode b = go("/challenge");
        assertThat(b.path("victory").asBoolean()).isFalse();
        assertThat(b.path("battle").path("maxRounds").asInt()).isEqualTo(10);
        assertThat(b.path("chess").path("cell").asInt()).isEqualTo(1);
        assertThat(b.path("chess").path("retries").asInt()).isEqualTo(1);
        assertThat(count(b.path("chess"))).isEqualTo(pieces);

        // hết xúc xắc trắng thì dùng xúc xắc đỏ, hết cả hai thì báo lỗi
        edit(r -> r.dice = 0);
        rewards.addStack(playerId, (int) redId, 1 - rewards.stackCount(playerId, (int) redId));
        assertThat(go("/move").path("red").asBoolean()).isTrue();
        edit(r -> r.cell = 1);
        conflict("/move");
        assertThat(go("/buy?count=2").path("dice").asInt()).isEqualTo(2);
        conflict("/buy?count=5"); // còn 4 lượt trong ngày
        assertThat(playerRepo.findById(playerId).orElseThrow().getGems()).isEqualTo(9_800L);

        on(MONDAY.atTime(13, 0)); // 12 giờ thêm 5
        assertThat(json(get(API)).path("dice").asInt()).isEqualTo(7);
        on(MONDAY.plusDays(3).atTime(13, 0));
        assertThat(json(get(API)).path("dice").asInt()).isEqualTo(20);
    }

    private static int count(JsonNode chess) {
        int n = 0;
        for (JsonNode x : chess.path("buffs")) n += x.path("count").asInt();
        return n;
    }

    @Test
    void winningClimbsAndTheWeekPaysByFloorThenStepsBack() throws Exception {
        json(get(API));
        edit(r -> { r.floor = 12; r.cell = 17; r.bossDone = true; r.cleared = 11; r.picks = 1; });
        assertThat(go("/next").path("floor").asInt()).isEqualTo(13);
        conflict("/next");
        assertThat(row().getScore()).isEqualTo(12);
        JsonNode board = json(get("/api/ranks/CHESS"));
        assertThat(board.path("myRank").asInt()).isEqualTo(1);

        // vũ khí chuyên thuộc: tướng 10 sao trở lên, một lần mỗi tướng
        OriginalHeroInstance h = heroRepo.findByPlayerIdOrderByIdAsc(playerId).get(0);
        mockMvc.perform(post(API + "/activate?heroId=" + h.getId()).session(session).with(csrf())).andExpect(status().is4xxClientError());
        OriginalHeroInstance strong = new OriginalHeroInstance();
        strong.setPlayerId(playerId);
        strong.setOriginalHeroId(43513L);
        strong.setStars(10);
        strong.setLevel(100);
        strong = heroRepo.save(strong);
        long id = strong.getId();
        assertThat(json(get(API + "/exclusives"))).anyMatch(x -> x.path("id").asLong() == id && x.path("now").isNull() && x.path("next").path("grade").asInt() > 0);
        JsonNode d = go("/activate?heroId=" + id);
        assertThat(d.path("picks").asInt()).isZero();
        assertThat(d.path("boosted")).hasSize(1);
        conflict("/activate?heroId=" + id);

        on(MONDAY.plusDays(6).atTime(23, 30)); // đóng cửa
        conflict("/move");
        assertThat(json(get(API)).path("running").asBoolean()).isFalse();
        String mail = json(get("/api/original/mail")).toString();
        assertThat(mail).contains("Bàn Cờ");
        int mails = mail.split("Thưởng XH Mê Cung Bàn Cờ", -1).length;
        service.settleWeek();
        assertThat(json(get("/api/original/mail")).toString().split("Thưởng XH Mê Cung Bàn Cờ", -1)).hasSize(mails); // không phát hai lần

        on(MONDAY.plusDays(7).atTime(4, 0)); // trước 5 giờ vẫn là tuần cũ
        assertThat(json(get(API)).path("floor").asInt()).isEqualTo(13);
        on(MONDAY.plusDays(7).atTime(5, 0));
        d = json(get(API));
        assertThat(d.path("running").asBoolean()).isTrue();
        assertThat(d.path("floor").asInt()).isEqualTo(5); // tầng 11..20 lùi 8
        assertThat(d.path("boosted")).isEmpty();
        assertThat(row().getScore()).isZero();
    }
}
