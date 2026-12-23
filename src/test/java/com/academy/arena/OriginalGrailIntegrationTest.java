package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalGrailCatalog;
import com.academy.arena.domain.entity.OriginalGrailState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalGrailStateRepository;
import com.academy.arena.repository.OriginalTreasureDrawLogRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalHeroSkillAdapter;
import com.academy.arena.service.OriginalMonsterBattleService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.SpecialShopService;
import com.academy.arena.service.StatCalculatorService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;
import java.util.stream.Collectors;

import static org.assertj.core.api.Assertions.assertThat;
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

/** Trận Chiến Chén Thánh, Kho Báu Đế Vương, Cửa Hàng Bảo Khí và gói Bảo Khí trong Shop Đặc Biệt. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
// H2 riêng và đóng sau khi chạy để không giữ thêm một ApplicationContext trong bộ nhớ
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:grail_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class OriginalGrailIntegrationTest {

    private static final String API = "/api/original/grail";

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalGrailStateRepository stateRepo;
    @Autowired private OriginalTreasureDrawLogRepository logRepo;
    @Autowired private RelicRepository relicRepo;
    @Autowired private OriginalRewardService rewards;
    @Autowired private OriginalGrailCatalog catalog;
    @Autowired private GuestCleanupService cleanup;
    @Autowired private CombatTeamBuilderService teamBuilder;
    @Autowired private CombatEngineService engine;
    @Autowired private OriginalHeroSkillAdapter adapter;
    @Autowired private StatCalculatorService statCalc;
    @MockitoBean private OriginalMonsterBattleService battles;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;
    /** Chỉ số quái dùng cho trận thử: yếu để chắc thắng, mạnh để chắc thua. */
    private long monsterStat = 1L;

    @BeforeEach
    void setUp() throws Exception {
        OriginalMonsterBattleService real = new OriginalMonsterBattleService(teamBuilder, engine, adapter, statCalc);
        when(battles.fight(any(), any(), any(), any(), anyInt(), anyString(), anyString(), anyInt(), anyBoolean(), anyLong()))
                .thenAnswer(i -> {
                    LongFunction<Monster> source = i.getArgument(2);
                    LongFunction<Monster> scaled = id -> {
                        Monster m = source.apply(id);
                        return new Monster(m.id(), m.name(), m.level(), m.heroType(), m.quality(), m.star(), m.race(), m.normalAttackId(),
                                List.of(), m.shapeId(), m.monsterType(), m.size(), m.fightValue(),
                                Map.of(2, monsterStat, 3, monsterStat, 5, 1L));
                    };
                    return real.fight(i.getArgument(0), i.getArgument(1), scaled, i.getArgument(3), i.getArgument(4),
                            i.getArgument(5), i.getArgument(6), i.getArgument(7), i.getArgument(8), i.getArgument(9));
                });
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        json(get("/api/original-heroes/collection"));
        json(get("/api/original-heroes/formation"));
        level(110);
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
        p.setGems(100_000L);
        playerRepo.save(p);
    }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    private OriginalGrailState state() { return stateRepo.findByPlayerId(playerId).orElseThrow(); }

    /** Đánh dấu vượt hết ải các chương 1..n với đủ 3 sao. */
    private void clearStages(int n, int upToLevelInLast) throws Exception {
        Map<Integer, List<Integer>> stars = new java.util.TreeMap<>();
        for (int s = 1; s <= n; s++) {
            int last = s == n ? upToLevelInLast : 10;
            catalog.levels(s).stream().filter(l -> l.level() <= last).forEach(l -> stars.put(l.id(), l.starTasks()));
        }
        OriginalGrailState st = state();
        st.setStarsJson(mapper.writeValueAsString(stars));
        stateRepo.save(st);
    }

    @Test
    void warChargesOnlyWinsUnlocksChaptersAndPaysStarBoxes() throws Exception {
        level(104);
        assertThat(json(get(API + "/war")).path("open").asBoolean()).isFalse();
        conflict(API + "/war/1/1/challenge");
        level(110);

        JsonNode war = json(get(API + "/war"));
        assertThat(war.path("count").asInt()).isEqualTo(2);
        assertThat(war.path("stages")).hasSize(4);
        assertThat(war.path("stages").get(0).path("levels")).hasSize(10);
        assertThat(war.path("stages").get(1).path("unlocked").asBoolean()).isFalse();
        conflict(API + "/war/1/2/challenge");
        conflict(API + "/war/2/1/challenge");

        monsterStat = 1_000_000_000L;
        JsonNode lost = json(post(API + "/war/1/1/challenge"));
        assertThat(lost.path("victory").asBoolean()).isFalse();
        assertThat(lost.path("war").path("count").asInt()).isEqualTo(2);
        assertThat(lost.path("award")).isEmpty();

        monsterStat = 1L;
        long shards = rewards.stackCount(playerId, 1058);
        JsonNode won = json(post(API + "/war/1/1/challenge"));
        assertThat(won.path("victory").asBoolean()).isTrue();
        assertThat(won.path("firstClear").asBoolean()).isTrue();
        assertThat(won.path("war").path("count").asInt()).isEqualTo(1);
        assertThat(rewards.stackCount(playerId, 1058)).isEqualTo(shards + 23);

        // Ải Boss: hai đội, tốn 1 lượt; hết lượt thì mua 100 KC, tối đa 2 lần
        clearStages(1, 9);
        JsonNode boss = json(post(API + "/war/1/10/challenge"));
        assertThat(boss.path("battles")).hasSize(2);
        assertThat(boss.path("war").path("count").asInt()).isZero();
        assertThat(boss.path("war").path("stages").get(1).path("unlocked").asBoolean()).isTrue();
        conflict(API + "/war/1/1/sweep");
        long gems = gems();
        json(post(API + "/war/buy"));
        json(post(API + "/war/buy"));
        conflict(API + "/war/buy");
        assertThat(gems()).isEqualTo(gems - 200L);

        shards = rewards.stackCount(playerId, 1058);
        json(post(API + "/war/1/1/sweep"));
        assertThat(rewards.stackCount(playerId, 1058)).isEqualTo(shards + 5);
        conflict(API + "/war/1/1/challenge"); // đã 3 sao

        // Rương sao: 27 sao trở lên nhận được mốc 10 và 20, không nhận hai lần
        int relics = relicRepo.findByPlayerIdOrderByIdAsc(playerId).size();
        json(post(API + "/war/1/box/1"));
        assertThat(relicRepo.findByPlayerIdOrderByIdAsc(playerId)).hasSize(relics + 1);
        conflict(API + "/war/1/box/1");
        conflict(API + "/war/2/box/1");

        assertThat(json(get("/api/ranks/GRAIL")).path("myRank").asInt()).isPositive();

        OriginalGrailState st = state();
        st.setResetDate(LocalDate.now().minusDays(1));
        stateRepo.save(st);
        war = json(get(API + "/war"));
        assertThat(war.path("count").asInt()).isEqualTo(2);
        assertThat(war.path("buyLeft").asInt()).isEqualTo(2);
        assertThat(war.path("totalStars").asInt()).isGreaterThanOrEqualTo(27);
    }

    @Test
    void feteUsesFreeThenKeysThenGemsAndGuaranteesGrades() throws Exception {
        long gems = gems();
        JsonNode free = json(post(API + "/fete/draw?count=1"));
        assertThat(free.path("award")).hasSize(1);
        assertThat(gems()).isEqualTo(gems);
        assertThat(free.path("fete").path("free").asBoolean()).isFalse();

        rewards.addStack(playerId, 1060, 10L);
        json(post(API + "/fete/draw?count=10"));
        assertThat(rewards.stackCount(playerId, 1060)).isZero();
        assertThat(gems()).isEqualTo(gems);

        // Kim Cương: 900 cho 10 lần, 100 cho 1 lần, tối đa 20 lượt mỗi ngày
        json(post(API + "/fete/draw?count=10"));
        assertThat(gems()).isEqualTo(gems - 900L);
        json(post(API + "/fete/draw?count=1"));
        assertThat(gems()).isEqualTo(gems - 1_000L);
        conflict(API + "/fete/draw?count=10");
        for (int i = 0; i < 9; i++) json(post(API + "/fete/draw?count=1"));
        conflict(API + "/fete/draw?count=1");

        // Bảo hiểm: lượt thứ 15 ra Ưu Tú trở lên, lượt thứ 25 ra Hoàn Mỹ
        OriginalGrailState st = state();
        assertThat(st.getDrawTotal()).isEqualTo(31);
        st.setDrawLucky(catalog.purpleMust() - 1);
        st.setDrawOrange(0);
        stateRepo.save(st);
        rewards.addStack(playerId, 1060, 2L);
        int purple = json(post(API + "/fete/draw?count=1")).path("award").get(0).path("itemId").asInt();
        assertThat(purple / 100 % 10).isGreaterThanOrEqualTo(2);
        st = state();
        assertThat(st.getDrawLucky()).isZero();
        st.setDrawOrange(catalog.orangeMust() - 1);
        stateRepo.save(st);
        int orange = json(post(API + "/fete/draw?count=1")).path("award").get(0).path("itemId").asInt();
        assertThat(orange / 100 % 10).isEqualTo(3);

        // Rương tích lũy: đủ 4 rương thì trừ 100 lượt và mở vòng mới
        conflict(API + "/fete/box/2");
        st = state();
        st.setDrawTotal(104);
        stateRepo.save(st);
        for (int pos = 1; pos <= 3; pos++) json(post(API + "/fete/box/" + pos));
        conflict(API + "/fete/box/1");
        JsonNode round = json(post(API + "/fete/box/4")).path("fete");
        assertThat(round.path("total").asInt()).isEqualTo(4);
        assertThat(round.path("boxes").get(0).path("claimed").asBoolean()).isFalse();
        assertThat(rewards.stackCount(playerId, 3122)).isEqualTo(2L);

        assertThat(logRepo.findByPlayerIdOrderByIdDesc(playerId)).hasSize(catalog.personalLog());
        assertThat(round.path("serverLog").size()).isBetween(1, catalog.serverLog());
        assertThat(cleanup.purgeOrphanGuest(playerId)).isTrue();
        assertThat(logRepo.findByPlayerIdOrderByIdDesc(playerId)).isEmpty();
        assertThat(stateRepo.findByPlayerId(playerId)).isEmpty();
    }

    @Test
    void relicShopSellsRandomAndPerfectRelicsForShards() throws Exception {
        for (int suit = 1; suit <= 12; suit++) assertThat(json(get(API + "/shop/" + suit)).path("goods").size()).isGreaterThanOrEqualTo(8);
        JsonNode shop = json(get(API + "/shop/1"));
        assertThat(shop.path("goods")).hasSize(10); // bỏ dòng LvMin 999
        conflict(API + "/shop/goods/260401/buy");
        rewards.addStack(playerId, 1058, 1_000L);

        JsonNode random = json(post(API + "/shop/goods/260401/buy?count=3"));
        assertThat(random.path("shop").path("shards").asLong()).isEqualTo(1_000L - 117L);
        for (JsonNode a : random.path("award")) assertThat(a.path("itemId").asInt()).isIn(101111, 101211, 101311);
        assertThat(random.path("award")).hasSize(3);
        assertThat(json(post(API + "/shop/goods/260801/buy")).path("award").get(0).path("itemId").asInt()).isEqualTo(101311);

        json(post(API + "/shop/goods/260201/buy?count=50"));
        conflict(API + "/shop/goods/260201/buy");
    }

    @Test
    void specialShopSellsAWholeRelicSetForOneThousandGems() throws Exception {
        JsonNode product = null;
        for (JsonNode x : json(get("/api/original/special-shop")).path("products")) {
            if (SpecialShopService.CAT_TREASURE_SET.equals(x.path("categoryId").asText())) product = x;
        }
        assertThat(product).isNotNull();
        assertThat(product.path("priceGems").asLong()).isEqualTo(1_000L);
        assertThat(product.path("choices")).hasSize(12);
        long gems = gems();
        json(post("/api/original/special-shop/buy").contentType(MediaType.APPLICATION_JSON)
                .content("{\"categoryId\":\"treasure_set\",\"choiceId\":11,\"quantity\":20}"));
        assertThat(gems()).isEqualTo(gems - 20_000L);
        Map<Integer, Long> got = relicRepo.findByPlayerIdOrderByIdAsc(playerId).stream()
                .filter(r -> r.getOriginalConfigId() != null && r.getOriginalConfigId() / 1000 == 111)
                .collect(Collectors.groupingBy(r -> r.getOriginalConfigId(), Collectors.counting()));
        assertThat(got).containsExactlyInAnyOrderEntriesOf(Map.of(111311, 20L, 111312, 20L, 111313, 20L, 111314, 20L));
    }
}
