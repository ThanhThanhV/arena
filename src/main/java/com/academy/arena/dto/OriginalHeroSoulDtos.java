package com.academy.arena.dto;

import java.util.List;

/** DTO cho hệ thống Phụ Linh / Đúc Hồn (A13 — UIEquipSoul, TAB_ForgeOpen & TAB_ForgeLevel). */
public final class OriginalHeroSoulDtos {

    private OriginalHeroSoulDtos() { }

    public record CostEntryDto(
            int itemId,
            String name,
            long icon,
            long required,
            long owned
    ) { }

    public record AttrPairDto(int attributeId, int value) { }

    public record EquippedBriefDto(
            long instanceId,
            int configId,
            String name,
            int quality,
            int star,
            int icon,
            int enhanceLevel
    ) { }

    public record SkillPreviewRowDto(
            int level,
            int soulLevel,
            String name,
            String description,
            String icon
    ) { }

    public record SoulHoleDto(
            int position,
            int soulLevel,
            boolean opened,
            boolean maxed,
            EquippedBriefDto equipped,
            boolean equipmentMeetsOpen,
            boolean equipmentMeetsActive,
            boolean equipmentMeetsNext,
            int requiredRace,
            int requiredStars,
            int requiredCount,
            List<AttrPairDto> clearAttrs,
            int restitutionItemId,
            int restitutionCount,
            List<CostEntryDto> nextUpgradeCosts,
            int nextEffQuality,
            int nextEffStar,
            CostEntryDto recastCost,
            long skillGroupId,
            String skillName,
            String skillIcon,
            int baseSkillLevel,
            int effectiveSkillLevel,
            int maxSkillLevel,
            List<SkillPreviewRowDto> skillPreview
    ) { }

    public record FodderHeroDto(
            long instanceId,
            long originalHeroId,
            String name,
            int race,
            int stars,
            int level,
            String modelId,
            boolean locked,
            boolean deployed
    ) { }

    public record FodderDollDto(
            int itemId,
            String name,
            int race,
            int star,
            long icon,
            long owned
    ) { }

    public record SoulOverviewDto(
            long instanceId,
            long originalHeroId,
            String heroName,
            int heroRace,
            String modelId,
            int stars,
            boolean eligible,
            boolean resonating,
            List<Integer> soulHoles,
            List<SoulHoleDto> holes,
            List<FodderHeroDto> fodderHeroes,
            List<FodderDollDto> fodderDolls,
            String message
    ) { }

    public record OpenSoulRequest(
            int position,
            Long fodderHeroId,
            Integer fodderItemId
    ) { }

    public record PositionRequest(int position) { }
}
