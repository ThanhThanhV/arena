package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.entity.Friendship;
import com.academy.arena.domain.entity.OriginalTrialState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalTrialStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroLeaseService;
import com.academy.arena.service.OriginalTrialService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.OriginalMonsterBattleService;
import com.academy.arena.service.StatCalculatorService;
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
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.within;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Khiêu Chiến Giới Hạn: chặng nhiều ải, giữ HP, chọn buff, thưởng ngày, thưởng hạng và mượn tướng bạn bè. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:trial_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalTrialIntegrationTest {

    private static final String API = "/api/original/trial";
    private static final LocalDate DAY = LocalDate.of(2030, 1, 7);

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalTrialStateRepository stateRepo;
    @Autowired private FriendshipRepository friendRepo;
    @Autowired private OriginalHeroLeaseService leases;
    @Autowired private OriginalTrialService service;
    @Autowired private GuestCleanupService cleanup;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private CombatEngineService engine;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private StatCalculatorService statCalc;
    @MockitoBean private OriginalMonsterBattleService battles;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    private long monsterStat = 1L;
    /** Đội nhận được ở trận gần nhất, để kiểm hệ số công của sân. */
    private CombatTeamBuilderService.TeamBuild lastTeam;

    @BeforeEach
    void setUp() throws Exception {
        OriginalMonsterBattleService real = new OriginalMonsterBattleService(teamBuilder, engine, adapter, statCalc);
        when(battles.fightWithTeam(any(), anyString(), any(), any(), any(), anyInt(), anyString(), anyString(), anyInt(), anyBoolean(), anyLong()))
                .thenAnswer(i -> {
                    lastTeam = i.getArgument(0);
                    LongFunction<Monster> source = i.getArgument(3);
                    LongFunction<Monster> scaled = id -> {
                        Monster m = source.apply(id);
                        return new Monster(m.id(), m.name(), m.level(), m.heroType(), m.quality(), m.star(), m.race(), m.normalAttackId(),
                                List.of(), m.shapeId(), m.monsterType(), m.size(), m.fightValue(), Map.of(2, monsterStat, 3, monsterStat, 5, 1L));
                    };
                    return real.fightWithTeam(i.getArgument(0), i.getArgument(1), i.getArgument(2), scaled, i.getArgument(4), i.getArgument(5),
                            i.getArgument(6), i.getArgument(7), i.getArgument(8), i.getArgument(9), i.getArgument(10));
                });
        on(DAY);
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        level(110);
    }

    @AfterEach
    void restoreClock() {
        service.setClock(Clock.system(GameTime.zone()));
        leases.setClock(Clock.system(GameTime.zone()));
        stateRepo.deleteAll();
    }

    private void on(LocalDate day) {
        leases.setClock(Clock.fixed(day.atTime(12, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone()));
        service.setClock(Clock.fixed(day.atTime(12, 0).atZone(GameTime.zone()).toInstant(), GameTime.zone()));
    }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private void conflict(String url) throws Exception {
        mockMvc.perform(post(url).session(session).with(csrf())).andExpect(status().isConflict());
    }

    private void level(int lv) {
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setPlayerLevel(lv);
        p.setGems(1_000L);
        playerRepo.save(p);
    }

    private OriginalTrialState state() { return stateRepo.findByPlayerId(playerId).orElseThrow(); }

    /** Lưu đội gồm một tướng gốc của người chơi ở ô giữa, trả về thân yêu cầu /start. */
    private String team(MockHttpSession who) throws Exception {
        JsonNode f = mapper.readTree(mockMvc.perform(get("/api/original-heroes/formation").session(who)).andReturn()
                .getResponse().getContentAsString(StandardCharsets.UTF_8));
        for (JsonNode s : f.path("slots")) {
            if (s.path("originalHeroInstanceId").asLong() > 0) {
                hero = s.path("originalHeroInstanceId").asLong();
                return "{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":2,\"originalHeroInstanceId\":" + hero + "}]}";
            }
        }
        throw new AssertionError("Tài khoản mới phải có tướng");
    }

    private long hero;

    private MockHttpServletRequestBuilder start(String team, String query) {
        return post(API + "/start" + query).contentType(MediaType.APPLICATION_JSON).content(team);
    }

    private JsonNode pickBuff(JsonNode trial) throws Exception {
        assertThat(trial.path("choices")).hasSize(3);
        return json(post(API + "/buff?id=" + trial.path("choices").get(0).path("id").asInt()));
    }

    @Test
    void runKeepsHpAsksForBuffEveryFiveAndPaysEachLevelOncePerDay() throws Exception {
        level(24);
        assertThat(json(get(API)).path("open").asBoolean()).isFalse();
        conflict(API + "/challenge");
        level(25);
        String team = team(session);
        JsonNode t = json(start(team, ""));
        assertThat(t.path("active").asBoolean()).isTrue();
        conflict(API + "/challenge"); // chưa chọn buff
        t = pickBuff(t);
        assertThat(t.path("choices")).isEmpty();

        // bị thương ở trận trước thì trận sau vào sân với đúng HP đó
        OriginalTrialState st = state();
        st.setTeamJson(st.getTeamJson().replace("\"hpPct\":1.0", "\"hpPct\":0.5"));
        stateRepo.save(st);
        for (int lv = 1; lv <= 5; lv++) {
            JsonNode b = json(post(API + "/challenge"));
            assertThat(b.path("victory").asBoolean()).isTrue();
            assertThat(b.path("over").asBoolean()).isFalse();
            if (lv == 1) {
                JsonNode me = b.path("battle").path("initialUnits").get(0);
                assertThat(me.path("currentHp").asDouble() / me.path("maxHp").asDouble()).isBetween(0.4, 0.65);
            }
            t = b.path("trial");
        }
        assertThat(t.path("nextLevel").asInt()).isEqualTo(6);
        assertThat(t.path("choices")).hasSize(3); // vượt đủ 5 ải
        pickBuff(t);

        monsterStat = 100_000_000L;
        JsonNode lose = json(post(API + "/challenge"));
        assertThat(lose.path("victory").asBoolean()).isFalse();
        assertThat(lose.path("over").asBoolean()).isTrue();
        assertThat(lose.path("award")).isNotEmpty();
        assertThat(lose.path("trial").path("maxLevel").asInt()).isEqualTo(5);
        assertThat(lose.path("trial").path("clearedToday").asInt()).isEqualTo(5);

        // đánh lại trong ngày: không cộng thưởng lần nữa cho 5 ải đã qua
        monsterStat = 1L;
        pickBuff(json(start(team, "")));
        json(post(API + "/challenge"));
        assertThat(json(post(API + "/quit")).path("award")).isEmpty();

        JsonNode first = json(post(API + "/first-reward"));
        assertThat(first.path("award").get(0).path("itemId").asInt()).isEqualTo(8005);
        assertThat(first.path("trial").path("first").path("level").asInt()).isEqualTo(10);
        conflict(API + "/first-reward");
    }

    @Test
    void midnightClosesRunMailsRewardsAndMovesStart() throws Exception {
        String team = team(session);
        pickBuff(json(start(team, "")));
        json(post(API + "/challenge"));
        OriginalTrialState st = state();
        st.setMaxLevel(30);
        stateRepo.save(st);
        int mails = json(get("/api/original/mail")).path("mails").size();
        on(DAY.plusDays(1));
        JsonNode t = json(get(API));
        assertThat(t.path("active").asBoolean()).isFalse();
        assertThat(t.path("startLevel").asInt()).isEqualTo(20);
        JsonNode inbox = json(get("/api/original/mail")).path("mails");
        assertThat(inbox.size()).isEqualTo(mails + 2);
        assertThat(inbox.toString()).contains("đạt ải 1").contains("hạng 1");
        json(get(API));
        assertThat(json(get("/api/original/mail")).path("mails").size()).isEqualTo(mails + 2);
        assertThat(json(get("/api/ranks/TRIAL")).path("myRank").asInt()).isEqualTo(1);
    }

    @Test
    void friendHeroJoinsTheRunAndOwnerIsThanked() throws Exception {
        String team = team(session);
        MockHttpSession friend = new MockHttpSession();
        long friendId = mapper.readTree(mockMvc.perform(get("/api/state").session(friend)).andReturn().getResponse()
                .getContentAsString(StandardCharsets.UTF_8)).path("profile").path("id").asLong();
        mockMvc.perform(get("/api/original-heroes/collection").session(friend));
        PlayerProfile f = playerRepo.findById(friendId).orElseThrow();
        f.setPlayerLevel(60);
        playerRepo.save(f);
        long mine = hero;
        team(friend);
        long theirs = hero;
        for (long[] pair : new long[][]{{playerId, friendId}, {friendId, playerId}}) {
            Friendship fr = new Friendship(pair[0], pair[1], Friendship.ACCEPTED);
            friendRepo.save(fr);
        }
        mockMvc.perform(post(API + "/lease/lend?heroId=" + theirs).session(friend).with(csrf())).andExpect(status().isOk());
        mockMvc.perform(post(API + "/lease/lend?heroId=" + theirs).session(friend).with(csrf())).andExpect(status().isConflict());
        JsonNode lease = json(post(API + "/lease/borrow?friendId=" + friendId));
        assertThat(lease.path("borrow").get(0).path("selected").asBoolean()).isTrue();

        String two = "{\"pattern\":\"APK_RING_WIND\",\"slots\":[{\"slotIndex\":2,\"originalHeroInstanceId\":" + mine + "}]}";
        JsonNode t = pickBuff(json(start(two, "?leaseSlot=0")));
        assertThat(t.path("team")).hasSize(2);
        assertThat(t.path("team").get(0).path("leased").asBoolean()).isTrue();
        assertThat(json(post(API + "/challenge")).path("battle").path("initialUnits").findValues("playerSide").stream()
                .filter(JsonNode::asBoolean).count()).isEqualTo(2);
        assertThat(mapper.readTree(mockMvc.perform(get("/api/original/mail").session(friend)).andReturn().getResponse()
                .getContentAsString(StandardCharsets.UTF_8)).toString()).contains("Thưởng viện trợ");
        assertThat(cleanup.purgeOrphanGuest(playerId)).isTrue();
        assertThat(stateRepo.findByPlayerId(playerId)).isEmpty();
    }
}
