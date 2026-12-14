package com.academy.arena.dto;

import com.academy.arena.domain.enums.FormationPattern;

public record PlayerProfileDto(
        Long id,
        String username,
        int playerLevel,
        long gold,
        long heroExp,
        long breakthroughStones,
        long gems,
        int summonTickets,
        int highestClearedStage,
        FormationPattern formationPattern,
        int pityCounter,
        int quickBattleUsedToday,
        int quickBattleMaxDaily,
        long soulCoins,
        long talentEssence,
        long sigilShards,
        String equippedArtifactCode,
        int vipLevel,
        long vipExp,
        int maxHeroSlots
) {
}
