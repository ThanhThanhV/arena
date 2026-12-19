package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Typed, lossless interpretation of TAB_Hero identity and raw racial base values.
 * Skill reference IDs (TAB_Hero) are kept distinct from canonical TAB_Skill GroupIDs.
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
        long normalAttackReferenceId,
        List<Long> skillGroupIds,
        List<Long> skillReferenceIds,
        List<Long> extraSkillGroupIds,
        List<Long> extraSkillReferenceIds,
        long racialLife,
        long racialAttack,
        long racialDefense,
        long racialSpeed,
        Map<Integer, Long> initialAttributes,
        int quality,
        long sequence,
        int maxLevel,
        boolean coreHero,
        List<Integer> equipmentTypes,
        List<RuneSlot> runeSlots,
        List<TalentSlot> talentSlots
) {
    public OriginalHeroBaseProfile {
        skillGroupIds = List.copyOf(skillGroupIds);
        skillReferenceIds = List.copyOf(skillReferenceIds);
        extraSkillGroupIds = List.copyOf(extraSkillGroupIds);
        extraSkillReferenceIds = List.copyOf(extraSkillReferenceIds);
        initialAttributes = Map.copyOf(initialAttributes);
        equipmentTypes = List.copyOf(equipmentTypes);
        runeSlots = List.copyOf(runeSlots);
        talentSlots = List.copyOf(talentSlots);
    }

    public OriginalHeroBaseProfile(
            long originalHeroId, String name, String description, int race, int type, String typeDescription,
            long heroGroupId, int initialStar, long starId, long breakId, long normalAttackGroupId,
            long normalAttackReferenceId, List<Long> skillGroupIds, List<Long> skillReferenceIds,
            List<Long> extraSkillGroupIds, List<Long> extraSkillReferenceIds,
            long racialLife, long racialAttack, long racialDefense, long racialSpeed,
            Map<Integer, Long> initialAttributes, int quality, long sequence, int maxLevel,
            boolean coreHero, List<Integer> equipmentTypes, List<RuneSlot> runeSlots
    ) {
        this(originalHeroId, name, description, race, type, typeDescription, heroGroupId, initialStar,
                starId, breakId, normalAttackGroupId, normalAttackReferenceId, skillGroupIds, skillReferenceIds,
                extraSkillGroupIds, extraSkillReferenceIds, racialLife, racialAttack, racialDefense, racialSpeed,
                initialAttributes, quality, sequence, maxLevel, coreHero, equipmentTypes, runeSlots, List.of());
    }

    static OriginalHeroBaseProfile from(JsonNode hero) {
        JsonNode source = hero.path("source");
        JsonNode normalAttack = hero.path("normalAttack");
        JsonNode skills = hero.path("skills");
        JsonNode extraSkills = hero.path("extraSkills");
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
                normalAttack.path("groupId").asLong(source.path("NormalAttID").asLong()),
                normalAttack.path("referenceId").asLong(source.path("NormalAttID").asLong()),
                toGroupIds(skills, source.path("u_SkillID")),
                toReferenceIds(skills, source.path("u_SkillID")),
                toGroupIds(extraSkills, source.path("u_ExtraSkillID")),
                toReferenceIds(extraSkills, source.path("u_ExtraSkillID")),
                source.path("RacialLife").asLong(),
                source.path("RacialAtt").asLong(),
                source.path("RacialDef").asLong(),
                source.path("RacialSpeed").asLong(),
                toAttributeMap(source.path("u_InitialAttribute")),
                source.path("Quality").asInt(),
                source.path("Sequence").asLong(),
                source.path("Maxlv").asInt(),
                source.path("IsCoreHero").asInt() == 1,
                toIntList(source.path("u_Equip")),
                toRuneSlots(source.path("u_Rune")),
                toTalentSlots(source.path("u_Talent"))
        );
    }

    private static List<Long> toGroupIds(JsonNode groups, JsonNode fallback) {
        List<Long> result = new ArrayList<>();
        if (groups.isArray() && !groups.isEmpty()) {
            groups.forEach(group -> {
                long groupId = group.path("groupId").asLong(0);
                if (groupId > 0) result.add(groupId);
            });
            if (!result.isEmpty()) return result;
        }
        return toLongList(fallback);
    }

    private static List<Long> toReferenceIds(JsonNode groups, JsonNode fallback) {
        List<Long> result = new ArrayList<>();
        if (groups.isArray() && !groups.isEmpty()) {
            groups.forEach(group -> result.add(group.path("referenceId")
                    .asLong(group.path("groupId").asLong())));
            return result;
        }
        return toLongList(fallback);
    }

    private static List<Long> toLongList(JsonNode values) {
        List<Long> result = new ArrayList<>();
        if (values.isArray()) values.forEach(value -> result.add(value.asLong()));
        return result;
    }


    private static List<Integer> toIntList(JsonNode values) {
        List<Integer> result = new ArrayList<>();
        if (values.isArray()) values.forEach(value -> result.add(value.asInt()));
        return result;
    }

    private static List<RuneSlot> toRuneSlots(JsonNode values) {
        List<RuneSlot> result = new ArrayList<>();
        if (values.isArray()) {
            for (int i = 0; i < values.size(); i++) {
                JsonNode row = values.get(i);
                if (row.isArray() && row.size() >= 3) {
                    result.add(new RuneSlot(i + 1, row.get(0).asInt(),
                            row.get(1).asInt(), row.get(2).asInt()));
                }
            }
        }
        return result;
    }

    /** TAB_Hero.u_Rune row: [rune item type, required hero level, required hero stars]. */
    public record RuneSlot(int index, int runeType, int requiredHeroLevel, int requiredHeroStars) { }

    private static List<TalentSlot> toTalentSlots(JsonNode values) {
        List<TalentSlot> result = new ArrayList<>();
        if (values.isArray()) {
            for (int i = 0; i < values.size(); i++) {
                JsonNode row = values.get(i);
                if (row.isArray() && row.size() >= 2) {
                    result.add(new TalentSlot(i + 1, row.get(0).asInt(), row.get(1).asInt()));
                }
            }
        }
        return result;
    }

    /** TAB_Hero.u_Talent row: [talent type (9001/9002), required hero stars (6/11/13)]. */
    public record TalentSlot(int index, int talentType, int requiredHeroStars) { }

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
