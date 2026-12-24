package com.academy.arena.service;

import java.time.DayOfWeek;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.TemporalAdjusters;

/**
 * Tuần chơi của chế độ mở từ thứ Hai đến Chủ Nhật; mốc giờ dạng thứ × 100 + giờ như TAB_GlobleValue 10313, 10314.
 * Trước giờ mở của thứ Hai vẫn thuộc tuần cũ.
 */
public record ModeWeek(LocalDate monday, boolean running, long secondsLeft) {

    public static ModeWeek of(LocalDateTime now, int openAt, int closeAt) {
        LocalDate monday = now.toLocalDate().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        if (now.isBefore(at(monday, openAt))) monday = monday.minusWeeks(1);
        LocalDateTime close = at(monday, closeAt);
        boolean running = now.isBefore(close);
        return new ModeWeek(monday, running, Math.max(0, Duration.between(now, running ? close : at(monday.plusWeeks(1), openAt)).toSeconds()));
    }

    private static LocalDateTime at(LocalDate monday, int code) { return monday.plusDays(code / 100 - 1L).atTime(code % 100, 0); }

    public long day() { return monday.toEpochDay(); }

    /** Tuần gần nhất đã đóng, dùng để phát thưởng (kể cả phát bù). */
    public long closedDay() { return running ? monday.minusWeeks(1).toEpochDay() : day(); }
}
