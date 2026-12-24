package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.EventBoardService;
import com.academy.arena.service.OriginalMissionService;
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
import java.util.HashSet;
import java.util.Set;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Đơn Ước Nguyện, Quẻ, Quà Mừng, Game Quốc Vương và hai sự kiện đếm tướng. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:event_board_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class EventBoardIntegrationTest {

    private static final String API = "/api/original/events/play";
    private static final LocalDate MONDAY = LocalDate.of(2030, 1, 7);
    private static final int GEMS = 1_000_000;

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private EventBoardService service;
    @Autowired private OriginalMissionService missions;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(MONDAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(200);
        p.setGems(GEMS);
        playerRepo.save(p);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(9, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(String path) throws Exception {
        return mockMvc.perform(post(API + path).session(session).with(csrf())).andExpect(status().is4xxClientError())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    @Test
    void wishlistLocksThenPaysByPoints() throws Exception {
        assertThat(json(post(API + "/wishlist")).path("points").asInt()).isEqualTo(20);
        assertThat(refused("/wishlist/lock")).contains("Điền đủ");
        for (int i = 0; i < 5; i++) json(post(API + "/wishlist/pick?slot=" + i + "&choice=1"));
        assertThat(refused("/wishlist/claim?slot=0")).contains("Chưa đủ");
        json(post(API + "/wishlist/lock"));
        assertThat(refused("/wishlist/pick?slot=0&choice=0")).contains("tuần sau");
        missions.recordProgress(playerId, OriginalMissionService.TYPE_FAST_FIGHT, 2);
        JsonNode r = json(post(API + "/wishlist/claim?slot=0"));
        assertThat(r.path("award").get(0).path("itemId").asInt()).isEqualTo(8005);
        assertThat(refused("/wishlist/claim?slot=0")).contains("Đã nhận");
        assertThat(refused("/wishlist/claim?slot=1")).contains("Chưa đủ");
        assertThat(refused("/wishlist/buy?count=1")).contains("Chủ Nhật");
        on(MONDAY.plusDays(6));
        int max = json(post(API + "/wishlist")).path("buyMax").asInt();
        assertThat(max).isEqualTo(450 - 50);
        json(post(API + "/wishlist/buy?count=" + max));
        assertThat(gems()).isEqualTo(GEMS - 20L * max);
        json(post(API + "/wishlist/claim?slot=4"));
        on(MONDAY.plusWeeks(1));
        JsonNode next = json(post(API + "/wishlist"));
        assertThat(next.path("locked").asBoolean()).isFalse();
        assertThat(next.path("points").asInt()).as("tuần mới tính lại điểm").isEqualTo(20);
    }

    @Test
    void divineGuaranteesTheTopPlate() throws Exception {
        JsonNode v = json(get(API + "/divine"));
        assertThat(v.path("plates").size()).isEqualTo(8);
        int top = 0;
        for (int i = 0; i < 5; i++) for (JsonNode h : json(post(API + "/divine/draw?count=10")).path("hits")) if (h.asInt() == 0) top++;
        assertThat(top).isPositive();
        assertThat(gems()).isEqualTo(GEMS - 4000);
        for (int i = 0; i < 3; i++) json(post(API + "/divine/refresh"));
        assertThat(gems()).as("ba lượt đầu miễn phí").isEqualTo(GEMS - 4000);
        assertThat(json(post(API + "/divine/refresh")).path("refreshesLeft").asInt()).isEqualTo(99);
        assertThat(gems()).isEqualTo(GEMS - 4020);
    }

    @Test
    void ladderGivesEachPrizeOnce() throws Exception {
        Set<Integer> got = new HashSet<>();
        for (int i = 0; i < 10; i++) got.add(json(post(API + "/ladder/draw")).path("index").asInt());
        assertThat(got).hasSize(10);
        assertThat(gems()).isEqualTo(GEMS - 3150);
        assertThat(refused("/ladder/draw")).contains("hết quà");
        on(MONDAY.plusWeeks(1));
        assertThat(json(get(API + "/ladder")).path("cost").asInt()).isZero();
    }

    @Test
    void chessKingKeepsKingsAndPaysByCount() throws Exception {
        assertThat(refused("/king/claim")).contains("Chưa có");
        JsonNode v = json(post(API + "/king/roll"));
        assertThat(v.path("gamesLeft").asInt()).isEqualTo(2);
        int rolls = 0;
        while (v.path("kings").asInt() < 8) {
            JsonNode next = json(post(API + "/king/roll"));
            for (int i = 0; i < 8; i++) if (v.path("pieces").get(i).asInt() == 5) assertThat(next.path("pieces").get(i).asInt()).isEqualTo(5);
            v = next;
            rolls++;
        }
        assertThat(gems()).isEqualTo(GEMS - 60L * Math.max(0, rolls - 2));
        assertThat(refused("/king/roll")).contains("Tất cả");
        assertThat(json(post(API + "/king/claim")).path("award").get(0).path("itemId").asInt()).isEqualTo(1003);
        json(post(API + "/king/roll"));
        assertThat(json(get(API + "/king")).path("freeLeft").asInt()).as("ván mới có lại lượt miễn phí").isEqualTo(2);
    }

    @Test
    void heroGoalsReadTheCollection() throws Exception {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(52513L);
        h.setLevel(1);
        h.setBreakthrough(0);
        h.setStars(8);
        h.setShards(0);
        heroRepo.save(h);
        boolean seen = false;
        for (JsonNode e : json(post("/api/original/events/goals"))) {
            if (!"hero-star".equals(e.path("id").asText())) continue;
            for (JsonNode r : e.path("rows")) if (r.path("goal").asInt() == 8 && r.path("claimable").asBoolean()) seen = true;
        }
        assertThat(seen).isTrue();
        assertThat(json(get("/api/original/events")).toString()).contains("wishlist", "divine", "ladder", "chessKing");
    }
}
