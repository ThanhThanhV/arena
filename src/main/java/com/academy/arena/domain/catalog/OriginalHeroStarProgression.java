package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

/** Typed view of one exact TAB_ElevateStar row; nested requirements remain lossless source data. */
public record OriginalHeroStarProgression(
        long originalHeroId,
        long starId,
        int starLevel,
        long racialLifeMultiple,
        long racialAttackMultiple,
        JsonNode attributes,
        JsonNode consume1,
        JsonNode consume2,
        int maxBreakLevel,
        int maxLevel,
        JsonNode unlock,
        String explanation,
        JsonNode sacrifice,
        int requiredPlayerLevel,
        int requiredWorldLevel,
        JsonNode requiredStars,
        JsonNode runes
) {
    public OriginalHeroStarProgression {
        attributes = attributes.deepCopy();
        consume1 = consume1.deepCopy();
        consume2 = consume2.deepCopy();
        unlock = unlock.deepCopy();
        sacrifice = sacrifice.deepCopy();
        requiredStars = requiredStars.deepCopy();
        runes = runes.deepCopy();
    }

    static OriginalHeroStarProgression from(long originalHeroId, JsonNode values) {
        if (!values.isArray() || values.size() != 16) {
            throw new IllegalArgumentException("Invalid original APK star progression row.");
        }
        return new OriginalHeroStarProgression(
                originalHeroId,
                values.get(0).asLong(),
                values.get(1).asInt(),
                values.get(2).asLong(),
                values.get(3).asLong(),
                values.get(4),
                values.get(5),
                values.get(6),
                values.get(7).asInt(),
                values.get(8).asInt(),
                values.get(9),
                values.get(10).asText(),
                values.get(11),
                values.get(12).asInt(),
                values.get(13).asInt(),
                values.get(14),
                values.get(15)
        );
    }
}
