package com.academy.arena;

import com.academy.arena.domain.entity.OriginalRebornBossState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.OriginalRebornBossRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalRebornService;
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
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Edo Tensei: HP chung, sát thương cộng dồn, lượt hồi 3 giờ, thưởng hạng lúc 18 giờ, kích sát và hồi sinh. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:reborn_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalRebornIntegrationTest {

    private static final String API = "/api/original/reborn";
    private static final LocalDate DAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private OriginalRebornBossRepository bossRepo;
    @Autowired private OriginalModeRunRepository runRepo;
    @Autowired private OriginalRebornService service;

    private final MockHttpSession session = new MockHttpSession();

    @BeforeEach
    void setUp() throws Exception {
        on(DAY.atTime(19, 0));
        long id = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        PlayerProfile p = playerRepo.findById(id).orElseThrow();
        p.setPlayerLevel(150);
        playerRepo.save(p);
        heroRepo.findByPlayerIdOrderByIdAsc(id).forEach(h -> { // tướng khởi đầu gục trước khi kịp ra đòn
            h.setOriginalHeroId(43513L);
            h.setLevel(340);
            h.setStars(13);
            h.setBreakthrough(6);
            heroRepo.save(h);
        });
    }

    @AfterEach
    void restore() {
        service.setClock(Clock.system(GameTime.zone()));
        runRepo.deleteAll();
        bossRepo.deleteAll();
    }

    private void on(LocalDateTime t) { service.setClock(Clock.fixed(t.atZone(GameTime.zone()).toInstant(), GameTime.zone())); }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private JsonNode fight(int slot) throws Exception { return json(post(API + "/fight?slot=" + slot)); }

    private void refused(int slot) throws Exception { mockMvc.perform(post(API + "/fight?slot=" + slot).session(session).with(csrf())).andExpect(status().isConflict()); }

    private int mails(String word) throws Exception { return json(get("/api/original/mail")).toString().split(word, -1).length - 1; }

    @Test
    void damageStaysOnTheSharedBossAndRanksPayAtSixPm() throws Exception {
        JsonNode d = json(get(API));
        assertThat(d.path("bosses")).hasSize(9);
        long full = d.path("bosses").get(8).path("hp").asLong();
        assertThat(full).isGreaterThanOrEqualTo(500_000_000L);

        JsonNode f = fight(9);
        for (int i = 0; i < 20 && f.path("damage").asLong() == 0; i++) { // có trận tướng gục trước khi ra đòn: làm lại từ đầu
            runRepo.deleteAll();
            f = fight(9);
        }
        long dmg = f.path("damage").asLong();
        assertThat(dmg).isPositive().isLessThan(full);
        assertThat(f.path("battle").path("maxRounds").asInt()).isEqualTo(10);
        assertThat(f.path("award")).isNotEmpty();
        assertThat(f.path("rank").asInt()).isEqualTo(1);
        assertThat(f.path("reborn").path("bosses").get(8).path("hp").asLong()).isEqualTo(full - dmg);
        assertThat(f.path("reborn").path("left").asInt()).isEqualTo(4);
        refused(9); // chờ 60 giây
        on(DAY.atTime(19, 2));
        long second = fight(9).path("damage").asLong();
        assertThat(json(get(API + "/rank?slot=9")).path("me").path("valueText").asLong()).isEqualTo(dmg + second);

        on(DAY.atTime(22, 0)); // 3 giờ hồi 1 lượt
        assertThat(json(get(API)).path("left").asInt()).isEqualTo(4);

        int before = mails("Edo Tensei là hạng 1");
        on(DAY.plusDays(1).atTime(18, 0));
        service.settleDue();
        assertThat(mails("Edo Tensei là hạng 1")).isEqualTo(before + 1);
        service.settleDue();
        d = json(get(API));
        assertThat(mails("Edo Tensei là hạng 1")).isEqualTo(before + 1); // không phát lại
        assertThat(d.path("bosses").get(8).path("hp").asLong()).isEqualTo(full);
        assertThat(d.path("bosses").get(8).path("myHurt").asLong()).isZero();
    }

    @Test
    void lastHitTakesTheKillRewardAndTheBossRevivesFourHoursLater() throws Exception {
        json(get(API));
        JsonNode f = null;
        int slot = 10;
        do { // một số Boss tự hồi máu hoặc hạ tướng trước, nên thử lần lượt trong 5 lượt
            OriginalRebornBossState b = bossRepo.findById(--slot).orElseThrow();
            b.setHp(1);
            bossRepo.save(b);
            f = fight(slot);
        } while (!f.path("killed").asBoolean() && slot > 5);
        assertThat(f.path("killed").asBoolean()).isTrue();
        assertThat(mails("kích sát thành công BOSS")).isPositive();
        assertThat(f.path("reborn").path("bosses").get(slot - 1).path("reviveIn").asLong()).isBetween(7_200L, 14_400L);
        refused(slot);
        on(DAY.atTime(23, 0));
        assertThat(json(get(API)).path("bosses").get(slot - 1).path("hp").asLong()).isGreaterThan(1);
    }
}
