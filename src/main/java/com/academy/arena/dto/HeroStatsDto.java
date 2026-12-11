package com.academy.arena.dto;

public record HeroStatsDto(
        long hp,
        long atk,
        long def,
        int spd,
        double critRate,
        long combatPower
) {
}
