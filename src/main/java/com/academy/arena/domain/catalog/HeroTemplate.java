package com.academy.arena.domain.catalog;

import com.academy.arena.domain.enums.CombatPassiveType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;

public record HeroTemplate(
        String code,
        String name,
        String title,
        Faction faction,
        HeroRole role,
        Rarity rarity,
        int baseHp,
        int baseAtk,
        int baseDef,
        int baseSpd,
        double baseCritRate,
        String normalSkillName,
        SkillDefinition activeSkill1,
        SkillDefinition ultimateSkill,
        String passiveName,
        String passiveDesc,
        double passiveHpPct,
        double passiveAtkPct,
        double passiveDefPct,
        int passiveSpdFlat,
        double passiveCritFlat,
        CombatPassiveType combatPassiveType,
        String passive2Name,
        String passive2Desc,
        double passive2Value,
        String assetKey,
        String primaryColor,
        String accentColor
) {
}
