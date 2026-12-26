package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Xếp hạng Grand (UIMyHeroFollowerRank) và nhãn "Grand No.x" (UISpaceHeroMessage). */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:follower_rank_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=60",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalFollowerRankIntegrationTest {

    private static final long SAITAMA = 11514L;
    private static final long OTHER = 51502L;

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalHeroExpansionStateRepository stateRepo;
    @Autowired private FormationSlotRepository slotRepo;

    private JsonNode json(MockHttpSession s, String url) throws Exception {
        return mapper.readTree(mvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private OriginalHeroInstance hero(long player, long heroId, int level, int followerGrade) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player);
        h.setOriginalHeroId(heroId);
        h.setLevel(level);
        h.setStars(18);
        h = heroRepo.save(h);
        OriginalHeroExpansionState st = new OriginalHeroExpansionState(player, h.getId());
        st.setFollowerGrade(followerGrade);
        stateRepo.save(st);
        return h;
    }

    private static JsonNode entry(JsonNode board, long heroInstanceId) {
        for (JsonNode e : board.path("entries")) if (e.path("heroInstanceId").asLong() == heroInstanceId) return e;
        return null;
    }

    @Test
    void ranksGrandHeroesPerHeroByPowerAndLabelsTopTen() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        long idA = json(a, "/api/state").path("profile").path("id").asLong();
        long idB = json(b, "/api/state").path("profile").path("id").asLong();
        assertNotEquals(idA, idB);
        slotRepo.deleteAll(slotRepo.findByPlayerIdOrderBySlotIndexAsc(idB));
        assertEquals(0, json(a, "/api/original/follower-rank").path("entries").size());

        OriginalHeroInstance mine = hero(idA, SAITAMA, 100, 6);
        OriginalHeroInstance strong = hero(idB, SAITAMA, 200, 6);
        OriginalHeroInstance other = hero(idB, OTHER, 50, 6);
        OriginalHeroInstance notGrand = hero(idB, SAITAMA, 250, 5);

        JsonNode board = json(a, "/api/original/follower-rank");
        assertEquals(3, board.path("entries").size());
        assertNull(entry(board, notGrand.getId()), "Bậc 5 chưa lên Grand");
        long last = Long.MAX_VALUE;
        for (JsonNode e : board.path("entries")) {
            assertTrue(e.path("power").asLong() > 0 && e.path("power").asLong() <= last);
            last = e.path("power").asLong();
        }
        assertEquals(1, entry(board, strong.getId()).path("rank").asInt());
        assertEquals(2, entry(board, mine.getId()).path("rank").asInt());
        assertEquals(1, entry(board, other.getId()).path("rank").asInt(), "Mỗi tướng một bảng riêng");
        assertTrue(entry(board, mine.getId()).path("mine").asBoolean());
        assertFalse(entry(board, strong.getId()).path("mine").asBoolean());

        // Tướng Grand xem được dù không nằm trong đội hình; bậc 5 thì vẫn bị chặn
        JsonNode view = json(a, "/api/original/players/" + idB + "/heroes/" + strong.getId());
        assertEquals(1, view.path("followerRank").asInt());
        assertEquals(entry(board, strong.getId()).path("power").asLong(), view.path("stats").path("combatPower").asLong());
        assertTrue(mvc.perform(get("/api/original/players/" + idB + "/heroes/" + notGrand.getId()).session(a))
                .andReturn().getResponse().getStatus() >= 400);

        // Hạng 11 trở đi không có nhãn (TAB_GlobleValue[10418] = 10)
        List<OriginalHeroInstance> more = new ArrayList<>();
        for (int i = 0; i < 9; i++) more.add(hero(idB, SAITAMA, 201 + i, 6));
        JsonNode crowded = json(a, "/api/original/follower-rank");
        assertEquals(11, entry(crowded, mine.getId()).path("rank").asInt());
        assertEquals(0, json(a, "/api/original/players/" + idA + "/heroes/" + mine.getId()).path("followerRank").asInt());
        assertEquals(10, json(a, "/api/original/players/" + idB + "/heroes/" + strong.getId()).path("followerRank").asInt());
        assertEquals(1, json(a, "/api/original/players/" + idB + "/heroes/" + more.get(8).getId()).path("followerRank").asInt());
    }
}
