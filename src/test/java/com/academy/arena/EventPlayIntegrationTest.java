package com.academy.arena;

import com.academy.arena.domain.catalog.EventPlayCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.EventPlayService;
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

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Sự kiện quay thưởng: Xem Bói, Luân Hồi, Lật Thẻ, Lật Trứng, Cầu Nguyện. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:event_play_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class EventPlayIntegrationTest {

    private static final String API = "/api/original/events/play";
    private static final LocalDate DAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private EventPlayService service;
    @Autowired private EventPlayCatalog catalog;
    @Autowired private OriginalRewardService rewards;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(DAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        setLevel(200);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(9, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private void setLevel(int level) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(level);
        p.setGems(1_000_000);
        playerRepo.save(p);
    }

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
    void turntableUsesTicketsAndFillsTheBox() throws Exception {
        assertThat(refused("/turntable/spin?count=1")).contains("đủ");
        assertThat(json(post(API + "/buy?item=1185&count=60")).path("left").asInt()).isEqualTo(40);
        assertThat(gems()).isEqualTo(1_000_000 - 3000);
        assertThat(refused("/buy?item=1185&count=41")).contains("40");
        JsonNode view = json(get(API + "/turntable"));
        assertThat(view.path("cells").size()).isEqualTo(28);
        assertThat(view.path("cells").get(5).path("times").asInt()).isEqualTo(4);
        assertThat(refused("/turntable/box")).contains("điểm");
        for (int i = 0; i < 6; i++) {
            JsonNode r = json(post(API + "/turntable/spin?count=10"));
            assertThat(r.path("stops").size()).isEqualTo(10);
            assertThat(r.path("award").size()).isPositive();
            for (JsonNode path : r.path("stops")) {
                var cell = catalog.turntable().cells().get(path.get(0).asInt() - 1);
                assertThat(path.size() == 1).as("chỉ ô quà mới dừng một ô").isEqualTo(cell.type() == 1);
                for (int k = 1; k < path.size(); k++) assertThat(catalog.turntable().cells().get(path.get(k).asInt() - 1).type()).isEqualTo(1);
            }
        }
        int score = json(get(API + "/turntable")).path("score").asInt();
        assertThat(score).isGreaterThanOrEqualTo(600);
        JsonNode box = json(post(API + "/turntable/box"));
        assertThat(box.path("award").get(0).path("itemId").asInt()).isEqualTo(1184);
        assertThat(box.path("turntable").path("score").asInt()).isEqualTo(score - 500);
    }

    @Test
    void heroChangeKeepsProgressAndChargesTheDifference() throws Exception {
        long target = json(get(API + "/hero-change")).path("targets").get(0).path("originalHeroId").asLong();
        long source = catalog.heroChange().heroes().keySet().stream().filter(id -> catalog.heroChange().heroes().get(id).value() == 60).findFirst().orElseThrow();
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(source);
        h.setLevel(180);
        h.setBreakthrough(6);
        h.setStars(10);
        h.setShards(0);
        h = heroRepo.save(h);
        int cost = catalog.heroChange().heroes().get(target).worth(10) - catalog.heroChange().heroes().get(source).worth(10);
        assertThat(cost).isGreaterThanOrEqualTo(120);
        assertThat(refused("/hero-change?target=0&instanceId=" + h.getId())).contains("đủ");
        rewards.addStack(playerId, 1183, cost);
        json(post(API + "/hero-change?target=0&instanceId=" + h.getId()));
        OriginalHeroInstance after = heroRepo.findById(h.getId()).orElseThrow();
        assertThat(after.getOriginalHeroId()).isEqualTo(target);
        assertThat(after.getStars()).isEqualTo(10);
        assertThat(after.getLevel()).isEqualTo(180);
        assertThat(rewards.stackCount(playerId, 1183)).isZero();
        assertThat(refused("/hero-change?target=0&instanceId=" + h.getId())).contains("không đổi được");
        after.setOriginalHeroId(source);
        after.setLocked(true);
        heroRepo.save(after);
        assertThat(refused("/hero-change?target=0&instanceId=" + h.getId())).contains("không đổi được");
    }

    @Test
    void cardLinesPayByTeamAndTheBoardRestarts() throws Exception {
        assertThat(refused("/cards/refresh")).contains("chưa lật");
        JsonNode one = json(post(API + "/cards/flip?pos=4"));
        assertThat(one.path("faces").get(4).asInt()).isBetween(1, 3);
        assertThat(one.path("faces").get(0).asInt()).isZero();
        assertThat(gems()).isEqualTo(1_000_000 - 50);
        assertThat(refused("/cards/flip?pos=4")).contains("đã lật");
        JsonNode all = json(post(API + "/cards/flip?pos=-1"));
        assertThat(gems()).isEqualTo(1_000_000 - 450);
        assertThat(all.path("lines").size()).as("mẫu nào cũng có ít nhất một hàng trúng").isPositive();
        assertThat(all.path("cards").path("boardsLeft").asInt()).isEqualTo(19);
        assertThat(all.path("cards").path("faces").toString()).isEqualTo("[0,0,0,0,0,0,0,0,0]");
        json(post(API + "/cards/flip?pos=0"));
        assertThat(json(post(API + "/cards/refresh")).path("refreshesLeft").asInt()).isEqualTo(99);
        for (int i = 0; i < 19; i++) json(post(API + "/cards/flip?pos=-1"));
        assertThat(refused("/cards/flip?pos=0")).contains("hết 20 bàn");
        on(DAY.plusDays(1));
        json(post(API + "/cards/flip?pos=0"));
    }

    @Test
    void eggRoundEndsWithTheChosenPrize() throws Exception {
        assertThat(refused("/egg/flip?pos=0")).contains("chọn thưởng");
        json(post(API + "/egg/choose?index=1"));
        int flips = 0;
        boolean grand = false;
        while (!grand) {
            JsonNode r = json(post(API + "/egg/flip?pos=" + flips++));
            grand = r.path("grand").asBoolean();
            if (grand) {
                assertThat(r.path("award").get(0).path("itemId").asInt()).isEqualTo(1600056);
                assertThat(r.path("egg").path("round").asInt()).isEqualTo(2);
                assertThat(r.path("egg").path("roundsLeft").asInt()).isEqualTo(4);
                assertThat(r.path("egg").path("grand").asInt()).isEqualTo(-1);
            } else {
                assertThat(refused("/egg/choose?index=0")).contains("vòng sau");
                assertThat(refused("/egg/flip?pos=0")).contains("không lật được");
            }
        }
        assertThat(flips).isLessThanOrEqualTo(35);
        assertThat(gems()).isEqualTo(1_000_000 - 80L * flips);
    }

    @Test
    void wishGuaranteesFiveStarsAndTheFeaturedHero() throws Exception {
        long hero = json(get(API + "/wish")).path("heroes").get(2).path("originalHeroId").asLong();
        json(post(API + "/wish/choose?heroId=" + hero));
        assertThat(refused("/wish/choose?heroId=1")).contains("không mở");
        int featured = 0;
        for (int i = 0; i < 10; i++) {
            JsonNode pulls = json(post(API + "/wish/pull?count=10")).path("pulls");
            int five = 0;
            for (JsonNode x : pulls) {
                if (x.path("stars").asInt() >= 5) five++;
                if (x.path("originalHeroId").asLong() == hero) featured++;
            }
            assertThat(five).isPositive();
        }
        assertThat(featured).isPositive();
        assertThat(gems()).isEqualTo(1_000_000 - 20_000);
    }

    @Test
    void lowLevelsAreRefusedAndTheHubListsOpenEvents() throws Exception {
        assertThat(json(get("/api/original/events")).toString()).contains("turntable", "heroChange", "cards", "egg", "wish");
        setLevel(10);
        assertThat(refused("/wish/pull?count=1")).contains("Cấp 15");
        assertThat(json(get("/api/original/events")).toString()).doesNotContain("turntable", "wish");
        setLevel(200);
    }
}
