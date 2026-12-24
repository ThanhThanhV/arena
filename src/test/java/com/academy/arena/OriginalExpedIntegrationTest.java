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
import com.academy.arena.domain.catalog.OriginalExpedCatalog;
import com.academy.arena.service.OriginalExpedService.Run;
import java.util.stream.IntStream;
import static org.junit.jupiter.api.Assertions.*;

/** Viễn Chinh Bụi Sao: đi trên lưới lục giác, rương trọn đời, giữ HP hai bên, chiến lợi phẩm, công trình, rút lui. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:exped_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalExpedIntegrationTest {

    private static final String API = "/api/original/exped";

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalExpedCatalog catalog;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    private long strongId;

    @BeforeEach
    void setUp() throws Exception {
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        List<OriginalHeroInstance> all = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        for (OriginalHeroInstance h : all) if (h.getOriginalHeroId() != 43513L) h.setStars(5);
        OriginalHeroInstance strong = all.stream().filter(h -> h.getOriginalHeroId() == 43513L).findFirst().orElseGet(OriginalHeroInstance::new);
        strong.setPlayerId(playerId);
        strong.setOriginalHeroId(43513L);
        strong.setLevel(330);
        strong.setStars(13);
        heroRepo.saveAll(all);
        strongId = heroRepo.save(strong).getId();
        stage(600);
    }

    @AfterEach
    void clear() { runRepo.deleteAll(); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        var res = mockMvc.perform(req.session(session).with(csrf())).andReturn().getResponse();
        String body = res.getContentAsString(StandardCharsets.UTF_8);
        assertEquals(200, res.getStatus(), body);
        return mapper.readTree(body);
    }

    private JsonNode go(String url) throws Exception { return json(post(API + url)); }

    private void conflict(String url) throws Exception { mockMvc.perform(post(API + url).session(session).with(csrf())).andExpect(status().isConflict()); }

    private void stage(int n) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setHighestClearedStage(n);
        playerRepo.save(p);
    }

    private OriginalModeRun row() { return runRepo.findByPlayerIdAndMode(playerId, "EXPED").orElseThrow(); }

    private Run run() { return store.read(row(), Run.class); }

    private void edit(java.util.function.Consumer<Run> change) {
        OriginalModeRun row = row();
        Run r = store.read(row, Run.class);
        change.accept(r);
        store.save(row, 0, r);
    }

    private List<Integer> blocks(int level, int type) {
        var l = catalog.level(level);
        return IntStream.rangeClosed(1, l.blocks().size()).filter(b -> catalog.event(l, b).type() == type).boxed().toList();
    }

    /** Coi như đã hạ hết địch và lấy hết chiến lợi phẩm. */
    private void clearFoes(int level) {
        edit(r -> { for (int t : new int[]{9, 13, 14, 15, 16}) r.opened.addAll(blocks(level, t)); });
    }

    private static JsonNode block(JsonNode step, int no) {
        for (JsonNode b : step.path("exped").path("map").path("blocks")) if (b.path("block").asInt() == no) return b;
        throw new AssertionError("Không có ô " + no);
    }

    @Test
    void mapsUnlockWithTheCampaignAndOnlyOneRunsAtATime() throws Exception {
        stage(75);
        assertFalse(json(get(API)).path("open").asBoolean());
        stage(76);
        JsonNode levels = json(get(API)).path("levels");
        assertEquals(15, levels.size());
        assertFalse(levels.get(0).path("locked").asBoolean());
        assertTrue(levels.get(1).path("locked").asBoolean());
        conflict("/enter?level=8");
        JsonNode in = go("/enter?level=7");
        assertEquals(18 * 11, in.path("board").path("tiles").size());
        assertEquals(131, in.path("exped").path("map").path("stand").asInt());
        assertEquals(1, in.path("story").size());
        assertEquals(0, go("/enter?level=7").path("story").size());
        stage(600);
        conflict("/enter?level=8");
    }

    @Test
    void fightKeepsHpGivesOneOfThreeSpoilsAndOpensTheWay() throws Exception {
        go("/enter?level=7");
        // chạm từng địch tới khi gặp ô đi tới được
        int foe = 0;
        for (int b : blocks(7, 9)) {
            var res = mockMvc.perform(post(API + "/go?block=" + b).session(session).with(csrf())).andReturn().getResponse();
            if (res.getStatus() == 200) { foe = b; break; }
        }
        assertTrue(foe > 0);
        assertEquals(5, json(get(API + "/stage?block=" + foe)).path("foes").size());
        JsonNode step = go("/fight?block=" + foe);
        assertTrue(step.path("victory").asBoolean());
        assertTrue(block(step, foe).path("canPick").asBoolean());
        JsonNode loot = json(get(API + "/loot?block=" + foe));
        assertEquals(3, loot.size());
        JsonNode picked = go("/pick?block=" + foe + "&buff=" + loot.get(0).path("id").asInt());
        assertEquals(1, picked.path("exped").path("map").path("buffs").size());
        assertFalse(block(picked, foe).path("canPick").asBoolean());
        assertEquals(foe, go("/go?block=" + foe).path("exped").path("map").path("stand").asInt());
        // thua thì HP còn lại của địch được giữ
        List<Long> ids = heroRepo.findByPlayerIdOrderByIdAsc(playerId).stream().map(OriginalHeroInstance::getId).toList();
        edit(r -> ids.forEach(id -> r.hp.put(id, 0.0)));
        int next = 0;
        for (int b : blocks(7, 9)) {
            if (b == foe) continue;
            var res = mockMvc.perform(post(API + "/go?block=" + b).session(session).with(csrf())).andReturn().getResponse();
            if (res.getStatus() == 200) { next = b; break; }
        }
        conflict("/fight?block=" + next);
        // rút lui: mất chiến lợi phẩm và HP, giữ danh sách địch từng hạ
        go("/retreat");
        go("/enter?level=7");
        assertTrue(run().buffs.isEmpty() && run().hp.isEmpty());
        assertTrue(run().beaten.get(7).contains(foe));
    }

    @Test
    void chestsOpenOnceForLifeAndFinishTheMap() throws Exception {
        go("/enter?level=7");
        clearFoes(7);
        JsonNode step = null;
        for (int b : blocks(7, 11)) step = go("/go?block=" + b);
        assertTrue(step.path("complete").asBoolean());
        assertFalse(step.path("award").isEmpty());
        assertEquals(100, step.path("exped").path("levels").get(0).path("progress").asInt());
        go("/retreat");
        go("/enter?level=7");
        assertEquals(7, run().chests.size());
        assertFalse(json(get(API + "/boxes?level=7")).isEmpty());
    }

    @Test
    void hospitalFountainAndPhoneHelpTheTeam() throws Exception {
        go("/enter?level=7");
        clearFoes(7);
        long id = strongId;
        List<Integer> hospitals = blocks(7, 1);
        go("/go?block=" + hospitals.get(0));
        conflict("/use?block=" + hospitals.get(0));
        edit(r -> r.hp.put(id, 0.2));
        go("/use?block=" + hospitals.get(0));
        assertEquals(0.7, run().hpOf(id), 1e-9);
        conflict("/use?block=" + hospitals.get(0));
        edit(r -> r.hp.put(id, 0.0));
        int fountain = blocks(7, 2).get(0);
        go("/go?block=" + fountain);
        go("/use?block=" + fountain);
        assertEquals(1.0, run().hpOf(id));
        int phone = blocks(7, 12).get(0);
        go("/go?block=" + phone);
        JsonNode offers = go("/offers?block=" + phone);
        assertTrue(offers.size() >= 3);
        assertEquals(offers, go("/offers?block=" + phone));
        JsonNode hired = go("/hire?block=" + phone + "&index=1");
        assertTrue(hired.path("exped").path("map").path("heroes").get(0).path("help").asBoolean());
        ObjectMapper m = mapper;
        json(post(API + "/lineup").contentType(MediaType.APPLICATION_JSON).content(m.writeValueAsString(java.util.Map.of("pattern", "BALANCED", "slots", List.of(id, -1L)))));
        assertEquals(-1L, run().lineup.slots.get(1));
    }

    @Test
    void trapsStopTheWalkAndStrengthenTheLastGuard() throws Exception {
        go("/enter?level=5");
        clearFoes(5);
        int trap = blocks(5, 8).get(0);
        JsonNode step = go("/go?block=" + trap);
        assertEquals(trap, step.path("exped").path("map").path("stand").asInt());
        assertEquals(50, step.path("exped").path("map").path("guardHp").asInt() + step.path("exped").path("map").path("guardAtk").asInt());
        assertFalse(step.path("notes").isEmpty());
    }

    @Test
    void threeDevicesOpenThePortalThatTeleports() throws Exception {
        go("/enter?level=4");
        clearFoes(4);
        edit(r -> { r.opened.addAll(blocks(4, 1)); r.opened.addAll(blocks(4, 2)); r.opened.addAll(blocks(4, 12)); r.chests.addAll(IntStream.rangeClosed(1, 150).boxed().toList()); });
        var l = catalog.level(4);
        int portal = blocks(4, 7).get(0);
        assertTrue(block(go("/go?block=" + 124), portal).path("hidden").asBoolean());
        JsonNode step = null;
        for (int b : blocks(4, 6)) {
            if (catalog.event(l, b).param().get(0) != portal) continue;
            go("/go?block=" + b);
            step = go("/use?block=" + b);
        }
        assertFalse(block(step, portal).path("hidden").asBoolean());
        assertEquals(catalog.event(l, portal).param().get(1), go("/go?block=" + portal).path("exped").path("map").path("stand").asInt());
    }

    @Test
    void shadowCloneRevivesUntilTheBodyFallsAndTheMasterRevealsAnAmbush() throws Exception {
        go("/enter?level=3");
        int body = blocks(3, 13).get(0);
        int clone = blocks(3, 15).get(0);
        edit(r -> { r.opened.addAll(blocks(3, 9)); r.opened.addAll(blocks(3, 4)); });
        // địch cấp 295+: để lại 1 địch yếu và cộng nhiều Ấn Sức Mạnh (1), Bình Huyết HP (4) cho một tướng hạ được
        edit(r -> { r.buffs.addAll(java.util.Collections.nCopies(800, 1)); r.buffs.addAll(java.util.Collections.nCopies(800, 4)); r.foeHp.put(clone, List.of(0.0001, 0.0, 0.0, 0.0, 0.0)); r.foeHp.put(body, List.of(0.0001, 0.0, 0.0, 0.0, 0.0)); });
        go("/go?block=" + clone);
        assertTrue(go("/fight?block=" + clone).path("victory").asBoolean());
        assertFalse(run().opened.contains(clone));
        go("/go?block=" + body);
        assertTrue(go("/fight?block=" + body).path("victory").asBoolean());
        assertEquals(10, run().revealed.size());
        edit(r -> { r.loot.clear(); r.opened.addAll(r.revealed); r.hp.clear(); r.foeHp.put(clone, List.of(0.0001, 0.0, 0.0, 0.0, 0.0)); });
        go("/go?block=" + clone);
        go("/fight?block=" + clone);
        assertTrue(run().opened.contains(clone));
    }
}
