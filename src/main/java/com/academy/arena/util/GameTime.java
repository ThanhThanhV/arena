package com.academy.arena.util;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;

/**
 * The game has one shared calendar timezone for daily/weekly resets.
 * Configure it with ACADEMY_GAME_TIME_ZONE; defaults to Vietnam time.
 */
public final class GameTime {

    private static final ZoneId ZONE = ZoneId.of(
            System.getenv().getOrDefault("ACADEMY_GAME_TIME_ZONE", "Asia/Ho_Chi_Minh"));
    private static final Clock CLOCK = Clock.system(ZONE);

    private GameTime() {
    }

    public static ZoneId zone() {
        return ZONE;
    }

    public static LocalDate today() {
        return LocalDate.now(CLOCK);
    }

    public static LocalDateTime nowDateTime() {
        return LocalDateTime.now(CLOCK);
    }

    // Clock overloads make boundary behavior deterministic in tests.
    public static LocalDate today(Clock clock) {
        return LocalDate.now(clock.withZone(ZONE));
    }

    public static LocalDateTime nowDateTime(Clock clock) {
        return LocalDateTime.now(clock.withZone(ZONE));
    }
}
