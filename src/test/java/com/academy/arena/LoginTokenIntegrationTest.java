package com.academy.arena;

import com.academy.arena.domain.entity.AccountLoginToken;
import com.academy.arena.repository.AccountLoginTokenRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import java.time.Instant;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Màn đăng nhập và ghi nhớ đăng nhập. */
@SpringBootTest
@AutoConfigureMockMvc
class LoginTokenIntegrationTest {

    private static int counter;

    @Autowired
    private MockMvc mockMvc;
    @Autowired
    private ObjectMapper objectMapper;
    @Autowired
    private PlayerProfileRepository players;
    @Autowired
    private AccountLoginTokenRepository tokens;

    @Test
    void askingForTheSessionDoesNotCreateAGuest() throws Exception {
        long before = players.count();
        mockMvc.perform(get("/api/auth/session").session(new MockHttpSession()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(false))
                .andExpect(jsonPath("$.hasGuest").value(false));
        assertEquals(before, players.count());

        MockHttpSession guest = new MockHttpSession();
        mockMvc.perform(get("/api/auth/me").session(guest)).andExpect(status().isOk());
        mockMvc.perform(get("/api/auth/session").session(guest)).andExpect(jsonPath("$.hasGuest").value(true));
    }

    @Test
    void rememberedDeviceLogsBackInAfterTheSessionIsGone() throws Exception {
        MockHttpSession session = new MockHttpSession();
        long playerId = register(session).get("playerId").asLong();
        String token = issueToken(session);
        assertFalse(tokens.findByTokenHash(token).isPresent(), "DB chỉ được giữ bản băm, không giữ mã gốc");

        MockHttpSession fresh = new MockHttpSession();
        tokenCall("/api/auth/token/login", token, fresh)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authenticated").value(true))
                .andExpect(jsonPath("$.playerId").value(playerId));
        mockMvc.perform(get("/api/auth/session").session(fresh)).andExpect(jsonPath("$.authenticated").value(true));
    }

    @Test
    void guestsCannotGetATokenAndUnknownTokensAreRejected() throws Exception {
        mockMvc.perform(post("/api/auth/token").session(new MockHttpSession()).with(csrf())).andExpect(status().isConflict());
        tokenCall("/api/auth/token/login", "khong-co-that", new MockHttpSession()).andExpect(status().isBadRequest());
        tokenCall("/api/auth/token/login", "", new MockHttpSession()).andExpect(status().isBadRequest());
    }

    @Test
    void revokedAndExpiredTokensStopWorking() throws Exception {
        MockHttpSession session = new MockHttpSession();
        register(session);
        String revoked = issueToken(session);
        String kept = issueToken(session);
        tokenCall("/api/auth/token/revoke", revoked, new MockHttpSession()).andExpect(status().isOk());
        tokenCall("/api/auth/token/login", revoked, new MockHttpSession()).andExpect(status().isBadRequest());
        tokenCall("/api/auth/token/login", kept, new MockHttpSession()).andExpect(status().isOk());

        AccountLoginToken newest = tokens.findAll().stream().max((a, b) -> Long.compare(a.getId(), b.getId())).orElseThrow();
        newest.renew(Instant.now(), Instant.now().minusSeconds(1));
        tokens.save(newest);
        tokenCall("/api/auth/token/login", kept, new MockHttpSession()).andExpect(status().isBadRequest());
    }

    @Test
    void changingThePasswordForgetsEveryDevice() throws Exception {
        MockHttpSession session = new MockHttpSession();
        register(session);
        String token = issueToken(session);
        mockMvc.perform(post("/api/auth/change-password").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("currentPassword", "secret123", "newPassword", "secret456"))))
                .andExpect(status().isOk());
        tokenCall("/api/auth/token/login", token, new MockHttpSession()).andExpect(status().isBadRequest());
    }

    @Test
    void onlyTheTenMostRecentDevicesAreRemembered() throws Exception {
        MockHttpSession session = new MockHttpSession();
        register(session);
        String oldest = issueToken(session);
        String last = oldest;
        for (int i = 0; i < 10; i++) {
            last = issueToken(session);
        }
        tokenCall("/api/auth/token/login", oldest, new MockHttpSession()).andExpect(status().isBadRequest());
        tokenCall("/api/auth/token/login", last, new MockHttpSession()).andExpect(status().isOk());
    }

    private JsonNode register(MockHttpSession session) throws Exception {
        String username = "nho_" + (System.nanoTime() % 1_000_000_000L) + "_" + (++counter);
        String body = mockMvc.perform(post("/api/auth/register").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(Map.of("username", username, "password", "secret123"))))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return objectMapper.readTree(body);
    }

    private String issueToken(MockHttpSession session) throws Exception {
        return objectMapper.readTree(mockMvc.perform(post("/api/auth/token").session(session).with(csrf()))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString()).get("token").asText();
    }

    private ResultActions tokenCall(String url, String token, MockHttpSession session) throws Exception {
        return mockMvc.perform(post(url).session(session).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(Map.of("token", token))));
    }
}
