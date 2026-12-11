package com.academy.arena.dto;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;

public record SummonPullDto(
        String templateCode,
        String name,
        String title,
        Faction faction,
        String factionName,
        String factionColor,
        HeroRole role,
        Rarity rarity,
        String rarityColor,
        boolean newHero,
        int shardsGained,
        String assetKey,
        String primaryColor,
        String accentColor
) {
}
