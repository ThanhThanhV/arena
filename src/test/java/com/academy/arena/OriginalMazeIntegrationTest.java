package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalMazeCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalMazeService;
import com.academy.arena.service.OriginalMazeService.Run;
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
import java.util.List;
import java.util.function.Consumer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Mê Cung Ảo Cảnh: 1 đấu 1 giữ HP, mở ô theo Thủ Vệ, ô sự kiện, thuốc, tiệm, mốc thưởng, sang tầng và cài lại. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:maze_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalMazeIntegrationTest {

    private static final String API = "/api/original/maze";
    private static final LocalDate DAY = LocalDate.ofEpochDay(LocalDate.of(2030, 1, 7).toEpochDay() / 2 * 2);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalMazeService service;
    @Autowired private OriginalMazeCatalog catalog;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    private List<Long> heroes;

    @BeforeEach
    void setUp() throws Exception {
        on(DAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        OriginalHeroInstance second = new OriginalHeroInstance();
        second.setPlayerId(playerId);
        second.setOriginalHeroId(43513L);
        second.setStars(5);
        heroRepo.save(second);
        List<OriginalHeroInstance> all = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        all.forEach(h -> h.setLevel(80));
        heroes = heroRepo.saveAll(all).stream().map(OriginalHeroInstance::getId).toList();
        level(80);
    }

    @AfterEach
    void restoreClock() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(12, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private JsonNode go(String url) throws Exception { return json(post(API + url)); }

    private JsonNode start(List<Long> ids) throws Exception {
        return json(post(API + "/start").contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(ids)));
    }

    private void conflict(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().isConflict()); }

    private void level(int lv) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(50_000L);
        p.setGold(50_000_000L);
        playerRepo.save(p);
    }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    private Run run() { return store.read(row(), Run.class); }

    private OriginalModeRun row() { return runRepo.findByPlayerIdAndMode(playerId, "MAZE").orElseThrow(); }

    private void edit(Consumer<Run> change) {
        OriginalModeRun row = row();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, row.getPeriodDay(), r);
    }

    private static JsonNode cell(JsonNode maze, int pos) { return maze.path("cells").get(pos - 1); }

    /** Tìm mẫu tầng có ô loại type và đặt mê cung sang mẫu đó, trả về vị trí ô. */
    private int useMouldWith(int type) {
        for (int mould = 1; mould <= 20; mould++) {
            for (int pos = 1; pos <= 25; pos++) {
                if (catalog.place(mould, pos).type() != type) continue;
                int m = mould;
                edit(r -> { r.mould = m; r.done.clear(); r.bossHp = new java.util.ArrayList<>(List.of(1.0, 1.0, 1.0, 1.0, 1.0)); });
                return pos;
            }
        }
        throw new AssertionError("Không có ô loại " + type);
    }

    @Test
    void duelsOpenTheMapAndPeriodStepsBackFiveLayers() throws Exception {
        level(39);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        level(80);
        assertThat(json(get(API)).path("started").asBoolean()).isFalse();
        conflict("/fight?guard=1");
        mockMvc.perform(post(API + "/start").session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON).content("[]")).andExpect(status().is4xxClientError());
        JsonNode d = start(heroes);
        assertThat(d.path("heroes")).hasSize(heroes.size());
        mockMvc.perform(post(API + "/start").session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                .content(mapper.writeValueAsString(heroes))).andExpect(status().isConflict()); // giữa đường không đổi tướng
        assertThat(cell(d, 1).path("state").asInt()).isZero();
        conflict("/fight?guard=5"); // Boss chưa hiện
        conflict("/fight?guard=1&skip=true"); // bỏ qua mở sau tầng 2

        edit(r -> { r.hp.put(heroes.get(0), 0.5); r.bossHp.set(0, 0.0001); });
        JsonNode b = go("/fight?guard=1");
        assertThat(b.path("victory").asBoolean()).isTrue();
        assertThat(b.path("battle").path("initialUnits")).hasSize(2); // 1 đấu 1
        for (JsonNode u : b.path("battle").path("initialUnits")) {
            if (u.path("playerSide").asBoolean()) assertThat(u.path("currentHp").asDouble() / u.path("maxHp").asDouble()).isBetween(0.49, 0.62);
        }
        d = b.path("maze");
        assertThat(d.path("kills").asInt()).isEqualTo(1);
        assertThat(cell(d, 7).path("state").asInt()).isEqualTo(2);
        assertThat(cell(d, 1).path("state").asInt()).isPositive(); // ô chỉ do Thủ Vệ 1 canh
        assertThat(cell(d, 3).path("state").asInt()).isZero(); // còn Thủ Vệ 2

        // thua vẫn giữ HP của Thủ Vệ
        edit(r -> { r.layer = 150; r.hp.put(r.selected, 0.0001); r.bossHp.set(1, 0.3); });
        long loser = run().selected;
        b = go("/fight?guard=2");
        assertThat(b.path("victory").asBoolean()).isFalse();
        assertThat(run().bossHp.get(1)).isBetween(0.1, 0.9);
        assertThat(run().selected).isNotEqualTo(loser); // tự chuyển sang tướng còn sống
        conflict("/select?heroId=" + loser);
        edit(r -> r.layer = 1);

        conflict("/next");
        edit(r -> r.poison = 1);
        long before = gems();
        go("/poison?guard=2"); // dùng thuốc có sẵn
        long spent = before - gems();
        go("/poison?guard=3"); // hết thuốc: 30 Kim Cương
        go("/poison?guard=4");
        assertThat(spent).isLessThanOrEqualTo(0);
        d = go("/poison?guard=5").path("maze");
        assertThat(d.path("kills").asInt()).isEqualTo(5);
        assertThat(d.path("poisonLeft").asInt()).isEqualTo(1);
        assertThat(d.path("goalReady").asBoolean()).isTrue();
        assertThat(go("/goal").path("award")).anyMatch(a -> a.path("itemId").asInt() == 1012 && a.path("count").asInt() == 10);
        conflict("/goal");
        JsonNode next = go("/next");
        assertThat(next.path("maze").path("layer").asInt()).isEqualTo(2);
        assertThat(next.path("maze").path("maxLayer").asInt()).isEqualTo(2);

        edit(r -> r.maxLayer = 30);
        json(get(API));
        on(DAY.plusDays(1));
        assertThat(json(get(API)).path("started").asBoolean()).isTrue();
        on(DAY.plusDays(2));
        d = json(get(API));
        assertThat(d.path("started").asBoolean()).isFalse();
        assertThat(d.path("layer").asInt()).isEqualTo(25);
        assertThat(d.path("kills").asInt()).isZero();
    }

    @Test
    void eventsPotionsAndShops() throws Exception {
        json(get(API));
        start(heroes);
        int quiz = useMouldWith(OriginalMazeCatalog.QUIZ);
        conflict("/answer?pos=" + quiz + "&choice=1"); // còn khóa
        openAll();
        JsonNode d = json(get(API));
        assertThat(d.path("quizzes")).anyMatch(q -> q.path("pos").asInt() == quiz && q.path("answers").size() == 3);
        JsonNode a = go("/answer?pos=" + quiz + "&choice=2");
        assertThat(a.path("correct").asInt()).isEqualTo(1);
        assertThat(a.path("award")).isNotEmpty(); // trả lời sai không bị phạt
        conflict("/answer?pos=" + quiz + "&choice=1");

        int divine = useMouldWith(OriginalMazeCatalog.DIVINE);
        openAll();
        long before = gems();
        a = go("/divine?pos=" + divine + "&card=4");
        assertThat(a.path("multiple").asInt()).isBetween(110, 130);
        assertThat(gems() - before).isEqualTo(200L * a.path("multiple").asInt() / 100 - 200);

        int box = useMouldWith(OriginalMazeCatalog.BOX);
        openAll();
        edit(r -> r.keys = 0);
        conflict("/box?pos=" + box);
        int mould = run().mould;
        for (int pos = 1; pos <= 25; pos++) if (catalog.place(mould, pos).type() == OriginalMazeCatalog.KEY) go("/key?pos=" + pos);
        assertThat(run().keys).isEqualTo(1);
        assertThat(go("/box?pos=" + box).path("award")).hasSize(1);

        // hạ Thủ Vệ cuối thì các ô tự động được nhận: thưởng, buff, tiệm
        useMouldWith(OriginalMazeCatalog.SHOP);
        edit(r -> { r.goods.clear(); r.buffs.clear(); r.poison = 5; r.usedPoison = 0; });
        for (int g = 1; g <= 4; g++) d = go("/poison?guard=" + g).path("maze");
        assertThat(d.path("goods")).isNotEmpty();
        before = gems();
        int price = d.path("goods").get(0).path("costId").asInt() == 8002 ? d.path("goods").get(0).path("price").asInt() : 0;
        JsonNode buy = go("/buy?index=0");
        assertThat(buy.path("award")).hasSize(1);
        assertThat(buy.path("maze").path("goods").get(0).path("soldOut").asBoolean()).isTrue();
        if (buy.path("award").get(0).path("itemId").asInt() != 8002) assertThat(before - gems()).isEqualTo(price);
        conflict("/buy?index=0");
        int goods = buy.path("maze").path("goods").size();
        edit(r -> r.summon = 1);
        assertThat(go("/summon").path("goods").size()).isEqualTo(goods + 1);
        conflict("/summon");

        edit(r -> { r.potion = 1; r.hp.put(heroes.get(0), 0.3); });
        go("/potion?heroId=" + heroes.get(0));
        assertThat(run().hp.get(heroes.get(0))).isEqualTo(0.8);
        conflict("/potion?heroId=" + heroes.get(0));
        conflict("/sweep"); // chưa đủ lực chiến

        JsonNode board = json(get("/api/ranks/MAZE"));
        assertThat(board.path("myRank").asInt()).isEqualTo(1);
        assertThat(board.path("me").path("valueText").asLong()).isGreaterThan(100_000L);
    }

    private void openAll() { edit(r -> r.bossHp = new java.util.ArrayList<>(List.of(0.0, 0.0, 0.0, 0.0, 1.0))); }
}
