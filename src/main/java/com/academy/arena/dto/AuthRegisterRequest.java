package com.academy.arena.dto;

public record AuthRegisterRequest(
        String username,
        String password,
        String displayName,
        Boolean keepGuestProgress
) {
}
