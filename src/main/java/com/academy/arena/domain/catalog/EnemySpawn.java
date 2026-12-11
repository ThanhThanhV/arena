package com.academy.arena.domain.catalog;

public record EnemySpawn(
        int slotIndex,
        String templateCode,
        int level,
        int tier,
        boolean boss
) {
}
