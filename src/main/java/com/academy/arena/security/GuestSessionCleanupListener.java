package com.academy.arena.security;

import com.academy.arena.service.GuestCleanupService;
import com.academy.arena.service.PlayerBootstrapService;
import jakarta.servlet.http.HttpSessionEvent;
import jakarta.servlet.http.HttpSessionListener;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

@Component
public class GuestSessionCleanupListener implements HttpSessionListener {

    private static final Logger log = LoggerFactory.getLogger(GuestSessionCleanupListener.class);

    private final GuestCleanupService guestCleanupService;

    public GuestSessionCleanupListener(GuestCleanupService guestCleanupService) {
        this.guestCleanupService = guestCleanupService;
    }

    @Override
    public void sessionDestroyed(HttpSessionEvent se) {
        try {
            Object attr = se.getSession().getAttribute(PlayerBootstrapService.GUEST_PLAYER_ID_ATTR);
            if (attr instanceof Long guestId) {
                guestCleanupService.purgeOrphanGuest(guestId);
            }
        } catch (Exception ex) {
            log.warn("Không thể dọn dữ liệu Guest khi session kết thúc: {}", ex.getMessage());
        }
    }
}
