package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog;
import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.time.DayOfWeek;
import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Nguồn nhận vật phẩm (Q49): tiệm Vật Liệu Hiếm, hạn mua theo tuần, dữ liệu "Cách nhận". */
@SpringBootTest
@AutoConfigureMockMvc
class ItemSourceIntegrationTest {

    @Autowired private MockMvc mvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalShopExtrasStateRepository shopStateRepo;
    @Autowired private OriginalShopExtrasCatalog shops;
    @Autowired private OriginalItemCatalog items;
    @Autowired private OriginalRewardService rewards;

    private final MockHttpSession session = new MockHttpSession();

    private JsonNode shop(int id) throws Exception {
        return mapper.readTree(mvc.perform(get("/api/original/shop/" + id).session(session))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsByteArray());
    }

    private void buy(int goodsId, int count, int code) throws Exception {
        mvc.perform(post("/api/original/shop/9001/buy/" + goodsId + "?count=" + count).session(session).with(csrf()))
                .andExpect(status().is(code));
    }

    @Test
    void rareShopSellsMissingMaterialsWithWeeklyLimit() throws Exception {
        long me = mapper.readTree(mvc.perform(get("/api/state").session(session)).andReturn().getResponse()
                .getContentAsByteArray()).path("profile").path("id").asLong();
        PlayerProfile p = playerRepo.findById(me).orElseThrow();
        p.setGems(5_000L);
        playerRepo.save(p);

        JsonNode view = shop(OriginalShopExtrasCatalog.SHOP_ID_RARE);
        assertEquals(25, view.path("goods").size());
        view.path("goods").forEach(g -> assertNotNull(items.get(g.path("itemId").asInt())));

        // Cửa Thứ Nguyên: 2.000 KC, tối đa 2 mỗi tuần
        int gate = shops.goodsInGroup(9001).stream().filter(g -> g.itemId() == 1115).findFirst().orElseThrow().id();
        long before = rewards.stackCount(me, 1115);
        buy(gate, 3, 409);
        buy(gate, 2, 200);
        assertEquals(before + 2, rewards.stackCount(me, 1115));
        assertEquals(1_000L, playerRepo.findById(me).orElseThrow().getGems());
        buy(gate, 1, 409);

        // Sang ngày khác trong tuần vẫn hết lượt, sang tuần mới mua lại được
        LocalDate today = GameTime.today();
        LocalDate monday = today.with(DayOfWeek.MONDAY);
        if (!monday.equals(today)) {
            resetDate(me, monday);
            assertEquals(2, bought(gate));
        }
        resetDate(me, monday.minusDays(1));
        assertEquals(0, bought(gate));
    }

    private void resetDate(long me, LocalDate day) {
        OriginalShopExtrasState st = shopStateRepo.findByPlayerId(me).orElseThrow();
        st.setResetDate(day);
        shopStateRepo.save(st);
    }

    private int bought(int goodsId) throws Exception {
        for (JsonNode g : shop(9001).path("goods")) if (g.path("goodsId").asInt() == goodsId) return g.path("boughtCount").asInt();
        throw new AssertionError("Thiếu mặt hàng " + goodsId);
    }

    @Test
    void everySourceLinkIsDefinedAndRareGoodsAreListed() throws Exception {
        JsonNode d = mapper.readTree(new ClassPathResource("static/classic/data/original-item-sources.json").getInputStream());
        d.path("items").forEach(ids -> ids.forEach(id -> assertTrue(d.path("sources").has(id.asText()), "Thiếu nguồn " + id)));
        shops.goodsInGroup(9001).forEach(g -> {
            boolean listed = false;
            for (JsonNode id : d.path("items").path(String.valueOf(g.itemId()))) listed |= id.asInt() == 19001;
            assertTrue(listed, "Cách nhận của #" + g.itemId() + " phải chỉ tới Tiệm Vật Liệu Hiếm");
        });
        assertEquals(1018, d.path("names").path("ma tinh phụ linh").asInt());
    }
}
