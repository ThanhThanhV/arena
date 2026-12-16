package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Typed, lossless interpretation of TAB_Hero identity and raw racial base values.
 * These values are source fields, not final level/breakthrough-adjusted combat stats.
 */
public record OriginalHeroBaseProfile(
        long originalHeroId,
        String name,
        String description,
        int race,
        int type,
        String typeDescription,
        long heroGroupId,
        int initialStar,
        long starId,
        long breakId,
        long normalAttackGroupId,
        List<Long> skillGroupIds,
        List<Long> extraSkillGroupIds,
        long racialLife,
        long racialAttack,
        long racialDefense,
        long racialSpeed,
        Map<Integer, Long> initialAttributes,
        int quality,
        long sequence,
        int maxLevel,
        boolean coreHero
) {
    public OriginalHeroBaseProfile {
        skillGroupIds = List.copyOf(skillGroupIds);
        extraSkillGroupIds = List.copyOf(extraSkillGroupIds);
        initialAttributes = Map.copyOf(initialAttributes);
    }

    static OriginalHeroBaseProfile from(JsonNode hero) {
        JsonNode source = hero.path("source");
        return new OriginalHeroBaseProfile(
                hero.path("id").asLong(),
                source.path("s_Name").asText(),
                source.path("s_Describe").asText(),
                source.path("HeroRace").asInt(),
                source.path("HeroType").asInt(),
                source.path("s_HeroTypeInfo").asText(),
                source.path("HeroGroup").asLong(),
                source.path("InitialStar").asInt(),
                source.path("StarID").asLong(),
                source.path("BreakID").asLong(),
                source.path("NormalAttID").asLong(),
                toLongList(source.path("u_SkillID")),
                toLongList(source.path("u_ExtraSkillID")),
                source.path("RacialLife").asLong(),
                source.path("RacialAtt").asLong(),
                source.path("RacialDef").asLong(),
                source.path("RacialSpeed").asLong(),
                toAttributeMap(source.path("u_InitialAttribute")),
                source.path("Quality").asInt(),
                source.path("Sequence").asLong(),
                source.path("Maxlv").asInt(),
                source.path("IsCoreHero").asInt() == 1
        );
    }

    private static List<Long> toLongList(JsonNode values) {
        List<Long> result = new ArrayList<>();
        if (values.isArray()) {
            values.forEach(value -> result.add(value.asLong()));
        }
        return result;
    }

    private static Map<Integer, Long> toAttributeMap(JsonNode values) {
        Map<Integer, Long> result = new LinkedHashMap<>();
        if (values.isArray()) {
            for (JsonNode pair : values) {
                if (pair.isArray() && pair.size() >= 2) {
                    result.put(pair.get(0).asInt(), pair.get(1).asLong());
                }
            }
        }
        return result;
    }
}
