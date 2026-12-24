package com.academy.arena;

import com.academy.arena.domain.entity.OriginalMailMessage;
import com.academy.arena.repository.OriginalChampionMatchRepository;
import com.academy.arena.repository.OriginalChampionTournamentRepository;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.service.OriginalChampionEngine;
import com.academy.arena.service.OriginalChampionService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Clock;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Giải Vô Địch Chiến Đấu: lịch 21:05, 11 vòng, dự đoán, thưởng thư. */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalChampionIntegrationTest {

    private static final String API = "/api/original/arena/champion";

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalChampionEngine engine;
    @Autowired private OriginalChampionService service;
    @Autowired private OriginalChampionTournamentRepository tournamentRepo;
    @Autowired private OriginalChampionMatchRepository matchRepo;
    @Autowired private OriginalMailMessageRepository mailRepo;

    private final MockHttpSession session = new MockHttpSession();

    @AfterEach
    void resetClock() {
        service.setClock(Clock.system(GameTime.zone()));
    }

    private void at(LocalDateTime t) {
        service.setClock(Clock.fixed(t.atZone(GameTime.zone()).toInstant(), GameTime.zone()));
        engine.advance(t);
    }

    private JsonNode read(String url) throws Exception {
        return mapper.readTree(mvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsByteArray());
    }

    private JsonNode send(String url, int code) throws Exception {
        return mapper.readTree(mvc.perform(post(url).session(session).with(csrf())).andExpect(status().is(code)).andReturn().getResponse().getContentAsByteArray());
    }

    @Test
    void runsWholeTournamentWithGuessingAndMailRewards() throws Exception {
        LocalDateTime open = GameTime.today().plusDays(1).atTime(21, 5);
        long me = read("/api/state").path("profile").path("id").asLong();
        mvc.perform(post("/api/original-heroes/tutorial-first-summon").session(session).with(csrf()));
        read("/api/original/arena"); // tạo điểm Đấu Trường để được chọn vào giải

        at(open.minusSeconds(1));
        JsonNode wait = read(API);
        assertEquals("WAIT", wait.path("state").asText());
        assertEquals(1000L, wait.path("startsAt").asLong() - wait.path("serverNow").asLong());

        // Vòng 1 — chuẩn bị: có tên trong giải, nhận 60 Xu Dự Đoán, chưa được đoán
        at(open);
        JsonNode ov = read(API);
        assertEquals("RUNNING", ov.path("state").asText());
        assertEquals(1, ov.path("section").asInt());
        assertTrue(ov.path("me").path("entrant").asBoolean());
        assertEquals(60, ov.path("chips").asInt());
        assertFalse(ov.path("myMatchId").isNull());
        JsonNode match = ov.path("guess");
        String bet = API + "/guess?matchId=" + match.path("id").asLong() + "&atk=true&amount=";
        send(bet + 10, 409);

        // Dự đoán: mỗi vòng một lần, bội của 10, không quá số xu
        at(open.plusSeconds(20));
        send(bet + 15, 400);
        send(bet + 70, 409);
        JsonNode after = send(bet + 40, 200);
        assertEquals(20, after.path("chips").asInt());
        assertEquals(40, after.path("myGuess").path("amount").asInt());
        send(bet + 10, 409);

        // Thi đấu: xem được trận ngay, kết quả chỉ lộ khi còn 60 giây
        at(open.plusSeconds(80));
        String url = API + "/matches/" + match.path("id").asLong();
        assertTrue(read(url).path("atkWin").isNull());
        assertTrue(read(url).path("replay").asBoolean());
        JsonNode replay = read(url + "/replay");
        assertTrue(replay.path("report").path("events").size() > 0);
        at(open.plusSeconds(120));
        JsonNode shown = read(url);
        assertFalse(shown.path("atkWin").isNull());
        assertEquals(replay.path("report").path("victory").asBoolean(), shown.path("atkWin").asBoolean());

        // Sang vòng 2: trả thưởng dự đoán theo tỉ lệ cược và phát thêm 60 xu
        at(open.plusSeconds(180));
        int win = shown.path("atkWin").asBoolean() ? 40 * shown.path("atkOdds").asInt() / 10000 : 0;
        assertEquals(20 + win + 60, read(API).path("chips").asInt());
        assertEquals(1, read(API + "/logs").size());
        assertEquals(win, read(API + "/guesses").get(0).path("guess").path("award").asInt());

        // Vòng 1 ghép theo lực chiến: đội mạnh hơn của mỗi cặp đều thuộc nửa mạnh
        var day = tournamentRepo.findByPlayDay(open.toLocalDate()).orElseThrow();
        var first = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(day.getId(), 0);
        long weakestTop = Long.MAX_VALUE, strongestLow = 0;
        for (var m : first) {
            weakestTop = Math.min(weakestTop, Math.max(power(m.getAtkTeamJson()), power(m.getDefTeamJson())));
            strongestLow = Math.max(strongestLow, Math.min(power(m.getAtkTeamJson()), power(m.getDefTeamJson())));
        }
        assertTrue(weakestTop >= strongestLow, "Nửa mạnh gặp nửa yếu");

        // Vào Top 32: 16 cặp chia 4 nhóm
        at(open.plusSeconds(6 * 180));
        JsonNode bracket = read(API + "/bracket");
        assertEquals(16, bracket.size());
        Set<Integer> groups = new HashSet<>();
        bracket.forEach(m -> groups.add(m.path("group").asInt()));
        assertEquals(Set.of(0, 1, 2, 3), groups);

        // Server tắt giữa giải rồi bật lại muộn: chạy bù tới hết
        at(open.plusSeconds(1980));
        assertEquals("WAIT", read(API).path("state").asText());
        bracket = read(API + "/bracket");
        assertEquals(16 + 8 + 4 + 2 + 1, bracket.size());
        for (JsonNode m : bracket) assertFalse(m.path("atkWin").isNull());
        var t = tournamentRepo.findByPlayDay(open.toLocalDate()).orElseThrow();
        for (int r = 0; r < 6; r++) {
            Set<String> keys = new HashSet<>();
            for (var m : matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), r)) {
                assertTrue(keys.add(m.getAtkKey()) && keys.add(m.getDefKey()), "Mỗi người đấu một trận mỗi vòng");
            }
            assertEquals(64, keys.size());
        }

        // Hạt giống theo lực chiến: 4 đội mạnh nhất ở 4 nhóm; Bán kết là A–D và B–C
        var top32 = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), 6);
        long[] lead = new long[4];
        for (var m : top32) if (m.getSlotNo() == 0) lead[m.getGroupNo()] = best(m);
        assertTrue(lead[0] >= lead[1] && lead[1] >= lead[2] && lead[2] >= lead[3]);
        for (var m : top32) assertTrue(m.getSlotNo() == 0 || best(m) <= lead[3]);
        var quarter = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), 8);
        var semi = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), 9);
        List<String> won = quarter.stream().map(m -> m.getAtkWin() ? m.getAtkKey() : m.getDefKey()).toList();
        assertEquals(List.of(Set.of(won.get(0), won.get(3)), Set.of(won.get(1), won.get(2))),
                semi.stream().map(m -> Set.of(m.getAtkKey(), m.getDefKey())).toList());

        // Quán quân là người thắng chung kết
        JsonNode last = bracket.get(bracket.size() - 1);
        String champion = last.path(last.path("atkWin").asBoolean() ? "atkName" : "defName").asText();
        JsonNode rank = read(API + "/rank");
        assertEquals(64, rank.size());
        assertEquals(champion, rank.get(0).path("name").asText());
        assertEquals(champion, read(API).path("top").get(0).path("name").asText());

        // Thư 21 (thưởng hạng) và 22 (đổi Xu Dự Đoán thành Danh Vọng)
        List<OriginalMailMessage> mails = mailRepo.findAll().stream().filter(m -> m.getPlayerId().equals(me)).toList();
        assertEquals(1, mails.stream().filter(m -> m.getConfigId() == 21).count());
        assertEquals(1, mails.stream().filter(m -> m.getConfigId() == 22).count());

        // Chạy lại cùng thời điểm không phát thưởng lần hai; hôm sau mở kỳ mới
        engine.advance(open.plusSeconds(2000));
        assertEquals(mails.size(), mailRepo.findAll().stream().filter(m -> m.getPlayerId().equals(me)).count());
        engine.advance(open.plusDays(1));
        assertEquals(2, tournamentRepo.count());

        // Thích Top 3
        String key = read(API).path("top").get(0).path("self").asBoolean() ? read(API).path("top").get(1).path("key").asText()
                : read(API).path("top").get(0).path("key").asText();
        assertEquals(2, send(API + "/praise/" + key, 200).path("overview").path("praiseLeft").asInt());
        send(API + "/praise/" + key, 409);
    }

    private long best(com.academy.arena.domain.entity.OriginalChampionMatch m) throws Exception {
        return Math.max(power(m.getAtkTeamJson()), power(m.getDefTeamJson()));
    }

    private long power(String teamJson) throws Exception {
        return mapper.readTree(teamJson).path("power").asLong();
    }

    @Test
    void skipsTheDayWhenServerStartsAfterTheTournamentWindow() {
        LocalDateTime late = GameTime.today().plusDays(40).atTime(22, 0);
        engine.advance(late);
        assertTrue(tournamentRepo.findByPlayDay(late.toLocalDate()).isEmpty());
    }
}
