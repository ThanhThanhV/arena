package com.academy.arena;

import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalRewardService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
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

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Mọi thẻ trong màn Tiệm làm mới được 100 lượt mỗi ngày, 20 Kim Cương một lượt (Q72). */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:shop_refresh_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class ShopRefreshIntegrationTest {

    private static final int[] SHOPS = {1, 2, 3, 4, 5, 6, 7, 8, 14, 19, 23, 38, 39, 42, 44, 9001};

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalShopExtrasStateRepository stateRepo;
    @Autowired private GuildMemberRepository memberRepo;
    @Autowired private OriginalRewardService rewards;

    private final MockHttpSession session = new MockHttpSession();
    private long playerId;

    @BeforeEach
    void setUp() throws Exception {
        playerId = json(get("/api/state")).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(playerId).orElseThrow();
        p.setGems(1_000_000);
        p.setGold(1_000_000_000);
        p.setPlayerLevel(200);
        playerRepo.save(p);
    }

    private JsonNode json(MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(session).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(MockHttpServletRequestBuilder req) throws Exception {
        return mockMvc.perform(req.session(session).with(csrf())).andExpect(status().is4xxClientError()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private long gems() { return playerRepo.findById(playerId).orElseThrow().getGems(); }

    @Test
    void everyCentreShopRefreshesForTwentyDiamonds() throws Exception {
        for (int id : SHOPS) {
            JsonNode shop = json(get("/api/original/shop/" + id));
            assertThat(shop.path("canRefresh").asBoolean()).as("tiệm " + id).isTrue();
            assertThat(shop.path("refreshLimit").asInt()).isEqualTo(100);
            assertThat(shop.path("refreshCostItemId").asInt()).isEqualTo(8002);
            long before = gems();
            JsonNode after = json(post("/api/original/shop/" + id + "/refresh"));
            assertThat(before - gems()).as("tiệm " + id).isEqualTo(20);
            assertThat(after.path("refreshesToday").asInt()).isEqualTo(1);
            assertThat(after.path("goods")).isNotEmpty();
        }
        for (int id : new int[]{21, 22, 40}) assertThat(refused(post("/api/original/shop/" + id + "/refresh"))).contains("không hỗ trợ");
    }

    @Test
    void refreshRestocksPeriodGoodsAndStopsAtTheDailyLimit() throws Exception {
        rewards.addStack(playerId, 8007, 1_000_000_000L);
        JsonNode good = json(get("/api/original/shop/6")).path("goods").get(0);
        int goodsId = good.path("goodsId").asInt();
        json(post("/api/original/shop/6/buy/" + goodsId + "?count=" + good.path("buyLimit").asInt()));
        assertThat(json(get("/api/original/shop/6")).path("goods").get(0).path("soldOut").asBoolean()).isTrue();
        assertThat(json(post("/api/original/shop/6/refresh")).path("goods").get(0).path("soldOut").asBoolean()).as("hạn mua tuần tính lại").isFalse();

        OriginalShopExtrasState st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setShopRefreshJson("{\"6\":100}");
        stateRepo.save(st);
        long before = gems();
        assertThat(refused(post("/api/original/shop/6/refresh"))).contains("100");
        assertThat(gems()).isEqualTo(before);
        st = stateRepo.findByPlayerId(playerId).orElseThrow();
        st.setResetDate(st.getResetDate().minusDays(1));
        stateRepo.save(st);
        assertThat(json(get("/api/original/shop/6")).path("refreshesToday").asInt()).as("sang ngày có lại 100 lượt").isZero();
    }

    @Test
    void guildCoinShopRefreshes() throws Exception {
        assertThat(refused(post("/api/guild/shop/refresh"))).isNotBlank();
        json(post("/api/guild/create").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Lam Moi\",\"bannerIcon\":\"x\",\"notice\":\"y\"}"));
        var member = memberRepo.findByPlayerId(playerId).orElseThrow();
        member.setGuildCoins(1_000_000);
        memberRepo.save(member);
        String code = json(get("/api/guild/overview")).path("shopOffers").get(0).path("code").asText();
        json(post("/api/guild/shop/buy/" + code));
        refused(post("/api/guild/shop/buy/" + code));
        long before = gems();
        JsonNode ov = json(post("/api/guild/shop/refresh"));
        assertThat(before - gems()).isEqualTo(20);
        assertThat(ov.path("shopRefreshesToday").asInt()).isEqualTo(1);
        json(post("/api/guild/shop/buy/" + code));
    }
}
