package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalOceanCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalOceanService;
import com.academy.arena.service.OriginalOceanService.Run;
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
import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Suton Oshan: thứ tự ba đường, giới hạn đội hình, lượt theo ngày, Boss chọn sao, cài lại theo tháng, sao mở hàng ở tiệm. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:ocean_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalOceanIntegrationTest {

    private static final String API = "/api/original/ocean";
    private static final LocalDate FIRST = LocalDate.of(2030, 1, 1);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalOceanService service;
    @Autowired private OriginalOceanCatalog catalog;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(FIRST);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(160);
        playerRepo.save(p);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(8, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(String url) throws Exception {
        return mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().is4xxClientError()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private void line(boolean boss, String slots) throws Exception {
        json(post(API + "/lineup?boss=" + boss).contentType(MediaType.APPLICATION_JSON).content("{\"pattern\":\"BALANCED\",\"slots\":" + slots + "}"));
    }

    private void edit(Consumer<Run> change) {
        OriginalModeRun row = runRepo.findByPlayerIdAndMode(playerId, "OCEAN").orElseThrow();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, row.getPeriodDay(), r);
    }

    private long hero(long kind) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(kind);
        h.setStars(13);
        h.setLevel(340);
        h.setBreakthrough(6);
        return heroRepo.save(h).getId();
    }

    private JsonNode module(JsonNode ocean, int n) { return ocean.path("modules").get(n - 1); }

    private int state(JsonNode ocean, int road, int level) { return module(ocean, 1).path("cells").get((road - 1) * 4 + level - 1).path("state").asInt(); }

    @Test
    void middleRoadOpensTheSideRoadsAndTheBoss() throws Exception {
        JsonNode d = json(get(API));
        assertThat(d.path("difficulty").asInt()).isEqualTo(1);
        assertThat(d.path("modules")).hasSize(10);
        assertThat(d.path("tries").asInt()).isEqualTo(5);
        assertThat(state(d, 2, 1)).isEqualTo(1);
        assertThat(state(d, 1, 1)).isZero();
        assertThat(module(d, 1).path("maxStars").asInt()).isEqualTo(4);
        assertThat(refused("/fight?module=1&road=1&level=1")).contains("giữa đường");
        assertThat(refused("/fight-boss?module=1")).contains("ải cài trước");

        // Thor là Thần Minh nên ải 1-Giữa-1 (cần Khoa Học, tối đa 2 Chiến Binh) từ chối đội này
        long thor = hero(43513L);
        line(false, "[" + thor + ",null,null,null,null]");
        String limit = json(get(API + "/stage?module=1&road=2&level=1")).path("limit").asText();
        assertThat(refused("/fight?module=1&road=2&level=1")).contains(limit);

        line(false, "[" + thor + "," + hero(52513L) + "," + hero(44516L) + "," + hero(42515L) + ",null]");
        edit(r -> { r.modules.get(0).roads = new int[]{0, 3, 0}; });
        assertThat(catalog.limit(catalog.cell(1, 1, 2, 4).limitId()).text()).contains("Thần Minh");
        JsonNode f = null;
        for (int i = 0; i < 30 && (f == null || !f.path("passed").asBoolean()); i++) f = json(post(API + "/fight?module=1&road=2&level=4"));
        assertThat(f.path("passed").asBoolean()).as("tướng 13 sao cấp 340 hạ được ải 930 nghìn lực chiến").isTrue();
        assertThat(f.path("battle").path("maxRounds").asInt()).isEqualTo(10);
        assertThat(f.path("award")).isNotEmpty();
        d = f.path("ocean");
        assertThat(d.path("tries").asInt()).isEqualTo(4);
        assertThat(state(d, 1, 1)).isEqualTo(1);
        assertThat(state(d, 3, 1)).isEqualTo(1);
        assertThat(module(d, 1).path("bossOpen").asBoolean()).isTrue();
        assertThat(refused("/fight?module=1&road=2&level=4")).contains("Đã vượt");
    }

    @Test
    void bossStarsPayOnceAndUnlockTheShop() throws Exception {
        json(get(API));
        edit(r -> r.modules.get(0).roads = new int[]{0, 4, 0});
        JsonNode stage = json(get(API + "/boss?module=1"));
        assertThat(stage.path("maxBuffs").asInt()).isEqualTo(2);
        assertThat(stage.path("buffs")).hasSize(6);
        assertThat(stage.path("guest").path("heroId").asInt()).isEqualTo(23509);
        line(true, "[" + hero(43513L) + "," + hero(52513L) + ",-1,null,null]");
        List<Integer> one = new ArrayList<>();
        stage.path("buffs").forEach(b -> { if (b.path("type").asInt() == 1) one.add(b.path("skills").get(0).path("id").asInt()); });
        assertThat(refused("/fight-boss?module=1&buffs=" + one.get(0) + "," + one.get(1))).contains("Mỗi trang");

        JsonNode f = null;
        for (int i = 0; i < 15 && (f == null || !f.path("passed").asBoolean()); i++) f = json(post(API + "/fight-boss?module=1&buffs=" + one.get(0)));
        assertThat(f.path("passed").asBoolean()).isTrue();
        assertThat(f.path("stars").asInt()).isEqualTo(1);
        JsonNode d = f.path("ocean");
        assertThat(module(d, 1).path("stars").asInt()).isEqualTo(1);
        assertThat(module(d, 2).path("open").asBoolean()).isTrue();
        assertThat(d.path("tries").asInt()).isEqualTo(5); // Boss không tốn lượt
        assertThat(refused("/fight-boss?module=1&buffs=" + one.get(0))).contains("1 sao");
        assertThat(json(get("/api/ranks/OCEAN")).path("entries")).isEmpty(); // chưa đủ 10 sao

        // đủ 5 sao trong tháng này thì tiệm #42 mở món đầu tiên cần sao
        OriginalModeRun row = runRepo.findByPlayerIdAndMode(playerId, "OCEAN").orElseThrow();
        row.setPeriodDay(GameTime.today().withDayOfMonth(1).toEpochDay());
        row.setScore(1_012L);
        runRepo.save(row);
        int open = 0;
        int shut = 0;
        for (JsonNode g : json(get("/api/original/shop/42")).path("goods")) {
            if (g.path("buyStarMin").asInt() == 0) continue;
            if (g.path("starUnlocked").asBoolean()) open++; else shut++;
        }
        assertThat(open).isEqualTo(2);
        assertThat(shut).isEqualTo(13);
        assertThat(json(get("/api/ranks/OCEAN")).path("entries")).hasSize(1);
    }

    @Test
    void triesAddUpDailyAndTheMonthStartsOver() throws Exception {
        json(get(API));
        on(FIRST.plusDays(1));
        assertThat(json(get(API)).path("tries").asInt()).isEqualTo(10);
        on(FIRST.plusDays(9));
        assertThat(json(get(API)).path("tries").asInt()).isEqualTo(15);
        on(FIRST.plusDays(28));
        assertThat(json(get(API)).path("unlimited").asBoolean()).isTrue();
        edit(r -> { r.modules.get(0).bossWon = true; r.modules.get(0).stars = 3; });
        on(FIRST.plusMonths(1));
        JsonNode d = json(get(API));
        assertThat(d.path("tries").asInt()).isEqualTo(5);
        assertThat(d.path("totalStars").asInt()).isZero();
        assertThat(d.path("unlimited").asBoolean()).isFalse();
        assertThat(json(get(API + "/rewards"))).hasSize(120);
    }
}
