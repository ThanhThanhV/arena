package com.academy.arena.dto;

public record HeroSigilSlotDto(
        int slotIndex,
        String slotLabel,
        int requiredStars,
        boolean unlocked,
        boolean equipped,
        SigilDto sigil
) {
}
