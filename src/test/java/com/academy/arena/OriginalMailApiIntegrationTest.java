package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalMailCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalMailMessageRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalMailService;
import com.academy.arena.service.OriginalRewardService;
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

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** C3 — Kiểm thử tích hợp Hộp Thư gốc (mail_pb / TAB_Mail / OriginalRewardService). */
@SpringBootTest
@AutoConfigureMockMvc
class OriginalMailApiIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalMailCatalog mailCatalog;
    @Autowired private OriginalHeroCatalog heroCatalog;
    @Autowired private OriginalMailService mailService;
    @Autowired private OriginalMailMessageRepository mailRepo;
    @Autowired private GuestCleanupService guestCleanupService;
    @Autowired private PlayerProfileRepository playerRepo;

    private JsonNode getJson(MockHttpSession s, String url) throws Exception {
        return objectMapper.readTree(mockMvc.perform(get(url).session(s)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    private JsonNode postJson(MockHttpSession s, String url, String body) throws Exception {
        var req = post(url).session(s).with(csrf()).contentType(MediaType.APPLICATION_JSON);
        if (body != null) req.content(body);
        return objectMapper.readTree(mockMvc.perform(req).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString());
    }

    @Test
    void catalogMatchesOriginalApkTabMail() {
        assertEquals(114, mailCatalog.size());
        assertEquals(40, mailCatalog.maxMailCount());
        assertEquals(30, mailCatalog.expireDays());

        assertEquals("Gia nhập Guild", mailCatalog.resolveTitle(1, null));
        assertEquals("Hệ thống", mailCatalog.resolveSender(1, null));
        assertTrue(mailCatalog.resolveContent(1, "Bá Vương", heroCatalog).contains("Bá Vương"));

        // TAB_Mail[17] có u_Excel=['TAB_Hero', ''] → tra tên tướng gốc theo ID
        String content17 = mailCatalog.resolveContent(17, "12516=Học Viên B", heroCatalog);
        assertTrue(content17.contains("Học Viên B"));
        assertFalse(content17.contains("12516"), "ID tướng phải được đổi thành tên tướng gốc từ TAB_Hero");
    }

    @Test
    void mailLifecycleReadClaimAllDeleteAndCap() throws Exception {
        MockHttpSession session = new MockHttpSession();
        getJson(session, "/api/state");
        long playerId = ((Number) session.getAttribute("ACADEMY_GUEST_PLAYER_ID")).longValue();
        PlayerProfile before = playerRepo.findById(playerId).orElseThrow();
        long gemsBefore = before.getGems();
        long goldBefore = before.getGold();
        int ticketsBefore = before.getSummonTickets();

        // 1. Load hộp thư: cấp 3 thư khởi đầu 1 lần
        JsonNode box = getJson(session, "/api/original/mail");
        assertEquals(3, box.path("count").asInt());
        assertEquals(40, box.path("maxCount").asInt());
        assertEquals(30, box.path("expireDays").asInt());
        assertEquals(3, box.path("unreadCount").asInt());
        assertEquals(2, box.path("unclaimedCount").asInt());

        long welcomeId = -1;
        long mcmId = -1;
        long noticeId = -1;
        for (JsonNode m : box.path("mails")) {
            int cfg = m.path("configId").asInt();
            if (cfg == 9999) welcomeId = m.path("id").asLong();
            else if (cfg == 28) mcmId = m.path("id").asLong();
            else if (cfg == 0) noticeId = m.path("id").asLong();
        }
        assertTrue(welcomeId > 0 && mcmId > 0 && noticeId > 0);

        // 2. Xóa thư còn thưởng chưa nhận phải bị từ chối (TAB_Describe[849] → 409 Conflict)
        String errBody = mockMvc.perform(post("/api/original/mail/delete")
                        .session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"mailIds\":[" + welcomeId + "]}"))
                .andExpect(status().isConflict())
                .andReturn().getResponse().getContentAsString();
        assertTrue(errBody.contains("Còn thưởng chưa nhận"));

        // 3. Đọc + nhận thư 9999 (300 KC, 50.000 Vàng, 2 Vé Cao Cấp)
        JsonNode readRes = postJson(session, "/api/original/mail/" + welcomeId + "/read", null);
        assertEquals(3, readRes.path("award").size());
        assertEquals(1, readRes.path("mailbox").path("unclaimedCount").asInt());
        PlayerProfile afterWelcome = playerRepo.findById(playerId).orElseThrow();
        assertEquals(gemsBefore + 300, afterWelcome.getGems());
        assertEquals(goldBefore + 50_000, afterWelcome.getGold());
        assertEquals(ticketsBefore + 2, afterWelcome.getSummonTickets());

        // 4. Đọc thư chữ thuần (configId=0) rồi xóa 1 thư đó
        JsonNode noticeRes = postJson(session, "/api/original/mail/" + noticeId + "/read", null);
        assertEquals(0, noticeRes.path("award").size());
        JsonNode delOne = postJson(session, "/api/original/mail/delete", "{\"mailIds\":[" + noticeId + "]}");
        assertEquals("Xóa thành công", delOne.path("message").asText());
        assertEquals(2, delOne.path("mailbox").path("count").asInt());

        // 5. Nhận hết các đính kèm còn lại (thư 28: 200 Đá Tiến Bậc + 50.000 EXP Anh Hùng)
        long stonesBefore = afterWelcome.getBreakthroughStones();
        long heroExpBefore = afterWelcome.getHeroExp();
        JsonNode claimAll = postJson(session, "/api/original/mail/claim-all", null);
        assertEquals(2, claimAll.path("award").size());
        assertEquals(0, claimAll.path("mailbox").path("unreadCount").asInt());
        assertEquals(0, claimAll.path("mailbox").path("unclaimedCount").asInt());
        PlayerProfile afterAll = playerRepo.findById(playerId).orElseThrow();
        assertEquals(stonesBefore + 200, afterAll.getBreakthroughStones());
        assertEquals(heroExpBefore + 50_000, afterAll.getHeroExp());

        // Gọi nhận hết lần 2 → TAB_Describe[1099]
        JsonNode claimAllAgain = postJson(session, "/api/original/mail/claim-all", null);
        assertEquals("Không có đính kèm để nhận", claimAllAgain.path("message").asText());
        assertEquals(0, claimAllAgain.path("award").size());

        // 6. Xóa tất cả thư đã đọc → hộp thư trống và KHÔNG tự sinh lại thư khởi đầu
        JsonNode delRead = postJson(session, "/api/original/mail/delete", "{}");
        assertEquals(0, delRead.path("mailbox").path("count").asInt());
        JsonNode reload = getJson(session, "/api/original/mail");
        assertEquals(0, reload.path("count").asInt());

        // 7. Gửi vượt quá giới hạn 40 thư (TAB_GlobleValue[60]) → luôn giữ tối đa 40 thư
        for (int i = 1; i <= 43; i++) {
            mailService.sendSystemMail(playerId, 1, List.of("Guild #" + i),
                    List.of(new ItemStack(OriginalRewardService.GOLD, 100)));
        }
        JsonNode capped = getJson(session, "/api/original/mail");
        assertEquals(40, capped.path("count").asInt());
        assertTrue(capped.path("mails").get(0).path("content").asText().contains("Guild #"));

        // 8. F05 I12/I10: API dùng chung sendSystemMail(playerId, mailId, items) & GuestCleanupService xóa sạch thư
        var sent = mailService.sendSystemMail(playerId, 9999,
                List.of(new ItemStack(OriginalRewardService.DIAMOND, 123)));
        assertNotNull(sent.getId());
        assertEquals(9999, sent.getConfigId());
        assertTrue(guestCleanupService.purgeOrphanGuest(playerId));
        assertTrue(mailRepo.findByPlayerIdAndDeletedFalseOrderByCreatedAtDescIdDesc(playerId).isEmpty(),
                "GuestCleanupService phải xóa sạch thư gốc của Guest.");
    }
}
