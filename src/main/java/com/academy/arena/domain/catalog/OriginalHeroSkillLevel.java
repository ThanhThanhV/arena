package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

/** Typed view of one exact TAB_Skill row; nested APK fields remain lossless JSON values. */
public record OriginalHeroSkillLevel(
        long groupId,
        int quality,
        JsonNode rarity,
        long iconId,
        int level,
        int type,
        int skillType,
        int hurtType,
        int priority,
        int startRound,
        int cooldown,
        int ignoreControl,
        String script,
        JsonNode attributes,
        String description,
        JsonNode effectShow,
        int fightAdd,
        int scoreAdd,
        String name,
        JsonNode needHero,
        int position,
        long smallIconId,
        int skillOdds
) {
    public OriginalHeroSkillLevel {
        rarity = rarity.deepCopy();
        attributes = attributes.deepCopy();
        effectShow = effectShow.deepCopy();
        needHero = needHero.deepCopy();
    }

    static OriginalHeroSkillLevel from(JsonNode values) {
        if (!values.isArray() || values.size() != 23) {
            throw new IllegalArgumentException("Invalid original APK skill row.");
        }
        return new OriginalHeroSkillLevel(
                values.get(0).asLong(),
                values.get(1).asInt(),
                values.get(2),
                values.get(3).asLong(),
                values.get(4).asInt(),
                values.get(5).asInt(),
                values.get(6).asInt(),
                values.get(7).asInt(),
                values.get(8).asInt(),
                values.get(9).asInt(),
                values.get(10).asInt(),
                values.get(11).asInt(),
                values.get(12).asText(),
                values.get(13),
                values.get(14).asText(),
                values.get(15),
                values.get(16).asInt(),
                values.get(17).asInt(),
                values.get(18).asText(),
                values.get(19),
                values.get(20).asInt(),
                values.get(21).asLong(),
                values.get(22).asInt()
        );
    }
}
