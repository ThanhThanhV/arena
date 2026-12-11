package com.academy.arena.dto;

public record GuildCreateRequest(
        String name,
        String bannerIcon,
        String notice
) {
}
