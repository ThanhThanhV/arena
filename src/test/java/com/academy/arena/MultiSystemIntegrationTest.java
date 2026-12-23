package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalArtifactCatalog;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Kiểm thử tích hợp 7 hệ thống:
 * 1. Đăng nhập, Tài khoản, Đổi mật khẩu, Đổi tên & Avatar (UISpace / UILogin)
 * 2. Thần Khí gốc (artifact_pb: mở khóa, nâng cấp, kỹ năng, tẩy luyện, thánh ấn, đúc lại, trang bị)
 * 3. Đấu Trường (lượt miễn phí, đội phòng thủ canonical, khiêu chiến)
 * 4. Kết Bạn + Nhận quà từng bạn + So tài giao hữu
 * 5. Bang Hội (tạo Bang, sửa thông báo, đổi tên Bang, điểm danh, cống hiến, Boss, nâng + đặt lại kỹ năng)
 */
@SpringBootTest
@AutoConfigureMockMvc
class MultiSystemIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalArtifactCatalog artifactCatalog;
    @Autowired private com.academy.arena.repository.PlayerProfileRepository playerRepo;
    @Autowired private com.academy.arena.service.OriginalMissionService missionService;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url, Object body) throws Exception {
        var req = post(url).session(s).with(csrf());
        if (body != null) {
            req = req.contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(body));
        }
        return objectMapper.readTree(mockMvc.perform(req)
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode putJson(MockHttpSession s, String url, Object body) throws Exception {
        var req = put(url).session(s).with(csrf())
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(body));
        return objectMapper.readTree(mockMvc.perform(req)
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void authAccountProfileRenameAndAvatarFlow() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");

        String uname = "u" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);

        // 1. Register keeping guest progress
        JsonNode reg = postJson(session, "/api/auth/register", Map.of(
                "username", uname,
                "password", "Secret123!",
                "displayName", "Học Viên A",
                "keepGuestProgress", true
        ));
        assertTrue(reg.path("authenticated").asBoolean());
        assertEquals(uname, reg.path("username").asText());

        // 2. Rename profile: 1st free, 2nd costs 200 KC
        JsonNode card0 = getJson(session, "/api/profile-card");
        assertEquals(0, card0.path("renameCount").asInt());
        assertEquals(0, card0.path("nextRenameGemCost").asLong());

        JsonNode card1 = postJson(session, "/api/profile-card/rename", Map.of("newName", "Bá Vương 01"));
        assertEquals("Bá Vương 01", card1.path("username").asText());
        assertEquals(1, card1.path("renameCount").asInt());
        assertEquals(200, card1.path("nextRenameGemCost").asLong());

        JsonNode card2 = postJson(session, "/api/profile-card/rename", Map.of("newName", "Bá Vương 02"));
        assertEquals("Bá Vương 02", card2.path("username").asText());
        assertEquals(2, card2.path("renameCount").asInt());

        // 3. Set avatar modelId
        JsonNode cardAv = postJson(session, "/api/profile-card/avatar", Map.of("modelId", 10201));
        assertEquals(10201, cardAv.path("avatarModelId").asInt());

        // 4. Change password -> logout -> login with new password
        postJson(session, "/api/auth/change-password", Map.of(
                "currentPassword", "Secret123!",
                "newPassword", "NewPass456!"
        ));
        postJson(session, "/api/auth/logout", null);

        MockHttpSession session2 = new MockHttpSession();
        JsonNode loginRes = postJson(session2, "/api/auth/login", Map.of(
                "username", uname,
                "password", "NewPass456!"
        ));
        assertTrue(loginRes.path("authenticated").asBoolean());
        assertEquals("Bá Vương 02", loginRes.path("displayName").asText());
    }

    @Test
    void originalArtifactFullLifecycleAndCatalogIntegrity() throws Exception {
        assertEquals(5, artifactCatalog.artifacts().size());
        assertEquals(1, artifactCatalog.artifacts().get(0).id());
        assertEquals(60001, artifactCatalog.artifacts().get(0).icon());

        MockHttpSession session = new MockHttpSession();
        long playerId = getJson(session, "/api/state").path("profile").path("id").asLong();

        // 1. Initial overview: #1 (Kiếm Thạch Trung) unlocked & equipped, #2 (Trảm Nguyệt) locked
        JsonNode ov = getJson(session, "/api/original/artifacts");
        assertEquals(5, ov.path("artifacts").size());
        assertEquals(1, ov.path("equippedArtifactId").asInt());
        assertTrue(ov.path("artifacts").get(0).path("unlocked").asBoolean());
        assertFalse(ov.path("artifacts").get(1).path("unlocked").asBoolean());

        // 2. Unlock #2 -> equip #2 -> level-up (auto to Lv.4+ so maxSkillLv>=2) -> skill-up -> refine -> seal -> recast
        mockMvc.perform(post("/api/original/artifacts/2/unlock").session(session).with(csrf()))
                .andExpect(status().is4xxClientError()); // chưa xong nhiệm vụ mở khóa
        var profile = playerRepo.findById(playerId).orElseThrow();
        profile.setPlayerLevel(Math.max(10, profile.getPlayerLevel()));
        profile.setHighestClearedStage(16);
        playerRepo.save(profile);
        missionService.recordProgress(playerId, com.academy.arena.service.OriginalMissionService.TYPE_ARENA_BATTLE, 3);
        missionService.recordProgress(playerId, com.academy.arena.service.OriginalMissionService.TYPE_RISKS, 1);
        JsonNode unlocked = postJson(session, "/api/original/artifacts/2/unlock", null);
        assertTrue(unlocked.path("overview").path("artifacts").get(1).path("unlocked").asBoolean());

        JsonNode equipped = postJson(session, "/api/original/artifacts/2/equip", null);
        assertEquals(2, equipped.path("overview").path("equippedArtifactId").asInt());

        // Level up 4 times with oneKey=true (reaches Lv.5 -> maxSkillLv >= 2)
        for (int i = 0; i < 4; i++) {
            postJson(session, "/api/original/artifacts/2/level-up?oneKey=true", null);
        }
        JsonNode afterLv = getJson(session, "/api/original/artifacts");
        assertTrue(afterLv.path("artifacts").get(1).path("lv").asInt() >= 4);

        JsonNode skUp = postJson(session, "/api/original/artifacts/2/skill-up", null);
        assertTrue(skUp.path("overview").path("artifacts").get(1).path("skillLv").asInt() >= 2);

        JsonNode refUp = postJson(session, "/api/original/artifacts/2/refine", null);
        assertTrue(refUp.path("overview").path("artifacts").get(1).path("refineLv").asInt() >= 1);

        JsonNode sealUp = postJson(session, "/api/original/artifacts/2/seal?count=2", null);
        assertEquals(2, sealUp.path("overview").path("artifacts").get(1).path("sealCount").asInt());
        long sealOwnedAfterUse = sealUp.path("overview").path("artifacts").get(1).path("holySealOwned").asLong();

        JsonNode recast = postJson(session, "/api/original/artifacts/2/recast", null);
        assertEquals(1, recast.path("overview").path("artifacts").get(1).path("lv").asInt());
        assertEquals(1, recast.path("overview").path("artifacts").get(1).path("skillLv").asInt());
        assertEquals(0, recast.path("overview").path("artifacts").get(1).path("refineLv").asInt());
        assertEquals(0, recast.path("overview").path("artifacts").get(1).path("sealCount").asInt());
        assertTrue(recast.path("overview").path("artifacts").get(1).path("holySealOwned").asLong() >= sealOwnedAfterUse + 2L,
                "Đúc lại hoàn trả 100% Đá Thần Ấn đã khảm");
    }

    @Test
    void arenaFreeAttemptsCanonicalDefenseAndChallengeWork() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        JsonNode col = getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");
        long inst0 = -1;
        for (JsonNode entry : col.path("heroes")) {
            for (JsonNode inst : entry.path("instances")) {
                long cand = inst.path("instanceId").asLong();
                if (cand > 0) {
                    inst0 = cand;
                    break;
                }
            }
            if (inst0 > 0) break;
        }
        assertTrue(inst0 > 0, "Starter player must have an original hero instance");

        // Save canonical defense formation
        JsonNode defOv = putJson(session, "/api/arena/defense", Map.of(
                "slotHeroIds", List.of(inst0, 0, 0, 0, 0, 0, 0, 0, 0)
        ));
        assertEquals(inst0, defOv.path("defenseSlotHeroIds").get(0).asLong());

        // Free attempts available -> challenge succeeds
        int usedBefore = defOv.path("dailyAttemptsUsed").asInt();
        int limit = defOv.path("dailyAttemptsLimit").asInt();
        assertTrue(limit > usedBefore, "Starter player must have free daily arena attempts");

        JsonNode battle = postJson(session, "/api/arena/challenge/0", null);
        assertTrue(battle.path("report").path("events").size() > 0);
        JsonNode afterBattle = getJson(session, "/api/arena/overview");
        assertEquals(usedBefore + 1, afterBattle.path("dailyAttemptsUsed").asInt());
    }

    @Test
    void friendsGiftClaimSingleAndFriendlySparFlow() throws Exception {
        MockHttpSession sA = new MockHttpSession();
        MockHttpSession sB = new MockHttpSession();
        JsonNode stA = getJson(sA, "/api/state");
        getJson(sA, "/api/original-heroes/collection");
        getJson(sA, "/api/original-heroes/formation");
        JsonNode stB = getJson(sB, "/api/state");
        getJson(sB, "/api/original-heroes/collection");
        getJson(sB, "/api/original-heroes/formation");
        long idA = stA.path("profile").path("id").asLong();
        long idB = stB.path("profile").path("id").asLong();
        assertNotEquals(idA, idB);

        // A sends friend request to B -> B accepts
        postJson(sA, "/api/friends/" + idB + "/request", null);
        postJson(sB, "/api/friends/" + idA + "/accept", null);

        // B sends gift to A -> A claims gift specifically from B
        postJson(sB, "/api/friends/" + idA + "/gift", null);
        JsonNode claimRes = postJson(sA, "/api/friends/" + idB + "/gifts/claim", null);
        assertTrue(claimRes.path("giftsClaimedToday").asInt() >= 1);

        // A spars with B -> 0-cost battle report returned
        JsonNode sparReport = postJson(sA, "/api/friends/" + idB + "/spar", null);
        assertTrue(sparReport.path("events").size() > 0, "Friendly spar must simulate a real battle");
        assertTrue(sparReport.path("stageTitle").asText().contains("So tài"));
    }

    @Test
    void guildNoticeRenameAndTechResetFlow() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        getJson(session, "/api/original-heroes/collection");
        getJson(session, "/api/original-heroes/formation");

        String gName = "Bang" + UUID.randomUUID().toString().replace("-", "").substring(0, 6);
        String gName2 = "B2" + UUID.randomUUID().toString().replace("-", "").substring(0, 6);

        // 1. Create guild
        JsonNode created = postJson(session, "/api/guild/create", Map.of(
                "name", gName,
                "bannerIcon", "⚔️",
                "notice", "Thông báo ban đầu"
        ));
        assertTrue(created.path("inGuild").asBoolean());
        assertEquals("Hội Trưởng", created.path("memberStatus").path("roleTitle").asText());

        // 2. Update guild notice
        JsonNode noticed = putJson(session, "/api/guild/notice", Map.of("notice", "Họp Bang 20h mỗi tối!"));
        assertEquals("Họp Bang 20h mỗi tối!", noticed.path("currentGuild").path("notice").asText());

        // 3. Rename guild (200 KC)
        JsonNode renamed = putJson(session, "/api/guild/rename", Map.of("name", gName2));
        assertEquals(gName2, renamed.path("currentGuild").path("name").asText());

        // 4. Check-in + Donate + Boss battle
        postJson(session, "/api/guild/check-in", null);
        postJson(session, "/api/guild/donate?type=GOLD", null);
        JsonNode bossRes = postJson(session, "/api/guild/boss/battle", null);
        assertTrue(bossRes.path("damageDealt").asLong() > 0);

        // 5. Upgrade Guild Tech (DPS) -> Reset Guild Tech refunds 100% coins
        JsonNode beforeTech = getJson(session, "/api/guild/overview");
        long coinsBefore = beforeTech.path("guildCoins").asLong();
        JsonNode afterUp = postJson(session, "/api/guild/tech/DPS/upgrade", null);
        long coinsAfterUp = afterUp.path("guildCoins").asLong();
        assertTrue(coinsAfterUp < coinsBefore, "Upgrading guild tech must spend guild coins");

        JsonNode afterReset = postJson(session, "/api/guild/tech/reset", null);
        assertEquals(coinsBefore, afterReset.path("guildCoins").asLong(), "Resetting guild tech must refund 100% spent guild coins");
        for (JsonNode t : afterReset.path("techs")) {
            assertEquals(0, t.path("level").asInt(), "All guild techs must reset to Lv.0");
        }
    }
}
