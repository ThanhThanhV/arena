package com.academy.arena.dto;

public record AuthLoginRequest(
        String username,
        String password
) {
}
