package com.academy.arena.dto;

import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;

import java.util.List;

public record HeroDto(
        Long id,
        String templateCode,
        String name,
        String title,
        Faction faction,
        String factionName,
        String factionColor,
        HeroRole role,
        String roleName,
        String roleIcon,
        Rarity rarity,
        String rarityColor,
        int level,
        int tier,
        int maxLevelForTier,
        int stars,
        int shards,
        HeroStatsDto stats,
        String normalSkillName,
        SkillDefinition activeSkill1,
        SkillDefinition ultimateSkill,
        String passiveName,
        String passiveDesc,
        boolean passiveUnlocked,
        String passive2Name,
        String passive2Desc,
        boolean passive2Unlocked,
        long nextLevelGoldCost,
        long nextLevelExpCost,
        long breakthroughGoldCost,
        long breakthroughStoneCost,
        boolean canLevelUp,
        boolean canBreakthrough,
        String assetKey,
        String primaryColor,
        String accentColor,
        List<EquipmentDto> equippedItems,
        List<EquipmentSetBonusDto> activeSetBonuses,
        long starUpGoldCost,
        int starUpShardCost,
        boolean canStarUpByShards,
        boolean deployedInFormation
) {
}
