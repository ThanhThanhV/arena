package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHunterCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalHunterService;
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

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Thợ Săn × Thí Luyện: lượt ngày, càn quét, tiệm theo ải. Vua Kiến: điều kiện ải, ba đội không trùng tướng, AVA. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:hunter_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalHunterIntegrationTest {

    private static final String API = "/api/original";
    private static final LocalDate DAY = LocalDate.of(2030, 1, 1);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalHunterService service;
    @Autowired private OriginalHunterCatalog catalog;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        on(DAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        stage(600);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(8, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private void stage(int cleared) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setHighestClearedStage(cleared);
        p.setGems(1_000_000);
        playerRepo.save(p);
    }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(MockHttpServletRequestBuilder req) throws Exception {
        return mockMvc.perform(req.session(session).with(csrf())).andExpect(status().is4xxClientError()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private void score(String mode, long passed) {
        OriginalModeRun row = store.row(playerId, mode);
        row.setScore(passed);
        store.save(row, 0, row.getData() == null ? java.util.Map.of() : mapper.convertValue(store.read(row, java.util.Map.class), java.util.Map.class));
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

    private void mainTeam(long id) throws Exception {
        json(put("/api/original-heroes/formation").contentType(MediaType.APPLICATION_JSON)
                .content("{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":0,\"originalHeroInstanceId\":" + id + "}]}"));
    }

    private MockHttpServletRequestBuilder antLine(int index, String slots) {
        return post(API + "/antman/lineup?index=" + index).contentType(MediaType.APPLICATION_JSON).content("{\"pattern\":\"BALANCED\",\"slots\":" + slots + "}");
    }

    @Test
    void opensAfterTheCampaignStage() throws Exception {
        stage(75);
        assertThat(json(get(API + "/hunter")).path("open").asBoolean()).isFalse();
        assertThat(refused(post(API + "/hunter/fight"))).contains("76");
        stage(76);
        JsonNode d = json(get(API + "/hunter"));
        assertThat(d.path("open").asBoolean()).isTrue();
        assertThat(d.path("floor").asInt()).isEqualTo(1);
        assertThat(d.path("foes")).hasSize(5);
        assertThat(d.path("first")).isNotEmpty();
        assertThat(refused(post(API + "/hunter/sweep"))).contains("càn quét");
    }

    @Test
    void winMovesOnAndUsesADailyTry() throws Exception {
        mainTeam(hero(43513));
        JsonNode r = json(post(API + "/hunter/fight"));
        assertThat(r.path("victory").asBoolean()).isTrue();
        assertThat(r.path("award")).isNotEmpty();
        assertThat(r.path("hunter").path("floor").asInt()).isEqualTo(2);
        assertThat(r.path("hunter").path("triesLeft").asInt()).isEqualTo(29);
        for (int i = 0; i < 2; i++) assertThat(json(post(API + "/hunter/sweep")).path("award")).isNotEmpty();
        assertThat(refused(post(API + "/hunter/sweep"))).contains("hết lượt");
        on(DAY.plusDays(1));
        JsonNode next = json(get(API + "/hunter"));
        assertThat(next.path("triesLeft").asInt()).isEqualTo(30);
        assertThat(next.path("sweepsLeft").asInt()).isEqualTo(2);
        assertThat(next.path("passed").asInt()).isEqualTo(1);
        assertThat(json(get("/api/ranks/HUNTER")).path("entries").get(0).path("valueText").asText()).isEqualTo("1");
    }

    @Test
    void triesAreUnlimitedPastTheMark() throws Exception {
        score("HUNTER", catalog.freeAfter());
        assertThat(json(get(API + "/hunter")).path("triesLeft").asInt()).isEqualTo(-1);
        score("HUNTER", catalog.trials());
        assertThat(json(get(API + "/hunter")).path("floor").asInt()).isZero();
        assertThat(refused(post(API + "/hunter/fight"))).contains("toàn bộ");
    }

    @Test
    void shopGoodsWaitForTheFloor() throws Exception {
        JsonNode shop = json(get(API + "/shop/40"));
        assertThat(shop.path("goods")).hasSize(120);
        assertThat(refused(post(API + "/shop/40/buy/400101?count=1"))).contains("5 ải mở khóa");
        score("HUNTER", 5);
        json(post(API + "/shop/40/buy/400101?count=1"));
        refused(post(API + "/shop/40/buy/400101?count=1"));
    }

    @Test
    void antKingNeedsHunterFloorsAndThreeSeparateTeams() throws Exception {
        assertThat(refused(post(API + "/antman/fight"))).contains("550");
        score("HUNTER", 550);
        long a = hero(43513), b = hero(43513), c = hero(43513);
        json(antLine(0, "[" + a + ",null,null,null,null]"));
        assertThat(refused(post(API + "/antman/fight"))).contains("3 đội");
        assertThat(refused(antLine(1, "[" + a + ",null,null,null,null]"))).contains("đội khác");
        json(antLine(1, "[" + b + ",null,null,null,null]"));
        json(antLine(2, "[" + c + ",null,null,null,null]"));
        JsonNode swapped = json(post(API + "/antman/swap?index=0"));
        assertThat(swapped.path("teams").get(0).path("heroes").get(0).path("heroId").asLong()).isEqualTo(b);
        assertThat(swapped.path("guards")).hasSize(3);
        JsonNode r = json(post(API + "/antman/fight"));
        assertThat(r.path("battles").size()).isBetween(1, 3);
        assertThat(r.path("ant").path("level").asInt()).isEqualTo(r.path("victory").asBoolean() ? 2 : 1);
    }

    @Test
    void antHeadsNeedTheirLevel() throws Exception {
        score("ANTMAN", 29);
        assertThat(refused(post("/api/profile-card/avatar").contentType(MediaType.APPLICATION_JSON).content("{\"modelId\":\"108\"}"))).contains("30");
        score("ANTMAN", 30);
        json(post("/api/profile-card/avatar").contentType(MediaType.APPLICATION_JSON).content("{\"modelId\":\"108\"}"));
        assertThat(json(get(API + "/antman")).path("heads").get(0).path("unlocked").asBoolean()).isTrue();
    }
}
