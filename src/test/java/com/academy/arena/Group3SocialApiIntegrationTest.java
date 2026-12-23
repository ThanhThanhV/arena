package com.academy.arena;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.academy.arena.domain.entity.ChatMessage;
import com.academy.arena.repository.ChatMessageRepository;

import java.util.ArrayList;
import java.util.List;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalDuelDiskState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalSupportState;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Nhóm 3: kết bạn, quà tình bạn → Điểm Tình Bạn, chat Thế giới, thẻ người chơi khác. */
@SpringBootTest
@AutoConfigureMockMvc
class Group3SocialApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private com.academy.arena.repository.OriginalHeroInstanceRepository heroRepo;
    @Autowired
    private com.academy.arena.repository.FormationSlotRepository slotRepo;
    @Autowired
    private com.academy.arena.repository.OriginalSupportStateRepository supportRepo;
    @Autowired
    private com.academy.arena.repository.OriginalDuelDiskStateRepository duelRepo;
    @Autowired
    private com.academy.arena.domain.catalog.OriginalDuelDiskCatalog duelCatalog;
    @Autowired
    private com.academy.arena.service.OriginalRewardService rewardService;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private ChatMessageRepository chatMessageRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post(url).session(s).with(csrf())).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void friendRequestAcceptGiftAndClaim() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        long idA = getJson(a, "/api/state").get("profile").get("id").asLong();
        long idB = getJson(b, "/api/state").get("profile").get("id").asLong();
        assertNotEquals(idA, idB);

        mockMvc.perform(post("/api/friends/" + idA + "/request").session(a).with(csrf())).andExpect(status().isBadRequest());

        JsonNode afterReq = postJson(a, "/api/friends/" + idB + "/request");
        assertEquals(1, afterReq.get("outgoing").size());
        mockMvc.perform(post("/api/friends/" + idB + "/request").session(a).with(csrf())).andExpect(status().isConflict());

        JsonNode search = getJson(b, "/api/friends/search?q=" + idA);
        assertEquals("INCOMING", search.get("results").get(0).get("relation").asText());

        JsonNode bView = getJson(b, "/api/friends");
        assertEquals(1, bView.get("incoming").size());
        JsonNode accepted = postJson(b, "/api/friends/" + idA + "/accept");
        assertEquals(1, accepted.get("friends").size());
        assertEquals(1, getJson(a, "/api/friends").get("friends").size());

        JsonNode gifted = postJson(a, "/api/friends/" + idB + "/gift");
        assertTrue(gifted.get("friends").get(0).get("giftSentToday").asBoolean());
        mockMvc.perform(post("/api/friends/" + idB + "/gift").session(a).with(csrf())).andExpect(status().isConflict());

        JsonNode bBefore = getJson(b, "/api/friends");
        assertEquals(1, bBefore.get("giftsWaiting").asInt());
        int points = bBefore.get("friendshipPoints").asInt();
        JsonNode claimed = postJson(b, "/api/friends/gifts/claim");
        assertEquals(points + claimed.get("giftPointsEach").asInt(), claimed.get("friendshipPoints").asInt());
        assertEquals(0, claimed.get("giftsWaiting").asInt());
        mockMvc.perform(post("/api/friends/gifts/claim").session(b).with(csrf())).andExpect(status().isConflict());

        JsonNode card = getJson(a, "/api/profile-card/player/" + idB);
        assertEquals(idB, card.get("id").asLong());

        JsonNode removed = postJson(a, "/api/friends/" + idB + "/remove");
        assertEquals(0, removed.get("friends").size());
        assertEquals(0, getJson(b, "/api/friends").get("friends").size());
    }


    @Test
    void worldChatPollingDrainsBacklogWithoutSkippingMessages() throws Exception {
        MockHttpSession session = new MockHttpSession();
        JsonNode state = getJson(session, "/api/state");
        long playerId = state.get("profile").get("id").asLong();
        ChatMessage seed = chatMessageRepo.save(new ChatMessage(
                "WORLD", null, playerId, "Backlog Tester", 1, null, "backlog-seed"));
        long cursor = seed.getId();

        List<Long> insertedIds = new ArrayList<>();
        for (int i = 0; i < 55; i++) {
            ChatMessage saved = chatMessageRepo.save(new ChatMessage(
                    "WORLD", null, playerId, "Backlog Tester", 1, null, "backlog-" + i));
            insertedIds.add(saved.getId());
        }

        JsonNode firstPage = getJson(session, "/api/chat?channel=WORLD&afterId=" + cursor);
        assertEquals(50, firstPage.get("messages").size());
        assertEquals(insertedIds.get(0), firstPage.get("messages").get(0).get("id").asLong());
        assertEquals(insertedIds.get(49), firstPage.get("messages").get(49).get("id").asLong());

        long nextCursor = firstPage.get("messages").get(49).get("id").asLong();
        JsonNode secondPage = getJson(session, "/api/chat?channel=WORLD&afterId=" + nextCursor);
        assertEquals(5, secondPage.get("messages").size());
        assertEquals(insertedIds.get(50), secondPage.get("messages").get(0).get("id").asLong());
        assertEquals(insertedIds.get(54), secondPage.get("messages").get(4).get("id").asLong());
    }

    @Test
    void arenaShowsRealPlayersDefenseTeams() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        getJson(a, "/api/state");
        getJson(a, "/api/original-heroes/collection");
        getJson(a, "/api/original-heroes/formation");
        getJson(b, "/api/state");
        getJson(b, "/api/original-heroes/collection");
        getJson(b, "/api/original-heroes/formation");
        getJson(b, "/api/arena/overview");
        JsonNode ov = getJson(a, "/api/arena/overview");
        assertFalse(ov.get("opponents").get(0).get("realPlayer").asBoolean(), "Ô 0 luôn là NPC");
        JsonNode real = ov.get("opponents").get(1);
        assertTrue(real.get("realPlayer").asBoolean(), "Ô 1 là đội thủ của người chơi thật");
        assertTrue(real.get("playerId").asLong() > 0);
        JsonNode fight = postJson(a, "/api/arena/challenge/1");
        assertEquals(real.get("name").asText(), fight.get("opponentName").asText());
    }

    @Test
    void worldChatSendFilterAndCooldown() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        getJson(a, "/api/state");
        getJson(b, "/api/state");

        JsonNode sent = objectMapper.readTree(mockMvc.perform(post("/api/chat").session(a).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"channel\":\"WORLD\",\"content\":\"Xin chào  vcl mọi người\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        JsonNode last = sent.get("messages").get(sent.get("messages").size() - 1);
        assertTrue(last.get("mine").asBoolean());
        assertEquals("Xin chào *** mọi người", last.get("content").asText());

        mockMvc.perform(post("/api/chat").session(a).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"channel\":\"WORLD\",\"content\":\"lần hai\"}")).andExpect(status().isConflict());
        mockMvc.perform(post("/api/chat").session(b).with(csrf()).contentType(MediaType.APPLICATION_JSON)
                .content("{\"channel\":\"WORLD\",\"content\":\"   \"}")).andExpect(status().isBadRequest());

        long lastId = last.get("id").asLong();
        JsonNode feedB = getJson(b, "/api/chat?channel=WORLD&afterId=" + (lastId - 1));
        assertEquals(1, feedB.get("messages").size());
        assertFalse(feedB.get("messages").get(0).get("mine").asBoolean());
        assertEquals(0, getJson(b, "/api/chat?channel=WORLD&afterId=" + lastId).get("messages").size());

        JsonNode guild = getJson(b, "/api/chat?channel=GUILD");
        assertFalse(guild.get("guildAvailable").asBoolean());
        assertFalse(getJson(b, "/api/guild/members").get("inGuild").asBoolean());
    }

    /** So Tài phải lấy đủ Tiếp Ứng, Duel Disk, Chiến Xa và Viện Quân mà đối thủ đã trang bị. */
    @Test
    void sparUsesTheOpponentsSupportDuelDiskAndReinforcement() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        getJson(a, "/api/state");
        long idB = getJson(b, "/api/state").get("profile").get("id").asLong();
        getJson(a, "/api/original-heroes/collection");
        getJson(b, "/api/original-heroes/collection");
        getJson(b, "/api/original/support");
        getJson(b, "/api/original/duel-disk");

        OriginalHeroInstance main = heroRepo.findByPlayerIdOrderByIdAsc(idB).stream().findFirst().orElseGet(() -> newHero(idB, 12516L));
        OriginalHeroInstance relief = newHero(idB, main.getOriginalHeroId() == 11512L ? 12516L : 11512L);
        slotRepo.deleteAll(slotRepo.findByPlayerIdOrderBySlotIndexAsc(idB));
        FormationSlot slot = new FormationSlot();
        slot.setPlayerId(idB);
        slot.setSlotIndex(2);
        slot.setOriginalHeroInstanceId(main.getId());
        slotRepo.save(slot);

        OriginalSupportState support = supportRepo.findByPlayerId(idB).orElseThrow();
        support.setHeartensJson("{\"103\":{\"lv\":1,\"exp\":0,\"sealCount\":0,\"skillLv\":1,\"refineLv\":0}}");
        support.setDeployedHeartenId(103);
        support.setReliefOriginalHeroInstanceId(relief.getId());
        supportRepo.save(support);

        rewardService.addStack(idB, duelCatalog.card(1110).itemId(), 1L);
        OriginalDuelDiskState disk = duelRepo.findByPlayerId(idB).orElseThrow();
        disk.setSlotsJson("[1110,0,0,0]");
        duelRepo.save(disk);

        JsonNode report = postJson(a, "/api/friends/" + idB + "/spar");
        assertEquals(103, report.path("enemyLoadout").path("supportId").asInt());
        assertEquals(1110, report.path("enemyLoadout").path("duelSlots").path(0).path("cardId").asInt());
        assertEquals("E_RELIEF", report.path("enemyReinforcement").path("unitId").asText());
        assertFalse(report.path("enemyVehicle").isMissingNode() || report.path("enemyVehicle").isNull());
        boolean enemyDuel = false;
        for (JsonNode e : report.path("events")) {
            String actor = e.path("actorUnitId").asText("");
            enemyDuel |= actor.startsWith("DUEL_CARD:1110:") && actor.endsWith(":E");
        }
        assertTrue(enemyDuel, "Duel Disk của đối thủ phải thi triển từ hiệp 1");
    }

    private OriginalHeroInstance newHero(long playerId, long heroId) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(playerId);
        h.setOriginalHeroId(heroId);
        return heroRepo.save(h);
    }

    @Test
    void sparRecordsReplayAndSupportsShareToWorldChat() throws Exception {
        MockHttpSession a = new MockHttpSession();
        MockHttpSession b = new MockHttpSession();
        long idA = getJson(a, "/api/state").get("profile").get("id").asLong();
        long idB = getJson(b, "/api/state").get("profile").get("id").asLong();
        // Đảm bảo cả 2 đều có đội hình
        getJson(a, "/api/original-heroes/collection");
        getJson(a, "/api/original-heroes/formation");
        getJson(b, "/api/original-heroes/collection");
        getJson(b, "/api/original-heroes/formation");

        // Không được tự so tài với chính mình
        mockMvc.perform(post("/api/friends/" + idA + "/spar").session(a).with(csrf()))
                .andExpect(status().isBadRequest());

        // So tài thật giữa A và B
        JsonNode report = postJson(a, "/api/friends/" + idB + "/spar");
        assertEquals("SPAR", report.get("stageCode").asText());
        assertEquals("fightground_1", report.get("backgroundKey").asText());
        assertTrue(report.get("initialUnits").size() >= 2);

        // Trận So Tài phải xuất hiện ngay trong Xem Lại (tab SPAR + Ghi chép cá nhân)
        JsonNode sparFeed = getJson(a, "/api/original/videos?tab=SPAR");
        assertTrue(sparFeed.get("videos").size() >= 1);
        JsonNode first = sparFeed.get("videos").get(0);
        assertEquals("SPAR", first.get("category").asText());
        long videoId = first.get("id").asLong();

        // Chia sẻ video So Tài lên Kênh Thế Giới -> tạo tin nhắn [REPLAY:<videoId>]
        JsonNode shared = objectMapper.readTree(mockMvc.perform(post("/api/original/videos/" + videoId + "/share")
                        .session(a).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"channel\":\"WORLD\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
        assertTrue(shared.get("video").get("sharesCount").asInt() >= 1);

        JsonNode worldChat = getJson(b, "/api/chat?channel=WORLD");
        boolean foundReplayTag = false;
        for (JsonNode m : worldChat.get("messages")) {
            if (m.get("content").asText().contains("[REPLAY:" + videoId + "]")) {
                foundReplayTag = true;
                break;
            }
        }
        assertTrue(foundReplayTag, "Chia sẻ video phải đăng thẻ [REPLAY:<id>] lên Kênh Thế Giới");
    }
}
