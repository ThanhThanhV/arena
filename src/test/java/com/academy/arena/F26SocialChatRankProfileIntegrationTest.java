package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalRankRewardCatalog;
import com.academy.arena.domain.catalog.OriginalRoleCosmeticCatalog;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalCampaignStateRepository;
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

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * F26 — Bạn bè + Chat + Xếp hạng + Hồ sơ nhân vật (P2):
 * kiểm chứng TAB_Gift (8027/8001), GV[116], TAB_RankReward (123 mốc), TAB_RoleHeadFrame (54 khung),
 * Role Model, Avatar đồng bộ sang Bạn bè & Chat, và chấm đỏ I8.
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:f26_social_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=60",
        "academy.dev.keep-resources=false",
        "academy.starter.test-mode=false"
})
class F26SocialChatRankProfileIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private OriginalRankRewardCatalog rankRewardCatalog;
    @Autowired private OriginalRoleCosmeticCatalog roleCosmeticCatalog;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalCampaignStateRepository campaignRepo;

    @Test
    void f26CatalogsMatchApkTables() {
        assertEquals(123, rankRewardCatalog.totalCount());
        assertEquals(40, rankRewardCatalog.forBoard("POWER").size());
        assertEquals(34, rankRewardCatalog.forBoard("CAMPAIGN").size());
        assertEquals(49, rankRewardCatalog.forBoard("TOWER").size());
        assertEquals(8002, rankRewardCatalog.rewardItemId());
        assertEquals(50L, rankRewardCatalog.rewardCount());
        assertEquals(54, roleCosmeticCatalog.frames().size());
        assertNotNull(roleCosmeticCatalog.frame(1));
    }

    @Test
    void f26FriendsChatRankRewardsAndProfileCosmeticsWorkEndToEnd() throws Exception {
        MockHttpSession sessionA = new MockHttpSession();
        MockHttpSession sessionB = new MockHttpSession();
        long idA = getJson(sessionA, "/api/state").path("profile").path("id").asLong();
        long idB = getJson(sessionB, "/api/state").path("profile").path("id").asLong();

        // 1. Profile Cosmetics (UISpace + UISpaceFigure): đổi Avatar, Khung AVA, Hình tượng
        JsonNode card0 = getJson(sessionA, "/api/profile-card");
        assertEquals(1, card0.path("avatarFrameId").asInt());
        assertEquals(54, card0.path("frames").size());

        JsonNode afterAvatar = postJson(sessionA, "/api/profile-card/avatar", Map.of("modelId", "115121"));
        assertEquals("115121", afterAvatar.path("avatarModelId").asText());

        JsonNode afterModel = postJson(sessionA, "/api/profile-card/model", Map.of("modelId", "115131"));
        assertEquals("115131", afterModel.path("roleModelId").asText());

        // Player Lv.60 mở khung 103 (Q28) nhưng chưa mở khung VIP5 (101)
        JsonNode afterFrame = postJson(sessionA, "/api/profile-card/frame/103", null);
        assertEquals(103, afterFrame.path("avatarFrameId").asInt());
        mockMvc.perform(post("/api/profile-card/frame/101").session(sessionA).with(csrf()))
                .andExpect(status().isConflict());

        // 2. Chat: tin nhắn Thế giới trả kèm senderAvatar chuẩn đã chọn ở UISpace
        JsonNode chatAfterSend = postJson(sessionA, "/api/chat?afterId=0", Map.of("channel", "WORLD", "content", "Xin chao F26"));
        JsonNode lastMsg = chatAfterSend.path("messages").get(chatAfterSend.path("messages").size() - 1);
        assertEquals("Xin chao F26", lastMsg.path("content").asText());
        assertEquals("herohead_115121", lastMsg.path("senderAvatar").asText());

        // 3. Bạn bè: maxFriends=100 (GV[116]), lời mời bật hasRedDot, tặng quà +10K Vàng (TAB_Gift[1]), nhận quà +20 điểm (8027) & +10K Vàng (TAB_Gift[2])
        postJson(sessionA, "/api/friends/" + idB + "/request", null);
        JsonNode bBeforeAccept = getJson(sessionB, "/api/friends");
        assertEquals(100, bBeforeAccept.path("maxFriends").asInt());
        assertTrue(bBeforeAccept.path("hasRedDot").asBoolean(), "I8: có lời mời kết bạn phải bật chấm đỏ");
        postJson(sessionB, "/api/friends/" + idA + "/accept", null);

        long goldABefore = playerRepo.findById(idA).orElseThrow().getGold();
        JsonNode aAfterGift = postJson(sessionA, "/api/friends/" + idB + "/gift", null);
        long goldAAfter = playerRepo.findById(idA).orElseThrow().getGold();
        assertEquals(goldABefore + 10_000L, goldAAfter, "TAB_Gift[1]: tặng quà bạn bè thưởng 10.000 Vàng");
        assertEquals("herohead_115121", getJson(sessionB, "/api/friends").path("friends").get(0).path("avatarKey").asText(),
                "Avatar chọn ở UISpace phải đồng bộ sang danh sách Bạn bè");

        JsonNode bWaiting = getJson(sessionB, "/api/friends");
        assertTrue(bWaiting.path("hasRedDot").asBoolean(), "I8: có quà tình bạn chờ nhận phải bật chấm đỏ");
        long goldBBefore = playerRepo.findById(idB).orElseThrow().getGold();
        int fpBBefore = bWaiting.path("friendshipPoints").asInt();
        JsonNode bClaimed = postJson(sessionB, "/api/friends/gifts/claim", null);
        assertEquals(fpBBefore + 20, bClaimed.path("friendshipPoints").asInt(), "TAB_Gift[2] / Drop 3101: nhận quà +20 Quà Bạn Bè (8027)");
        assertEquals(goldBBefore + 10_000L, playerRepo.findById(idB).orElseThrow().getGold(), "TAB_Gift[2] / Drop 3101: nhận quà +10.000 Vàng");
        assertFalse(bClaimed.path("hasRedDot").asBoolean(), "I8: nhận xong quà và không còn lời mời phải tắt chấm đỏ");

        // 4. Bảng Xếp Hạng & Thưởng Mốc TAB_RankReward (123 mốc, Drop 501 = 50 KC)
        PlayerProfile pA = playerRepo.findById(idA).orElseThrow();
        pA.setHighestClearedStage(110); // vượt mốc đầu tiên CAMPAIGN (id=41, target=100)
        playerRepo.save(pA);

        JsonNode rankOv = getJson(sessionB, "/api/ranks");
        assertTrue(rankOv.path("totalClaimableRewards").asInt() >= 1, "I8: toàn máy chủ đạt mốc ải 100 phải mở thưởng xếp hạng cho người chơi");

        JsonNode campRewards = getJson(sessionB, "/api/ranks/CAMPAIGN/rewards");
        assertEquals(34, campRewards.path("milestones").size());
        assertTrue(campRewards.path("milestones").get(0).path("unlocked").asBoolean());
        assertFalse(campRewards.path("milestones").get(0).path("claimed").asBoolean());
        int firstMilestoneId = campRewards.path("milestones").get(0).path("id").asInt();

        long gemsBBefore = playerRepo.findById(idB).orElseThrow().getGems();
        JsonNode claimRes = postJson(sessionB, "/api/ranks/CAMPAIGN/rewards/" + firstMilestoneId + "/claim", null);
        assertEquals(8002, claimRes.path("rewardItemId").asInt());
        assertEquals(50L, claimRes.path("rewardCount").asLong());
        assertEquals(gemsBBefore + 50L, playerRepo.findById(idB).orElseThrow().getGems(), "TAB_Drop[501]: nhận mốc xếp hạng +50 KC");

        // Chặn nhận trùng (409) & chặn mốc chưa đạt (ải 595, id=74 -> 409)
        mockMvc.perform(post("/api/ranks/CAMPAIGN/rewards/" + firstMilestoneId + "/claim").session(sessionB).with(csrf()))
                .andExpect(status().isConflict());
        mockMvc.perform(post("/api/ranks/CAMPAIGN/rewards/74/claim").session(sessionB).with(csrf()))
                .andExpect(status().isConflict());
    }

    private JsonNode getJson(MockHttpSession session, String url) throws Exception {
        MvcResult r = mockMvc.perform(get(url).session(session)).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession session, String url, Object body) throws Exception {
        var req = post(url).session(session).with(csrf());
        if (body != null) req.contentType(MediaType.APPLICATION_JSON).content(mapper.writeValueAsString(body));
        MvcResult r = mockMvc.perform(req).andExpect(status().isOk()).andReturn();
        return mapper.readTree(r.getResponse().getContentAsString());
    }
}
