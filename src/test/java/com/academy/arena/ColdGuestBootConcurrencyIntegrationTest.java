package com.academy.arena;

import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

/**
 * Kiểm thử đồng thời khi một Guest mới tinh mở game và trình duyệt bắn đồng loạt
 * toàn bộ các API chấm đỏ / khởi tạo Thành Chính trên cùng 1 session:
 * - Không bao giờ phát sinh 409 Conflict (Duplicate entry trên original_shop_extras_states
 *   hay ObjectOptimisticLockingFailureException khi nâng cấp khóa PlayerProfile).
 * - Không nhân đôi tướng hướng dẫn tân thủ (12516).
 */
@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "spring.datasource.url=jdbc:h2:mem:cold_guest_boot_conc_test;DB_CLOSE_DELAY=-1;MODE=MySQL",
        "spring.jpa.hibernate.ddl-auto=create-drop",
        "academy.dev.player-level=120",
        "academy.dev.keep-resources=true",
        "academy.starter.test-mode=false"
})
class ColdGuestBootConcurrencyIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private OriginalHeroInstanceRepository originalHeroRepo;
    @Autowired private com.academy.arena.repository.WelfareStateRepository welfareRepo;

    private static final List<String> BOOT_ENDPOINTS = List.of(
            "/api/state",
            "/api/original-heroes/collection",
            "/api/original-heroes/collection",
            "/api/original-heroes/formation",
            "/api/profile-card",
            "/api/original/mail",
            "/api/original/missions",
            "/api/original/risks",
            "/api/original/signin",
            "/api/original/online",
            "/api/original/vip",
            "/api/original/bag",
            "/api/original/activity",
            "/api/friends",
            "/api/ranks",
            "/api/original/arena",
            "/api/original/guild",
            "/api/original/videos?tab=ALL",
            "/api/resonance",
            "/api/guide"
    );

    @Test
    void parallelColdGuestBootReturnsZero409AndZero500() throws Exception {
        MockHttpSession session = new MockHttpSession();

        // Đợt 1: bắn đồng thời ngay cả khi session chưa có GUEST_PLAYER_ID_ATTR
        runParallelBurst(session, BOOT_ENDPOINTS);

        Long guestId = (Long) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR);
        assertNotNull(guestId, "Phải gán được GUEST_PLAYER_ID_ATTR cho session");
        assertEquals(1, originalHeroRepo.findByPlayerIdOrderByIdAsc(guestId).size(),
                "Chỉ được cấp đúng 1 tướng tân thủ hướng dẫn dù gọi collection song song");

        // Đợt 2: bắn lại toàn bộ song song lần 2 (mô phỏng F5 / nhiều tab cùng session)
        runParallelBurst(session, BOOT_ENDPOINTS);
    }

    /** Xem thẻ cá nhân là thao tác đọc: không được tạo dòng phúc lợi (từng khóa hồ sơ giữa chừng và ra 409). */
    @Test
    void profileCardDoesNotCreateWelfareState() throws Exception {
        MockHttpSession session = new MockHttpSession();
        MvcResult res = mockMvc.perform(get("/api/profile-card").session(session)).andReturn();
        assertEquals(200, res.getResponse().getStatus());
        Long guestId = (Long) session.getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR);
        assertTrue(welfareRepo.findByPlayerId(guestId).isEmpty());
    }

    private void runParallelBurst(MockHttpSession session, List<String> endpoints) throws Exception {
        int n = endpoints.size();
        ExecutorService pool = Executors.newFixedThreadPool(n);
        CountDownLatch ready = new CountDownLatch(n);
        CountDownLatch start = new CountDownLatch(1);
        List<Future<String>> futures = new ArrayList<>(n);

        for (String path : endpoints) {
            futures.add(pool.submit(() -> {
                ready.countDown();
                assertTrue(start.await(10, TimeUnit.SECONDS));
                MvcResult res = mockMvc.perform(get(path).session(session)).andReturn();
                int status = res.getResponse().getStatus();
                if (status != 200) {
                    return path + " -> HTTP " + status + " body=" + res.getResponse().getContentAsString();
                }
                return null;
            }));
        }

        assertTrue(ready.await(10, TimeUnit.SECONDS));
        start.countDown();

        List<String> failures = new ArrayList<>();
        for (Future<String> f : futures) {
            String err = f.get(30, TimeUnit.SECONDS);
            if (err != null) failures.add(err);
        }
        pool.shutdownNow();

        assertTrue(failures.isEmpty(), "Có lỗi HTTP khi boot song song:\n" + String.join("\n", failures));
    }
}
