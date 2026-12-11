package com.academy.arena.dto;

public record HeroStatsDto(
        int hp,
        int atk,
        int def,
        int spd,
        double critRate,
        int combatPower
) {
}
