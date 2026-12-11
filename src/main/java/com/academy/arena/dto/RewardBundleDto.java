package com.academy.arena.dto;

public record RewardBundleDto(
        long gold,
        long heroExp,
        long breakthroughStones,
        long gems,
        int summonTickets,
        boolean firstClear,
        EquipmentDto droppedEquipment
) {
}
