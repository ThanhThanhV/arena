package com.academy.arena.dto;

import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;

public record BattleUnitSnapshotDto(
        String unitId,
        boolean playerSide,
        int slotIndex,
        String templateCode,
        String name,
        Faction faction,
        String factionColor,
        HeroRole role,
        Rarity rarity,
        int level,
        boolean boss,
        int maxHp,
        int currentHp,
        int atk,
        int def,
        int spd,
        int rage,
        int shield,
        String assetKey,
        String primaryColor,
        String accentColor
) {
}
