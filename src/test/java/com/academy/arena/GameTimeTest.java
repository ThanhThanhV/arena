package com.academy.arena;

import com.academy.arena.util.GameTime;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;

import static org.junit.jupiter.api.Assertions.assertEquals;

class GameTimeTest {

    @Test
    void dailyDateUsesConfiguredGameZoneAtUtcMidnightBoundary() {
        Instant instant = Instant.parse("2026-01-01T17:30:00Z");
        Clock utcClock = Clock.fixed(instant, ZoneOffset.UTC);

        assertEquals(LocalDate.ofInstant(instant, GameTime.zone()), GameTime.today(utcClock));
        assertEquals(LocalDateTime.ofInstant(instant, GameTime.zone()), GameTime.nowDateTime(utcClock));
    }
}
