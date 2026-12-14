package com.academy.arena.dto;

import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;

public record HeroCodexEntryDto(
        String templateCode,
        String name,
        String title,
        Faction faction,
        String factionName,
        String factionColor,
        HeroRole role,
        String roleName,
        String roleIcon,
        // Loại sát thương theo bản gốc: "PHYSICAL" (Vật Công) / "MAGIC" (Pháp Công)
        String damageType,
        String damageTypeName,
        Rarity rarity,
        String rarityColor,
        int baseStars,
        HeroStatsDto baseStats,
        HeroStatsDto maxStats,
        String normalSkillName,
        SkillDefinition activeSkill1,
        SkillDefinition ultimateSkill,
        String passiveName,
        String passiveDesc,
        String passive2Name,
        String passive2Desc,
        String assetKey,
        String primaryColor,
        String accentColor,
        boolean owned,
        long rewardGems,
        boolean rewardClaimed,
        boolean canClaimReward
) {
}
