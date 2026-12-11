package com.academy.arena.dto;

public record ArtifactDto(
        String code,
        String name,
        String title,
        String description,
        String colorHex,
        boolean unlocked,
        boolean equipped,
        int level,
        int maxLevel,
        String passiveDesc,
        long unlockGems,
        long upgradeGoldCost,
        long upgradeStoneCost
) {
}
