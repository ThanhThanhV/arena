package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

/** Typed view of one exact TAB_BreakThrough row; nested source arrays remain lossless. */
public record OriginalHeroBreakthrough(
        long originalHeroId,
        long breakId,
        int breakLevel,
        int maxLevel,
        long lifeMultiple,
        long attackMultiple,
        JsonNode additionalAttributes,
        JsonNode requiredItems,
        int unlock
) {
    public OriginalHeroBreakthrough {
        additionalAttributes = additionalAttributes.deepCopy();
        requiredItems = requiredItems.deepCopy();
    }

    static OriginalHeroBreakthrough from(long originalHeroId, JsonNode values) {
        if (!values.isArray() || values.size() != 8) {
            throw new IllegalArgumentException("Invalid original APK breakthrough row.");
        }
        return new OriginalHeroBreakthrough(
                originalHeroId,
                values.get(0).asLong(),
                values.get(1).asInt(),
                values.get(2).asInt(),
                values.get(3).asLong(),
                values.get(4).asLong(),
                values.get(5),
                values.get(6),
                values.get(7).asInt()
        );
    }
}
