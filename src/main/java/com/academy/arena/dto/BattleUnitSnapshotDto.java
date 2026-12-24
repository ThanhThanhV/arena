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
        long maxHp,
        long currentHp,
        long combatPower,
        long atk,
        long def,
        int spd,
        int skill1Cd,
        int skill2Cd,
        long shield,
        String assetKey,
        String primaryColor,
        String accentColor,
        /** Mức cánh Bổ Hoàn lúc mở trận (TAB_AidProject.Round, 0 = không có). */
        int aidRound
) {
}
