package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.List;

/**
 * Runtime-facing identity contract for an original APK hero.
 *
 * This deliberately keeps APK quality/race/type values and source skill group IDs
 * intact. It is not a conversion to the retired prototype Rarity/Faction/HeroRole.
 */
public record OriginalHeroRuntimeProfile(
        long originalHeroId,
        String name,
        String originalName,
        String description,
        int quality,
        int initialStar,
        int race,
        String raceName,
        int type,
        String typeName,
        String typeInfo,
        long normalAttackGroupId,
        List<Long> skillGroupIds,
        List<Long> extraSkillGroupIds,
        int maxLevel,
        boolean coreHero,
        String modelId,
        boolean modelAvailable,
        boolean headAvailable,
        boolean drawAvailable
) {
    public OriginalHeroRuntimeProfile {
        skillGroupIds = List.copyOf(skillGroupIds);
        extraSkillGroupIds = List.copyOf(extraSkillGroupIds);
    }

    public static OriginalHeroRuntimeProfile from(JsonNode visual, OriginalHeroBaseProfile source) {
        return new OriginalHeroRuntimeProfile(
                source.originalHeroId(),
                visual.path("name").asText(source.name()),
                visual.path("originalName").asText(source.name()),
                source.description(),
                source.quality(),
                source.initialStar(),
                source.race(),
                visual.path("raceName").asText(""),
                source.type(),
                visual.path("typeName").asText(""),
                source.typeDescription(),
                source.normalAttackGroupId(),
                source.skillGroupIds(),
                source.extraSkillGroupIds(),
                source.maxLevel(),
                source.coreHero(),
                visual.path("modelId").asText(""),
                visual.path("modelAvailable").asBoolean(false),
                visual.path("headAvailable").asBoolean(false),
                visual.path("drawAvailable").asBoolean(false)
        );
    }
}
