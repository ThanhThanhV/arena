package com.academy.arena;

import com.academy.arena.domain.catalog.EventGoalCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.EventGoalService;
import com.academy.arena.service.OriginalMissionService;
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

/** Khung sự kiện theo mốc: vòng tuần, mốc bắt đầu, tiêu Kim Cương, ký tên, tân thủ, đổi quà. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:event_goal_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class EventGoalIntegrationTest {

    private static final String API = "/api/original/events/goals";

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private EventGoalService service;
    @Autowired private EventGoalCatalog catalog;
    @Autowired private OriginalMissionService missions;
    @Autowired private OriginalRewardService rewards;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    private LocalDate monday;

    @BeforeEach
    void setUp() throws Exception {
        monday = LocalDate.of(2030, 1, 7);
        while (Math.floorMod(EventGoalCatalog.week(monday), 4) != 0) monday = monday.plusWeeks(1);
        on(monday);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(200);
        p.setGems(1_000_000);
        playerRepo.save(p);
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
    }

    private void on(LocalDate day) { service.setClock(Clock.fixed(day.atTime(9, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(String event, int index) throws Exception {
        return mockMvc.perform(post(API + "/claim?event=" + event + "&index=" + index).session(session).with(csrf())).andExpect(status().is4xxClientError())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private JsonNode event(String id) throws Exception {
        for (JsonNode e : json(post(API))) if (id.equals(e.path("id").asText())) return e;
        return null;
    }

    private void spend(long gems) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGems(p.getGems() - gems);
        playerRepo.save(p);
    }

    @Test
    void weeklyEventsRotateAndCountFromTheStart() throws Exception {
        missions.recordProgress(playerId, 114, 50);
        assertThat(event("risk")).as("tuần 0 chưa tới lượt Lịch Luyện").isNull();
        assertThat(event("gold").path("rows").get(0).path("progress").asInt()).as("lượt cũ không tính").isZero();
        missions.recordProgress(playerId, 114, 8);
        JsonNode e = event("gold");
        assertThat(e.path("ready").asBoolean()).isTrue();
        assertThat(e.path("rows").get(1).path("claimable").asBoolean()).isTrue();
        assertThat(e.path("rows").get(2).path("claimable").asBoolean()).isFalse();
        json(post(API + "/claim?event=gold&index=1"));
        assertThat(refused("gold", 1)).contains("Đã nhận");
        assertThat(refused("gold", 2)).contains("Chưa đạt");

        on(monday.plusWeeks(1));
        assertThat(event("gold")).isNull();
        assertThat(event("risk")).isNotNull();
        assertThat(refused("gold", 0)).contains("kết thúc");
        on(monday.plusWeeks(4));
        assertThat(event("gold").path("rows").get(0).path("progress").asInt()).as("vòng sau tính lại").isZero();
        for (int week = 0; week < 12; week++) {
            on(monday.plusWeeks(week));
            assertThat(json(post(API)).size()).as("tuần " + week).isBetween(8, 11);
        }
    }

    @Test
    void spendingResetsEachDayAndSignInCountsDays() throws Exception {
        event("spend-day");
        spend(1200);
        assertThat(event("spend-day").path("rows").get(1).path("claimable").asBoolean()).isTrue();
        assertThat(event("sign").path("rows").get(0).path("claimable").asBoolean()).isTrue();
        assertThat(event("sign").path("rows").get(1).path("claimable").asBoolean()).isFalse();
        on(monday.plusDays(1));
        assertThat(event("spend-day").path("rows").get(0).path("progress").asInt()).isZero();
        assertThat(event("sign").path("rows").get(1).path("claimable").asBoolean()).isTrue();
        on(monday.plusDays(4));
        assertThat(event("sign").path("rows").get(2).path("progress").asInt()).as("nghỉ hai ngày thì không tính").isEqualTo(3);
    }

    @Test
    void newbieGoalsUnlockByDayAndExpire() throws Exception {
        event("newbie");
        missions.recordProgress(playerId, 21, 5);
        assertThat(event("newbie").path("rows").get(2).path("lockedDay").asInt()).isEqualTo(2);
        assertThat(refused("newbie", 2)).contains("Ngày thứ 2");
        on(monday.plusDays(1));
        json(post(API + "/claim?event=newbie&index=2"));
        on(monday.plusDays(10));
        assertThat(event("newbie")).isNull();
    }

    @Test
    void tradeTakesTheCostAndResetsWeekly() throws Exception {
        assertThat(refused("trade", 6)).contains("Không đủ");
        rewards.addStack(playerId, 1184, 60);
        json(post(API + "/claim?event=trade&index=6"));
        assertThat(rewards.stackCount(playerId, 1184)).isEqualTo(30);
        assertThat(refused("trade", 6)).contains("hết lượt");
        on(monday.plusWeeks(1));
        json(post(API + "/claim?event=trade&index=6"));
    }
}
