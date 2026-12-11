package com.academy.arena.dto;

public record InventoryOpenResultDto(
        String message,
        long goldGained,
        long expGained,
        int shardsGained,
        String targetHeroName,
        EquipmentDto droppedEquipment
) {
}
