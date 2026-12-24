package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEventCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalEventService;
import com.academy.arena.service.OriginalPrivilegeService;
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
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Mạnh Hơn, Huấn Luyện Cực Hạn, Rút 1000. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:event_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalEventIntegrationTest {

    private static final String API = "/api/original/events";
    private static final LocalDateTime T0 = LocalDateTime.of(2030, 1, 1, 8, 0);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private OriginalEventService service;
    @Autowired private OriginalPrivilegeService privileges;
    @Autowired private OriginalEventCatalog catalog;
    @Autowired private ModeRunStore store;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        at(T0);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        level(200, 10_000);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        privileges.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void at(LocalDateTime t) {
        Clock c = Clock.fixed(t.atZone(GameTime.zone()).toInstant(), GameTime.zone());
        service.setClock(c);
        privileges.setClock(c);
    }

    private void level(int lv, long gems) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(gems);
        playerRepo.save(p);
    }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(MockHttpServletRequestBuilder req) throws Exception {
        return mockMvc.perform(req.session(session).with(csrf())).andExpect(status().is4xxClientError()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private JsonNode event(String id) throws Exception {
        for (JsonNode e : json(get(API))) if (id.equals(e.path("id").asText())) return e;
        throw new AssertionError(id);
    }

    @Test
    void giftFreeSlotsLadderAndDailyReset() throws Exception {
        assertThat(event("gift").path("ready").asBoolean()).isTrue();
        JsonNode g = json(get(API + "/gifts")).path("groups").get(0);
        assertThat(g.path("level").asInt()).isZero();
        long before = gems();
        g = json(post(API + "/gifts/buy?type=1")).path("gifts").path("groups").get(0);
        assertThat(gems()).as("gói miễn phí không trừ Kim Cương").isEqualTo(before);
        assertThat(g.path("level").asInt()).isEqualTo(1);
        assertThat(event("gift").path("ready").asBoolean()).isFalse();
        json(post(API + "/gifts/buy?type=1"));
        assertThat(gems()).isEqualTo(before - 100);

        at(T0.withHour(12));
        assertThat(json(get(API + "/gifts")).path("groups").get(0).path("level").asInt()).as("12h có lại gói miễn phí").isZero();
        json(post(API + "/gifts/buy?type=1"));
        g = json(get(API + "/gifts")).path("groups").get(0);
        assertThat(g.path("level").asInt()).as("vẫn giữ bậc đã mua").isEqualTo(2);

        level(200, 1_000_000);
        for (int i = 0; i < 6; i++) json(post(API + "/gifts/buy?type=1"));
        assertThat(json(get(API + "/gifts")).path("groups").get(0).path("soldOut").asBoolean()).isTrue();
        assertThat(refused(post(API + "/gifts/buy?type=1"))).contains("mua hết");
        at(T0.plusDays(1));
        json(post(API + "/gifts/buy?type=1"));
        assertThat(json(get(API + "/gifts")).path("groups").get(0).path("bought").asInt()).isZero();

        level(34, 1_000_000);
        assertThat(refused(post(API + "/gifts/buy?type=3"))).contains("35");
        level(200, 0);
        refused(post(API + "/gifts/buy?type=2"));
        assertThat(json(get(API + "/gifts")).path("groups").get(1).path("bought").asInt()).as("thiếu Kim Cương thì không ghi lượt mua").isZero();
    }

    @Test
    void trainingRunsByChapterClock() throws Exception {
        JsonNode t = json(get(API + "/training"));
        assertThat(t.path("chapter").asInt()).isEqualTo(1);
        assertThat(t.path("bosses").size()).isEqualTo(3);
        assertThat(t.path("bosses").get(0).path("reward").size()).isEqualTo(3);
        assertThat(refused(post(API + "/training/next"))).contains("BOSS");

        assertThat(refused(post(API + "/training/fight"))).contains("Chưa bày trận");
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(43513L);
        h.setStars(13);
        h.setLevel(340);
        h.setBreakthrough(6);
        long id = heroRepo.save(h).getId();
        json(put("/api/original-heroes/formation").contentType(MediaType.APPLICATION_JSON)
                .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + id + "}]}"));
        for (int boss = 1; boss <= 3; boss++) {
            JsonNode r = json(post(API + "/training/fight"));
            assertThat(r.path("victory").asBoolean()).isTrue();
            assertThat(r.path("award").size()).isEqualTo(3);
            assertThat(r.path("training").path("boss").asInt()).isEqualTo(boss + 1);
        }
        assertThat(refused(post(API + "/training/fight"))).contains("hạ hết");
        assertThat(json(post(API + "/training/next")).path("chapter").asInt()).as("chương 2 mở sẵn từ đầu").isEqualTo(2);

        // hết giờ chương 1 thì sang chương 2; chương 3 mở sau 24 giờ
        at(T0.plusHours(25));
        t = json(get(API + "/training"));
        assertThat(t.path("chapter").asInt()).isEqualTo(2);
        var row = store.row(playerId, "EVENT_TRAINING");
        OriginalEventService.TrainingRun run = store.read(row, OriginalEventService.TrainingRun.class);
        run.chapter = 3;
        run.boss = 1;
        run.start = T0.plusHours(20).atZone(GameTime.zone()).toInstant().toEpochMilli();
        store.save(row, 0, run);
        t = json(get(API + "/training"));
        assertThat(t.path("lockedMs").asLong()).isEqualTo(19 * 3_600_000L);
        assertThat(refused(post(API + "/training/fight"))).contains("chưa mở");
        run.boss = 4;
        store.save(store.row(playerId, "EVENT_TRAINING"), 0, run);
        assertThat(json(post(API + "/training/next")).path("chapter").asInt()).isEqualTo(4);

        at(T0.plusDays(40));
        assertThat(json(get(API + "/training")).path("over").asBoolean()).isTrue();
        assertThat(event("training").path("open").asBoolean()).isFalse();
    }

    private boolean hasIdleQuality(JsonNode risks, int quality) {
        for (JsonNode m : risks.path("missions")) if (m.path("quality").asInt() == quality) return true;
        return false;
    }

    private JsonNode product(JsonNode list, int id) {
        for (JsonNode p : list) if (p.path("id").asInt() == id) return p;
        throw new AssertionError(id);
    }

    @Test
    void diamondPrivilegesGuaranteeRiskMissions() throws Exception {
        level(200, 979);
        refused(post(API + "/store/buy?id=22004"));
        level(200, 980 + 1980 + 300);
        json(post(API + "/store/buy?id=22004"));
        json(post(API + "/store/buy?id=22005"));
        assertThat(gems()).isEqualTo(300);
        assertThat(refused(post(API + "/store/buy?id=22005"))).contains("Đã có");
        JsonNode ov = json(get("/api/original/risks"));
        assertThat(ov.path("privilegePurpleActive").asBoolean() && ov.path("privilegeOrangeActive").asBoolean()).isTrue();
        for (int free = 0; free < 2; free++) json(post("/api/original/risks/refresh"));
        assertThat(hasIdleQuality(json(post("/api/original/risks/refresh")).path("overview"), 3)).as("lượt trả phí đầu chắc chắn có nhiệm vụ Tím").isTrue();
        json(post("/api/original/risks/refresh"));
        assertThat(hasIdleQuality(json(post("/api/original/risks/refresh")).path("overview"), 4)).as("lượt trả phí thứ ba chắc chắn có nhiệm vụ Cam").isTrue();
    }

    @Test
    void timedPrivilegesChangeTheModes() throws Exception {
        level(200, 1_000_000);
        for (var p : store()) if (p.path("price").asInt() != 980 && p.path("price").asInt() != 1980) assertThat(p.path("price").asInt()).isBetween(5000, 10000);
        JsonNode fast = json(get("/api/original/chapter")).path("fast");
        json(post(API + "/store/buy?id=22001"));
        JsonNode fast2 = json(get("/api/original/chapter")).path("fast");
        assertThat(fast2.path("freeTotal").asInt()).isEqualTo(fast.path("freeTotal").asInt() + 2);
        assertThat(fast2.path("buyTotal").asInt()).isEqualTo(fast.path("buyTotal").asInt() + 5);

        privileges.setClock(Clock.system(GameTime.zone()));
        JsonNode chaos = json(get("/api/original/chaos"));
        json(post(API + "/store/buy?id=22003"));
        JsonNode chaos2 = json(get("/api/original/chaos"));
        assertThat(chaos2.path("buyLeft").asInt()).isEqualTo(chaos.path("buyLeft").asInt() + 8);
        assertThat(chaos2.path("maxCount").asInt()).isEqualTo(chaos.path("maxCount").asInt() + 2);

        int dice = json(get("/api/original/chess")).path("buyLeft").asInt();
        json(post(API + "/store/buy?id=22007"));
        assertThat(json(get("/api/original/chess")).path("buyLeft").asInt()).isEqualTo(dice + 6);
    }

    private JsonNode store() throws Exception { return json(get(API + "/store")); }

    @Test
    void cardsPayDailyAndPacksAreLimited() throws Exception {
        level(200, 1_000_000);
        long before = gems();
        json(post(API + "/store/buy?id=1001"));
        assertThat(gems()).isEqualTo(before - 5000 + 500);
        assertThat(event("privilege").path("ready").asBoolean()).isTrue();
        json(post(API + "/store/claim?id=1001"));
        assertThat(refused(post(API + "/store/claim?id=1001"))).contains("đã nhận");
        assertThat(refused(post(API + "/store/claim?id=1002"))).contains("Chưa kích hoạt");
        at(T0.plusDays(29));
        assertThat(product(store(), 1001).path("claimable").asBoolean()).isTrue();
        json(post(API + "/store/buy?id=1001"));
        at(T0.plusDays(31));
        assertThat(product(store(), 1001).path("active").asBoolean()).as("mua khi còn hạn thì cộng dồn").isTrue();
        at(T0.plusDays(61));
        assertThat(product(store(), 1001).path("active").asBoolean()).isFalse();

        json(post(API + "/store/buy?id=2002"));
        assertThat(refused(post(API + "/store/buy?id=2002"))).contains("hết lượt");
        at(T0.plusDays(68));
        json(post(API + "/store/buy?id=2002"));
        json(post(API + "/store/buy?id=2001"));
        at(T0.plusDays(500));
        assertThat(refused(post(API + "/store/buy?id=2001"))).contains("hết lượt");
    }

    @Test
    void thousandNeedsThreeDrawsThenKeepsOne() throws Exception {
        assertThat(catalog.rounds()).allMatch(r -> r.level() <= 200 && r.pools().size() == 3);
        JsonNode k = json(get(API + "/thousand"));
        assertThat(k.path("left").asInt()).isEqualTo(1020);
        k = json(post(API + "/thousand/draw?slot=1"));
        assertThat(k.path("left").asInt()).isEqualTo(1010);
        int five = 0;
        for (JsonNode c : k.path("slots").get(1)) if (c.path("stars").asInt() == 5) five++;
        assertThat(five).isEqualTo(1);
        refused(post(API + "/thousand/draw?slot=1"));
        assertThat(refused(post(API + "/thousand/claim?slot=1"))).contains("chưa hoàn thành");
        json(post(API + "/thousand/draw?slot=0"));
        JsonNode full = json(post(API + "/thousand/draw?slot=2"));

        level(17, 0);
        assertThat(refused(post(API + "/thousand/claim?slot=2"))).contains("Lv18");
        level(18, 0);
        long heroes = heroRepo.countByPlayerId(playerId);
        JsonNode got = json(post(API + "/thousand/claim?slot=2"));
        assertThat(heroRepo.countByPlayerId(playerId)).isEqualTo(heroes + 10);
        assertThat(got.path("award").size()).isEqualTo(10);
        assertThat(full.path("slots").get(2).size()).isEqualTo(10);
        assertThat(got.path("thousand").path("round").asInt()).isEqualTo(2);
        assertThat(got.path("thousand").path("left").asInt()).isEqualTo(990);
    }
}
