package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.ChatBlockRepository;
import com.academy.arena.repository.ChatMessageRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Chat riêng: gửi, chưa đọc, xóa một phía, điều kiện với người lạ; danh sách đen: ẩn tin, chặn kết bạn. */
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:private_chat_test;DB_CLOSE_DELAY=-1;MODE=MySQL")
@AutoConfigureMockMvc
class PrivateChatIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper mapper;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private ChatMessageRepository chatRepo;
    @Autowired private ChatBlockRepository blockRepo;
    @Autowired private JdbcTemplate jdbc;

    private final MockHttpSession a = new MockHttpSession();
    private final MockHttpSession b = new MockHttpSession();
    private long idA;
    private long idB;

    @BeforeEach
    void setUp() throws Exception {
        idA = json(a, get("/api/state")).path("profile").path("id").asLong();
        idB = json(b, get("/api/state")).path("profile").path("id").asLong();
        player(idA, 60, 200);
        player(idB, 60, 0);
    }

    private void player(long id, int level, int stage) {
        PlayerProfile p = playerRepo.findById(id).orElseThrow();
        p.setPlayerLevel(level);
        p.setHighestClearedStage(stage);
        playerRepo.save(p);
    }

    private JsonNode json(MockHttpSession who, MockHttpServletRequestBuilder req) throws Exception {
        return mapper.readTree(mockMvc.perform(req.session(who).with(csrf())).andExpect(status().isOk()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private String refused(MockHttpSession who, MockHttpServletRequestBuilder req) throws Exception {
        return mockMvc.perform(req.session(who).with(csrf())).andExpect(status().is4xxClientError()).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }

    private MockHttpServletRequestBuilder say(long to, String text) {
        return post("/api/chat/private/" + to).contentType(MediaType.APPLICATION_JSON).content("{\"channel\":\"PRIVATE\",\"content\":\"" + text + "\"}");
    }

    private void waitCooldown() { jdbc.update("UPDATE chat_messages SET created_at = DATEADD('SECOND', -60, created_at)"); }

    /** Số đỏ trên nút trò chuyện: chỉ đếm tin người khác gửi sau mốc đã đọc, bỏ người trong danh sách đen. */
    @Test
    void bubbleCountsOnlyNewMessagesFromOthers() throws Exception {
        JsonNode first = json(b, get("/api/chat/unread"));
        assertThat(first.path("world").asInt()).isZero();
        long mark = first.path("worldLatest").asLong();
        String unread = "/api/chat/unread?world=" + mark + "&guild=0";
        json(a, post("/api/chat").contentType(MediaType.APPLICATION_JSON).content("{\"channel\":\"WORLD\",\"content\":\"Tin moi " + mark + "\"}"));
        assertThat(json(a, get(unread)).path("world").asInt()).isZero();
        JsonNode after = json(b, get(unread));
        assertThat(after.path("world").asInt()).isEqualTo(1);
        assertThat(after.path("worldLatest").asLong()).isGreaterThan(mark);
        assertThat(json(b, get("/api/chat/unread?world=" + after.path("worldLatest").asLong())).path("world").asInt()).isZero();

        int before = after.path("privateUnread").asInt();
        waitCooldown();
        json(a, say(idB, "Tin rieng " + mark));
        assertThat(json(b, get(unread)).path("privateUnread").asInt()).isEqualTo(before + 1);
        json(b, get("/api/chat/private/" + idA));
        assertThat(json(b, get(unread)).path("privateUnread").asInt()).isZero();

        json(b, post("/api/chat/blocks/" + idA));
        assertThat(json(b, get(unread)).path("world").asInt()).isZero();
        json(b, delete("/api/chat/blocks/" + idA));
    }

    @Test
    void messagesReachOnlyTheTwoPlayers() throws Exception {
        assertThat(json(a, say(idB, "Chào bạn")).path("messages").get(0).path("mine").asBoolean()).isTrue();
        assertThat(refused(a, say(idB, "Tin hai"))).contains("quá nhanh");
        JsonNode inbox = json(b, get("/api/chat/private"));
        assertThat(inbox.path("unread").asInt()).isEqualTo(1);
        assertThat(inbox.path("peers").get(0).path("last").asText()).isEqualTo("Chào bạn");
        assertThat(json(b, get("/api/chat?channel=WORLD")).path("messages")).noneMatch(m -> m.path("content").asText().equals("Chào bạn"));
        assertThat(json(b, get("/api/chat/private/" + idA)).path("messages")).hasSize(1);
        assertThat(json(b, get("/api/chat/private")).path("unread").asInt()).isZero();
        assertThat(json(new MockHttpSession(), get("/api/chat/private")).path("peers")).isEmpty();

        json(b, delete("/api/chat/private/" + idA));
        assertThat(json(b, get("/api/chat/private")).path("peers")).isEmpty();
        assertThat(json(a, get("/api/chat/private/" + idB)).path("messages")).hasSize(1);
        chatRepo.deleteAll();
    }

    @Test
    void strangersNeedStageAndCloseLevelsButFriendsDoNot() throws Exception {
        assertThat(refused(b, say(idA, "xin chào"))).contains("131");
        player(idB, 100, 200);
        assertThat(refused(b, say(idA, "xin chào"))).contains("30 cấp");
        json(b, post("/api/friends/" + idA + "/request"));
        json(a, post("/api/friends/" + idB + "/accept"));
        json(b, say(idA, "xin chào"));
        chatRepo.deleteAll();
    }

    @Test
    void blockingHidesMessagesAndEndsFriendship() throws Exception {
        json(b, post("/api/chat").contentType(MediaType.APPLICATION_JSON).content("{\"channel\":\"WORLD\",\"content\":\"tin kênh chung\"}"));
        assertThat(json(a, post("/api/chat/blocks/" + idB))).hasSize(1);
        assertThat(json(a, get("/api/chat?channel=WORLD")).path("messages")).noneMatch(m -> m.path("content").asText().equals("tin kênh chung"));
        assertThat(json(a, get("/api/friends")).path("friends")).isEmpty();
        assertThat(refused(a, say(idB, "x"))).contains("danh sách đen");
        waitCooldown();
        player(idB, 60, 200);
        assertThat(refused(b, say(idA, "x"))).contains("Không gửi được");
        assertThat(refused(b, post("/api/friends/" + idA + "/request"))).contains("Không gửi được");
        assertThat(json(a, delete("/api/chat/blocks/" + idB))).isEmpty();
        json(b, say(idA, "x"));
        assertThat(blockRepo.count()).isZero();
        chatRepo.deleteAll();
    }
}
