package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalConquerService;
import com.academy.arena.service.OriginalConquerService.Cell;
import com.academy.arena.service.OriginalConquerService.Run;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.RivalSquadService.Squad;
import com.academy.arena.service.WelfareService;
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
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.LocalDate;
import java.util.List;
import java.util.function.Consumer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doReturn;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Xâm Lược Xeno: đi hết 3 tầng, chip, tướng thuê, hồi phục, cửa hàng, đổi độ khó theo kỳ và càn quét. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:conquer_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalConquerIntegrationTest {

    private static final String API = "/api/original/conquer";
    /** Ngày đầu một kỳ 48 giờ. */
    private static final LocalDate DAY = LocalDate.ofEpochDay(LocalDate.of(2030, 1, 7).toEpochDay() / 2 * 2);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalRewardService rewards;
    @Autowired private OriginalConquerService service;
    @Autowired private GuestCleanupService cleanup;
    @MockitoSpyBean private WelfareService welfare;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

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
        List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        heroes.forEach(h -> h.setLevel(60));
        heroRepo.saveAll(heroes);
        level(60);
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

    private void conflict(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().isConflict()); }

    private void level(int lv) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(50_000L);
        playerRepo.save(p);
    }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    private Run run() { return store.read(row(), Run.class); }

    private OriginalModeRun row() { return runRepo.findByPlayerIdAndMode(playerId, "CONQUER").orElseThrow(); }

    private void edit(Consumer<Run> change) {
        OriginalModeRun row = row();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, row.getPeriodDay(), r);
    }

    /** Đội Thủ Vệ và Thủ Lĩnh yếu đi để trận nào cũng thắng. */
    private static void weaken(Run r) {
        for (Cell c : r.cells) {
            if (c.rival != null) c.rival = new Squad(c.rival.name(), c.rival.level(), c.rival.headModel(), c.rival.power(), 0.0001, c.rival.heroes());
            c.bossHp = 0.000001;
            c.bossLevel = 1;
        }
    }

    private static JsonNode cell(JsonNode conquer, int id) { return conquer.path("cells").get(id - 1); }

    private static JsonNode reachable(JsonNode conquer) {
        for (JsonNode c : conquer.path("cells")) if (c.path("state").asInt() == 2) return c;
        return null;
    }

    /** Đi tới ô chọn được đầu tiên cho tới khi đứng ở ô 19. */
    private JsonNode walk() throws Exception {
        edit(OriginalConquerIntegrationTest::weaken);
        JsonNode d = json(get(API));
        for (JsonNode c = reachable(d); c != null; c = reachable(d)) {
            int id = c.path("id").asInt();
            String q = "?cell=" + id;
            switch (c.path("type").asInt()) {
                case 1 -> {
                    JsonNode b = go("/challenge" + q);
                    assertThat(b.path("victory").asBoolean()).isTrue();
                    assertThat(b.path("award")).isNotEmpty();
                    assertThat(b.path("battle").path("maxRounds").asInt()).isEqualTo(20);
                    d = b.path("conquer");
                    assertThat(cell(d, id).path("type").asInt()).isEqualTo(id == 19 && d.path("floor").asInt() % 100 == 3 ? 0 : 5); // ô cuối tầng 3 không có chip
                    for (JsonNode o : d.path("cells")) {
                        if (o.path("id").asInt() != id && o.path("row").asInt() == c.path("row").asInt()) assertThat(o.path("state").asInt()).isEqualTo(1);
                    }
                }
                case 2 -> {
                    assertThat(c.path("offers")).hasSize(3);
                    d = go("/hire" + q + "&id=2");
                }
                case 3 -> d = go("/fountain" + q);
                case 4 -> d = go("/revive" + q);
                case 5 -> {
                    assertThat(c.path("chips")).hasSizeLessThanOrEqualTo(3).isNotEmpty();
                    int before = d.path("chips").size();
                    d = go("/chip" + q + "&id=" + c.path("chips").get(0).path("id").asInt());
                    assertThat(d.path("chips")).hasSize(before + 1);
                }
                case 6 -> {
                    assertThat(c.path("goods")).hasSize(4);
                    d = go("/leave-shop" + q);
                }
                case 7 -> d = go("/challenge" + q).path("conquer");
                default -> throw new AssertionError("Loại ô lạ " + c);
            }
            assertThat(d.path("cells")).hasSize(19);
        }
        assertThat(cell(d, 19).path("state").asInt()).isEqualTo(3);
        return d;
    }

    private void clearThreeFloors() throws Exception {
        for (int layer = 1; layer <= 3; layer++) {
            walk();
            conflict("/next"); // chưa mở rương
            JsonNode box = go("/box");
            assertThat(box.path("award")).isNotEmpty();
            conflict("/box");
            if (layer < 3) assertThat(go("/next").path("floor").asInt() % 100).isEqualTo(layer + 1);
            else conflict("/next");
        }
    }

    @Test
    void threeFloorsRaiseDifficultyAndAnUnfinishedFloorLowersIt() throws Exception {
        level(29);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        conflict("/box");
        level(60);
        JsonNode d = json(get(API));
        assertThat(d.path("floor").asInt()).isEqualTo(101);
        assertThat(d.path("difficulty").asText()).isEqualTo("D");
        assertThat(d.path("secondsLeft").asLong()).isEqualTo(36 * 3600);
        assertThat(cell(d, 1).path("state").asInt()).isEqualTo(3);
        assertThat(cell(d, 2).path("state").asInt()).isEqualTo(2);
        assertThat(cell(d, 5).path("state").asInt()).isEqualTo(0);
        conflict("/challenge?cell=5"); // chưa đi tới
        JsonNode rival = cell(d, 3);
        assertThat(rival.path("ratio").asInt()).isBetween(30, 60);
        assertThat(rival.path("heroes")).hasSize(5);

        clearThreeFloors();
        Run r = run();
        assertThat(r.cleared).isEqualTo(3);
        assertThat(r.medal).isPositive();
        assertThat(rewards.stackCount(playerId, 8010)).isGreaterThanOrEqualTo(r.medal);

        on(DAY.plusDays(1));
        assertThat(json(get(API)).path("floor").asInt()).isEqualTo(103); // cùng kỳ
        on(DAY.plusDays(2));
        d = json(get(API));
        assertThat(d.path("floor").asInt()).isEqualTo(201);
        assertThat(d.path("chips")).isEmpty();
        assertThat(d.path("lastDifficulty").asText()).isEqualTo("D");
        assertThat(d.path("lastLayer").asInt()).isEqualTo(3);

        on(DAY.plusDays(4)); // không vào thì giữ độ khó
        assertThat(json(get(API)).path("floor").asInt()).isEqualTo(201);
        go("/challenge?cell=3");
        on(DAY.plusDays(6)); // có đánh nhưng chưa vượt tầng 1
        assertThat(json(get(API)).path("floor").asInt()).isEqualTo(101);
    }

    @Test
    void hpChipsHiresShopAndStoneLastForTheWholePeriod() throws Exception {
        json(get(API));
        long[] own = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream().mapToLong(OriginalHeroInstance::getId).toArray();
        // thua: HP đối thủ và HP phe ta đều giữ lại
        edit(r -> {
            Cell c = r.cells.get(2);
            c.rival = new Squad("Mạnh", 60, "", 1, 3.0, c.rival.heroes().stream()
                    .map(h -> new com.academy.arena.service.RivalSquadService.SquadHero(h.heroId(), h.cell(), h.level(), h.stars(), 0, 0.5)).toList());
        });
        JsonNode lost = go("/challenge?cell=3");
        assertThat(lost.path("victory").asBoolean()).isFalse();
        JsonNode d = lost.path("conquer");
        assertThat(cell(d, 3).path("state").asInt()).isEqualTo(2);
        assertThat(d.path("heroes")).anyMatch(h -> h.path("dead").asBoolean());
        assertThat(cell(d, 3).path("heroes")).anyMatch(h -> h.path("hpPercent").asInt() < 100);

        // tất cả đã gục thì không đánh được, Đá HP hồi sinh và tăng công một trận
        edit(r -> { for (long id : own) r.hp.put(id, 0.0); });
        conflict("/challenge?cell=3");
        long stones = rewards.stackCount(playerId, 1016);
        rewards.addStack(playerId, 1016, 1);
        d = go("/stone");
        assertThat(rewards.stackCount(playerId, 1016)).isEqualTo(stones);
        assertThat(d.path("rage").asBoolean()).isTrue();
        assertThat(d.path("heroes")).noneMatch(h -> h.path("dead").asBoolean());

        long atk = attack(go("/challenge?cell=3"));
        assertThat(run().rage).isFalse();
        edit(r -> { r.hp.clear(); r.chips.clear(); });
        long plain = attack(go("/challenge?cell=3"));
        assertThat((double) atk / plain).isBetween(1.29, 1.31);
        // Chip 10243: tất cả tướng +45% công
        edit(r -> { r.hp.clear(); r.chips.add(10243); });
        assertThat((double) attack(go("/challenge?cell=3")) / plain).isBetween(1.44, 1.46);

        // chip kích hoạt trong trận: gắn mọi loại cùng lúc, trận vẫn chạy hết và hiệu ứng đầu trận có trong biên bản
        edit(r -> {
            r.hp.clear();
            r.chips.addAll(List.of(10013, 10023, 10033, 10043, 10063, 10073, 10123, 10133, 10143, 10152, 10183, 10193, 10203, 10213, 10223,
                    10253, 10263, 10293, 10303, 10313, 10323, 10333));
            r.cells.get(2).rival = new Squad("Vừa sức", 60, "", 1, 0.6, r.cells.get(2).rival.heroes().stream()
                    .map(h -> new com.academy.arena.service.RivalSquadService.SquadHero(h.heroId(), h.cell(), h.level(), h.stars(), 0, 1.0)).toList());
        });
        JsonNode full = go("/challenge?cell=3").path("battle");
        assertThat(full.path("events").toString()).contains("[Thuật Khinh Linh]");
        edit(r -> { set(r, 3, 6, 60001); r.cell(3).goods = new java.util.ArrayList<>(List.of(0)); });

        // suối hồi 50% cho người còn sống, hộp trị liệu hồi sinh 70%
        edit(r -> { r.hp.clear(); r.hp.put(own[0], 0.2); r.hp.put(own[1], 0.0); set(r, 2, 3, 30001); });
        d = go("/fountain?cell=2");
        assertThat(run().hp.get(own[0])).isEqualTo(0.7);
        assertThat(run().hp.get(own[1])).isZero();
        assertThat(cell(d, 3).path("state").asInt()).isEqualTo(1);
        edit(r -> set(r, 4, 4, 40001));
        go("/revive?cell=4");
        assertThat(run().hp.get(own[1])).isEqualTo(0.7);

        // cửa hàng: mỗi ô mua một lần, mua rồi chỉ còn đi tiếp ở ô này
        edit(r -> { set(r, 7, 6, 60001); r.cell(7).goods = new java.util.ArrayList<>(List.of(0, 4, 8, 9)); });
        long before = gems();
        JsonNode buy = go("/buy?cell=7&position=1");
        assertThat(before - gems()).isEqualTo(240); // 600 giảm còn 40%
        assertThat(buy.path("award").get(0).path("itemId").asInt()).isEqualTo(1008);
        conflict("/buy?cell=7&position=1");
        assertThat(cell(buy.path("conquer"), 7).path("goods").get(1).path("soldOut").asBoolean()).isTrue();
        go("/leave-shop?cell=7");

        // tướng thuê ra trận cùng đội
        edit(r -> {
            set(r, 9, 2, 20001);
            r.cell(9).offers = new java.util.ArrayList<>(List.of(new OriginalConquerService.Hire(1, r.cells.get(18).rival.heroes().get(0), 1.0, 1234)));
        });
        d = go("/hire?cell=9&id=1");
        JsonNode hired = d.path("heroes").get(d.path("heroes").size() - 1);
        assertThat(hired.path("id").asLong()).isEqualTo(-1);
        assertThat(hired.path("leased").asBoolean()).isTrue();
        String team = "{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":-1},{\"slotIndex\":1,\"originalHeroInstanceId\":" + own[0] + "}]}";
        d = json(post(API + "/lineup").contentType(MediaType.APPLICATION_JSON).content(team));
        assertThat(d.path("lineup").path("slots").get(0).asLong()).isEqualTo(-1);
        mockMvc.perform(post(API + "/lineup").session(session).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                .content(team.replace(":-1", ":-9"))).andExpect(status().is4xxClientError());
        edit(r -> { r.cell(12).state = 2; r.hp.clear(); });
        edit(OriginalConquerIntegrationTest::weaken);
        JsonNode b = go("/challenge?cell=12");
        assertThat(count(b.path("battle").path("initialUnits"))).isEqualTo(2);
        assertThat(run().hp).containsKey(-1L);

        cleanup.purgeOrphanGuest(playerId);
        assertThat(runRepo.findByPlayerIdAndMode(playerId, "CONQUER")).isEmpty();
    }

    @Test
    void vipEightSweepsOnlyBeforeExploring() throws Exception {
        json(get(API));
        conflict("/sweep");
        doReturn(new WelfareService.VipPerks(8, 0, 0, 0, 0)).when(welfare).getVipPerks(any());
        assertThat(json(get(API)).path("canSweep").asBoolean()).isTrue();
        long before = gems();
        JsonNode s = go("/sweep");
        assertThat(before - gems()).isEqualTo(150);
        assertThat(s.path("award")).anyMatch(a -> a.path("itemId").asInt() == 8010 && a.path("count").asLong() == 2720);
        assertThat(s.path("conquer").path("floor").asInt()).isEqualTo(103);
        assertThat(s.path("conquer").path("boxOpen").asBoolean()).isTrue();
        conflict("/sweep");
        on(DAY.plusDays(2));
        JsonNode d = json(get(API));
        assertThat(d.path("floor").asInt()).isEqualTo(101);
        assertThat(d.path("lastAuto").asBoolean()).isTrue();
    }

    private static void set(Run r, int id, int type, int config) {
        Cell c = r.cells.get(id - 1);
        c.type = type;
        c.config = config;
        c.state = 2;
        c.rival = null;
    }

    private static long attack(JsonNode step) {
        for (JsonNode u : step.path("battle").path("initialUnits")) if (u.path("playerSide").asBoolean()) return u.path("atk").asLong();
        throw new AssertionError("Không có tướng phe ta");
    }

    private static int count(JsonNode units) {
        int n = 0;
        for (JsonNode u : units) if (u.path("playerSide").asBoolean()) n++;
        return n;
    }
}
