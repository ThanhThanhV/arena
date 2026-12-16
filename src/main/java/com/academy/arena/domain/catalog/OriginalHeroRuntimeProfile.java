package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.List;

/**
 * Runtime-facing identity contract for an original APK hero.
 * APK skill reference IDs are distinct from TAB_Skill GroupIDs when source tables differ.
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
        long normalAttackReferenceId,
        List<Long> skillGroupIds,
        List<Long> skillReferenceIds,
        List<Long> extraSkillGroupIds,
        List<Long> extraSkillReferenceIds,
        int maxLevel,
        boolean coreHero,
        String modelId,
        boolean modelAvailable,
        boolean headAvailable,
        boolean drawAvailable
) {
    public OriginalHeroRuntimeProfile {
        skillGroupIds = List.copyOf(skillGroupIds);
        skillReferenceIds = List.copyOf(skillReferenceIds);
        extraSkillGroupIds = List.copyOf(extraSkillGroupIds);
        extraSkillReferenceIds = List.copyOf(extraSkillReferenceIds);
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
                source.normalAttackReferenceId(),
                source.skillGroupIds(),
                source.skillReferenceIds(),
                source.extraSkillGroupIds(),
                source.extraSkillReferenceIds(),
                source.maxLevel(),
                source.coreHero(),
                visual.path("modelId").asText(""),
                visual.path("modelAvailable").asBoolean(false),
                visual.path("headAvailable").asBoolean(false),
                visual.path("drawAvailable").asBoolean(false)
        );
    }
}
