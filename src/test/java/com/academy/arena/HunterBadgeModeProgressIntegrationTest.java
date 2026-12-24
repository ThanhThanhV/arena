package com.academy.arena;

import com.academy.arena.domain.entity.OriginalActivityState;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.OriginalTrialState;
import com.academy.arena.repository.OriginalActivityStateRepository;
import com.academy.arena.repository.OriginalTrialStateRepository;
import com.academy.arena.service.ModeRunStore;
import com.academy.arena.service.OriginalMissionService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.web.servlet.MockMvc;

import java.nio.charset.StandardCharsets;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

/** Huy Hiệu Thợ Săn đọc đúng tiến độ của Thợ Săn, Mê Cung, Khiêu Chiến Giới Hạn, Thánh Điện, Viễn Chinh thay vì quy đổi từ ải chính (Q21 cũ). */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:badge_mode_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class HunterBadgeModeProgressIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalActivityStateRepository stateRepo;
    @Autowired private OriginalTrialStateRepository trialRepo;
    @Autowired private ModeRunStore store;
    @Autowired private OriginalMissionService missions;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        playerId = json("/api/state").path("profile").path("id").asLong();
        json("/api/original/activity");
    }

    private JsonNode json(String url) throws Exception {
        return mapper.readTree(mockMvc.perform(get(url).session(session)).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private int progress(int tier, int type) throws Exception {
        OriginalActivityState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setHunterLevel(tier);
        stateRepo.save(st);
        for (JsonNode m : json("/api/original/activity").path("hunter").path("currentMissions")) if (m.path("type").asInt() == type) return m.path("progress").asInt();
        throw new AssertionError("Bậc " + tier + " không có nhiệm vụ loại " + type);
    }

    private void score(String mode, long score) {
        OriginalModeRun row = store.row(playerId, mode);
        row.setScore(score);
        store.save(row, 0, Map.of());
    }

    @Test
    void eachModeFeedsItsOwnMission() throws Exception {
        assertThat(progress(3, 105)).isZero();
        assertThat(progress(4, 60)).isZero();
        assertThat(progress(10, 39)).isZero();
        assertThat(progress(8, 28)).isZero();
        assertThat(progress(7, 111)).isZero();

        score("HUNTER", 12);
        assertThat(progress(3, 105)).isEqualTo(12);
        score("MAZE", 100_003);
        assertThat(progress(10, 39)).as("mới vào tầng 1 thì chưa vượt tầng nào").isZero();
        score("MAZE", 400_020);
        assertThat(progress(10, 39)).isEqualTo(1);
        assertThat(progress(12, 39)).isEqualTo(4);
        missions.recordProgress(playerId, 8, 1);
        assertThat(progress(4, 60)).isEqualTo(1);
        assertThat(progress(7, 60)).isZero();
        OriginalTrialState trial = new OriginalTrialState();
        trial.setPlayerId(playerId);
        trial.setMaxLevel(31);
        trial.setPlayDay(com.academy.arena.util.GameTime.today());
        trialRepo.save(trial);
        assertThat(progress(7, 60)).isEqualTo(30);
        missions.recordProgress(playerId, 28, 1);
        assertThat(progress(8, 28)).isEqualTo(1);
        missions.recordMaxProgress(playerId, 111, 2);
        assertThat(progress(7, 111)).isEqualTo(2);
        missions.recordProgress(playerId, OriginalMissionService.TYPE_GOLD_INSTANCE, 5);
        assertThat(progress(2, 107)).isZero();
        missions.recordProgress(playerId, OriginalMissionService.TYPE_EXP_INSTANCE, 2);
        assertThat(progress(2, 107)).isEqualTo(2);
    }
}
