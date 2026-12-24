package com.academy.arena;

import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.WelfareState;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.WelfareStateRepository;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * F06 — Phúc Lợi (điểm danh 30 ngày TAB_SigninReward, quà online, VIP 0..21, giftcode):
 * - I1: Phát quà điểm danh & 7 rương tích lũy (ngày 3/7/12/17/22/27/30) qua OriginalRewardService.
 * - I5: Đồng bộ WelfareState.loginDaysClaimed & +40 EXP VIP (QUY ƯỚC Q9) cho nhiệm vụ Type 81.
 * - I7: Chỉ cho điểm danh 1 lần/ngày theo GameTime.today() (lần 2 trả 409).
 * - Quà Online (TAB_HangupTime), Quà VIP gốc (TAB_VipPrivilege 0..21), Giftcode (TANTHU2026).
 */
@SpringBootTest
@AutoConfigureMockMvc
class F06WelfareSigninIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private ObjectMapper objectMapper;
    @Autowired private OriginalShopExtrasStateRepository shopExtrasRepo;
    @Autowired private WelfareStateRepository welfareRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalRewardService rewardService;

    @Test
    void signin30DaysCumulativeMilestonesOnlineVipAndGiftcode() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // 1. Mở tổng quan điểm danh 30 ngày gốc (TAB_SigninReward)
        String initBody = mockMvc.perform(get("/api/original/signin").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode init = objectMapper.readTree(initBody);
        assertEquals(0, init.path("daysClaimed").asInt());
        assertEquals(30, init.path("totalDays").asInt());
        assertTrue(init.path("canCheckInToday").asBoolean());
        assertEquals(30, init.path("days").size());
        assertEquals(7, init.path("sumMilestones").size());

        List<Integer> sumDays = new ArrayList<>();
        for (JsonNode m : init.path("sumMilestones")) {
            sumDays.add(m.path("day").asInt());
        }
        assertEquals(List.of(3, 7, 12, 17, 22, 27, 30), sumDays);

        long playerId = ((Number) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR)).longValue();
        long goldBefore = playerRepo.findById(playerId).orElseThrow().getGold();

        // 2. Điểm danh Ngày 1 -> thưởng 8001 (Vàng x10.000), +40 EXP VIP, loginDaysClaimed=1
        String claim1Body = mockMvc.perform(post("/api/original/signin/claim").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode claim1 = objectMapper.readTree(claim1Body);
        assertEquals(1, claim1.path("day").asInt());
        assertFalse(claim1.path("sumMilestone").asBoolean());
        assertEquals(40, claim1.path("vipExpGained").asLong());
        assertFalse(claim1.path("overview").path("canCheckInToday").asBoolean());
        assertEquals(1, claim1.path("overview").path("daysClaimed").asInt());

        PlayerProfile afterDay1 = playerRepo.findById(playerId).orElseThrow();
        assertEquals(goldBefore + 10_000L, afterDay1.getGold(), "Ngày 1 phải cộng 10.000 Vàng từ TAB_SigninReward");
        WelfareState ws1 = welfareRepo.findByPlayerId(playerId).orElseThrow();
        assertEquals(40L, ws1.getVipExp(), "Điểm danh cộng +40 EXP VIP (QUY ƯỚC Q9)");
        assertTrue(ws1.getLoginDaysClaimed() >= 1, "Đồng bộ loginDaysClaimed cho nhiệm vụ Type 81 (I5)");

        // 3. Điểm danh lần 2 trong cùng ngày -> bị chặn (I7, HTTP 409)
        mockMvc.perform(post("/api/original/signin/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // Chưa đủ 3 ngày không thể nhận rương tích lũy 3 ngày
        mockMvc.perform(post("/api/original/signin/sum/3/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 4. Giả lập sang ngày hôm sau cho Ngày 2 (8002 KC x100) & Ngày 3 (1008 x1)
        long gemsBeforeDay2 = playerRepo.findById(playerId).orElseThrow().getGems();
        OriginalShopExtrasState st = shopExtrasRepo.findByPlayerId(playerId).orElseThrow();
        st.setSigninLastDate(GameTime.today().minusDays(1));
        shopExtrasRepo.save(st);
        mockMvc.perform(post("/api/original/signin/claim").session(session).with(csrf()))
                .andExpect(status().isOk());
        assertEquals(gemsBeforeDay2 + 100L, playerRepo.findById(playerId).orElseThrow().getGems(),
                "Ngày 2 phải cộng 100 Kim Cương");

        st = shopExtrasRepo.findByPlayerId(playerId).orElseThrow();
        st.setSigninLastDate(GameTime.today().minusDays(1));
        shopExtrasRepo.save(st);
        String claim3Body = mockMvc.perform(post("/api/original/signin/claim").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode claim3 = objectMapper.readTree(claim3Body);
        assertEquals(3, claim3.path("day").asInt());
        assertTrue(claim3.path("overview").path("sumMilestones").get(0).path("claimable").asBoolean(),
                "Đủ 3 ngày thì rương tích lũy mốc 3 phải mở khóa");

        // 5. Nhận rương tích lũy 3 ngày (600207 x2, 101301 x5) qua OriginalRewardService (I1)
        long item600207Before = rewardService.stackCount(playerId, 600207);
        long item101301Before = rewardService.stackCount(playerId, 101301);
        String sum3Body = mockMvc.perform(post("/api/original/signin/sum/3/claim").session(session).with(csrf()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode sum3 = objectMapper.readTree(sum3Body);
        assertTrue(sum3.path("sumMilestone").asBoolean());
        assertEquals(3, sum3.path("day").asInt());
        assertEquals(item600207Before + 2, rewardService.stackCount(playerId, 600207));
        assertEquals(item101301Before + 5, rewardService.stackCount(playerId, 101301));

        // Nhận lại rương 3 ngày lần 2 -> 409
        mockMvc.perform(post("/api/original/signin/sum/3/claim").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 6. Quà Online (TAB_HangupTime)
        String onlineBody = mockMvc.perform(get("/api/original/online").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode online = objectMapper.readTree(onlineBody);
        assertTrue(online.path("milestones").size() >= 6, "TAB_HangupTime phải có đầy đủ mốc quà online");

        // 7. Quà VIP gốc (TAB_VipPrivilege 0..21) — cửa sổ hiển thị theo cấp hiện tại (tối thiểu VIP 0..10), maxVipLevel=21
        String vipBody = mockMvc.perform(get("/api/original/vip").session(session))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        JsonNode vip = objectMapper.readTree(vipBody);
        assertTrue(vip.path("tiers").size() >= 11, "Phải trả cửa sổ mốc VIP gốc (tối thiểu VIP 0..10)");
        assertEquals(21, vip.path("maxVipLevel").asInt(), "Mốc VIP tối đa theo TAB_VipPrivilege phải là 21");
        assertTrue(vip.path("vipExp").asLong() >= 120L, "3 ngày điểm danh phải tích lũy >= 120 EXP VIP");
        assertTrue(vip.path("vipLevel").asInt() >= 0);
        // Nhận gói quà miễn phí VIP 0 thành công, nhận lại lần 2 trả 409
        mockMvc.perform(post("/api/original/vip/claim/0").session(session).with(csrf()))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/original/vip/claim/0").session(session).with(csrf()))
                .andExpect(status().isConflict());

        // 8. Giftcode hợp lệ (TANTHU2026) -> đổi thành công 1 lần, lần 2 bị chặn
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"TANTHU2026\"}"))
                .andExpect(status().isOk());
        mockMvc.perform(post("/api/welfare/giftcode/redeem")
                        .session(session)
                        .with(csrf())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"code\":\"TANTHU2026\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void code999GrantsOneBillionOfEveryResourceOnce() throws Exception {
        MockHttpSession session = new MockHttpSession();
        String state = mockMvc.perform(get("/api/state").session(session)).andReturn().getResponse().getContentAsString();
        long pid = objectMapper.readTree(state).path("profile").path("id").asLong();
        long b = 1_000_000_000L;
        long gems = playerRepo.findById(pid).orElseThrow().getGems();
        java.util.Map<Integer, Long> before = rewardService.stackMap(pid);
        mockMvc.perform(post("/api/welfare/giftcode/redeem").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content("{\"code\":\"code999\"}"))
                .andExpect(status().isOk());
        var p = playerRepo.findById(pid).orElseThrow();
        assertEquals(gems + b, p.getGems());
        assertTrue(p.getSummonTickets() >= b && p.getFriendshipPoints() >= b && p.getHeroCards() >= b && p.getTalentEssence() >= b);
        java.util.Map<Integer, Long> after = rewardService.stackMap(pid);
        for (int id : new int[]{1054, 1134, 1058, 1060, 8003, 8007, 1611514, 10037, 1800110}) {
            assertEquals(before.getOrDefault(id, 0L) + b, after.get(id), "Thiếu vật phẩm #" + id);
        }
        // Rương, khung ảnh, EXP nhân vật không phải tài nguyên
        for (int id : new int[]{3001, 3037, 8004}) assertEquals(before.get(id), after.get(id), "Không được cộng #" + id);
        mockMvc.perform(post("/api/welfare/giftcode/redeem").session(session).with(csrf())
                        .contentType(MediaType.APPLICATION_JSON).content("{\"code\":\"CODE999\"}"))
                .andExpect(status().isConflict());
        String overview = mockMvc.perform(get("/api/welfare/overview").session(session)).andReturn().getResponse().getContentAsString();
        assertFalse(objectMapper.readTree(overview).path("sampleGiftcodes").toString().contains("CODE999"));
    }
}
