package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEquipCompCatalog;
import com.academy.arena.domain.catalog.OriginalFavorCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/** Kiểm thử tích hợp G12 (Ghép 3→1 TAB_EquipComp + Nung chảy trang bị) & G11 (Hảo Cảm gốc favour_pb). */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:orig_favor_forge_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=200",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class OriginalFavorAndForgeIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalEquipCompCatalog equipCompCatalog;
    @Autowired private OriginalFavorCatalog favorCatalog;
    @Autowired private PlayerProfileRepository playerRepo;

    @Test
    void catalogsMatchAuthenticApkTables() {
        assertEquals(64, equipCompCatalog.getAll().size());
        assertNotNull(equipCompCatalog.getByTarget(1400102));
        assertEquals(3, equipCompCatalog.getByTarget(1400102).needNum());
        assertEquals(1056L, equipCompCatalog.getByTarget(1400102).goldCost());

        assertEquals(11, favorCatalog.getHeroLevels().size());
        assertEquals(15, favorCatalog.getGiftItems().size());
        assertEquals(100, favorCatalog.getPlayerLevels().size());
        assertFalse(favorCatalog.getDialogues(11512L).isEmpty());
    }

    @Test
    void g12EquipSynthesizeSmeltAndG11FavorFlowWorkEndToEnd() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode init = getJson(session, "/api/state");
        long playerId = init.path("profile").path("id").asLong();
        PlayerProfile me = playerRepo.findById(playerId).orElseThrow();
        me.setGold(10_000_000L);
        me.setGems(5_000L);
        playerRepo.save(me);

        // Cấp Angewomon 12516 để test Hảo Cảm + Lực Chiến tăng thật
        postJson(session, "/api/original-heroes/tutorial-first-summon");
        long powerBefore = getJson(session, "/api/state").path("totalTeamPower").asLong();

        // --- G12: Đúc 4 cây Gậy Tân Thủ (1400101), ghép 3→1 lên Gậy Đặc Chế (1400102), nung chảy cây còn lại ---
        for (int i = 0; i < 4; i++) {
            postJson(session, "/api/original-heroes/loadout/equipment/craft?configId=1400101");
        }
        JsonNode recipes = getJson(session, "/api/original-heroes/loadout/equipment/recipes");
        assertEquals(64, recipes.size());

        JsonNode synth = postJson(session, "/api/original-heroes/loadout/equipment/synthesize?targetConfigId=1400102&times=1");
        assertEquals(1, synth.path("synthesizedCount").asInt());
        assertEquals(1400102, synth.path("created").get(0).path("configId").asInt());

        JsonNode smelt = postJson(session, "/api/original-heroes/loadout/equipment/smelt?maxQuality=2");
        assertTrue(smelt.path("smeltedCount").asInt() >= 1);
        assertTrue(smelt.path("forgePointsGained").asLong() > 0);

        // --- G11: Hảo Cảm gốc ---
        JsonNode fav = getJson(session, "/api/original/favor");
        assertEquals(15, fav.path("gifts").size());
        assertTrue(fav.path("gifts").get(0).path("showType").asInt() >= 1, "GiftStockDto phải trả showType (1..4)");
        assertFalse(fav.path("heroes").isEmpty());
        JsonNode firstHero = fav.path("heroes").get(0);
        long heroId = firstHero.path("originalHeroId").asLong();
        assertTrue(firstHero.path("stars").asInt() >= 1, "HeroFavorSummaryDto phải trả số sao thật >= 1");
        assertFalse(firstHero.path("milestones").isEmpty());
        JsonNode firstMile = firstHero.path("milestones").get(0);
        assertTrue(firstMile.path("rewardItemId").asInt() > 0, "FavorMilestoneDto phải giải mã rewardItemId từ DropID 6202..6211");
        assertTrue(firstMile.path("rewardCount").asLong() > 0, "FavorMilestoneDto phải giải mã rewardCount > 0");

        // Tặng 3× quà Trung cấp 1204 (+120 Hảo Cảm, +120 Mị Lực, +6000 HP, +600 Công; mở Hảo Cảm cấp 2 & Mị Lực cấp 1)
        JsonNode gifted = postJsonBody(session, "/api/original/favor/" + heroId + "/gift",
                "{\"itemId\":1204,\"count\":3,\"buyIfMissing\":true}");
        assertTrue(gifted.path("newFavorLevel").asInt() >= 2);
        assertTrue(gifted.path("newPlayerFavorLevel").asInt() >= 1);
        assertTrue(gifted.path("overview").path("teamHpBonus").asLong() >= 400);

        // Tặng 1× quà Quý 1214 (cộng HP% / Công% theo bps) và kiểm tra overview phản ánh đúng
        JsonNode pctGifted = postJsonBody(session, "/api/original/favor/" + heroId + "/gift",
                "{\"itemId\":1214,\"count\":1,\"buyIfMissing\":true}");
        JsonNode updatedHero = pctGifted.path("overview").path("heroes").get(0);
        assertTrue(updatedHero.path("bonusHpPctBps").asLong() > 0 || updatedHero.path("bonusAtkPctBps").asLong() > 0,
                "Quà Hảo Cảm cao cấp phải cộng bonusHpPctBps hoặc bonusAtkPctBps");

        // Nhận quà mốc Hảo Cảm cấp 2 (DropID 6202)
        JsonNode claimed = postJson(session, "/api/original/favor/" + heroId + "/claim-milestone/2");
        assertFalse(claimed.path("rewards").isEmpty());

        // Xác minh Lực Chiến đội hình tăng thật nhờ Hào Quang Mị Lực + Hảo Cảm
        long powerAfter = getJson(session, "/api/state").path("totalTeamPower").asLong();
        assertTrue(powerAfter > powerBefore, "Lực Chiến phải tăng thật sau khi tặng quà Hảo Cảm (" + powerBefore + " -> " + powerAfter + ")");
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult res = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url) throws Exception {
        MvcResult res = mockMvc.perform(post(url).session(session).with(csrf())).andExpect(status().isOk()).andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }

    private JsonNode postJsonBody(MockHttpSession session, String url, String body) throws Exception {
        MvcResult res = mockMvc.perform(post(url).session(session).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(res.getResponse().getContentAsString());
    }
}
