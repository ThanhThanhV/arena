package com.academy.arena.dto;

/** hasGuest: phiên này đã có hồ sơ Khách, chơi tiếp được. */
public record AuthSessionDto(boolean authenticated, String username, boolean hasGuest) {
}
