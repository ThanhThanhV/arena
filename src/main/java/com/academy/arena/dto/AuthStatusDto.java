package com.academy.arena.dto;

public record AuthStatusDto(
        boolean authenticated,
        String username,
        String displayName,
        Long playerId,
        boolean guest
) {
}
