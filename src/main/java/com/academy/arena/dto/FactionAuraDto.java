package com.academy.arena.dto;

public record FactionAuraDto(
        String name,
        String description,
        double atkBonusPct,
        double hpBonusPct,
        double spdBonusPct
) {
}
