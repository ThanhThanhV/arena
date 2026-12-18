package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Immutable, source-backed combat data extracted from the original APK Lua tables.
 * Raw table columns and skill scripts are preserved; this class does not reinterpret
 * them as the retired prototype combat model.
 */
@Component
public class OriginalHeroSourceCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-hero-source.json";
    private static final int EXPECTED_HERO_COUNT = 97;

    private final Map<Long, JsonNode> heroesById;

    public OriginalHeroSourceCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        this.heroesById = load(mapper, resourceLoader);
    }

    private Map<Long, JsonNode> load(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode heroes = root.path("heroes");
            if (!heroes.isArray() || root.path("heroCount").asInt(-1) != EXPECTED_HERO_COUNT
                    || heroes.size() != EXPECTED_HERO_COUNT
                    || !root.path("missingSkillGroups").isArray() || !root.path("missingSkillGroups").isEmpty()
                    || !root.path("missingNormalAttacks").isArray() || !root.path("missingNormalAttacks").isEmpty()) {
                throw new IllegalStateException("Original source data must contain exactly "
                        + EXPECTED_HERO_COUNT + " heroes.");
            }

            Map<Long, JsonNode> indexed = new LinkedHashMap<>();
            for (JsonNode hero : heroes) {
                long id = hero.path("id").asLong(0);
                JsonNode source = hero.path("source");
                JsonNode skillGroups = hero.path("skills");
                JsonNode normalAttack = hero.path("normalAttack");
                if (id <= 0 || !source.path("s_Name").isTextual()
                        || !source.path("u_SkillID").isArray()
                        || source.path("u_SkillID").size() != skillGroups.size()
                        || normalAttack.path("referenceId").asLong(normalAttack.path("groupId").asLong(-1))
                            != source.path("NormalAttID").asLong(0)
                        || !validSkillLevels(normalAttack.path("levels"),
                                normalAttack.path("groupId").asLong(0))) {
                    throw new IllegalStateException("Invalid source hero record: " + id);
                }

                for (int i = 0; i < skillGroups.size(); i++) {
                    JsonNode group = skillGroups.get(i);
                    long groupId = group.path("groupId").asLong(0);
                    if (group.path("referenceId").asLong(groupId)
                            != source.path("u_SkillID").get(i).asLong(-1)
                            || !validSkillLevels(group.path("levels"), groupId)) {
                        throw new IllegalStateException("Invalid source skill group for hero " + id);
                    }
                }

                if (indexed.putIfAbsent(id, hero.deepCopy()) != null) {
                    throw new IllegalStateException("Duplicate source hero ID: " + id);
                }
            }
            return Collections.unmodifiableMap(indexed);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original APK hero source data from "
                    + RESOURCE, ex);
        }
    }

    private boolean validSkillLevels(JsonNode levels, long groupId) {
        if (!levels.isArray() || levels.isEmpty() || groupId <= 0) {
            return false;
        }
        int previousLevel = 0;
        for (JsonNode row : levels) {
            JsonNode values = row.path("values");
            int currentLevel = values.size() > 4 ? values.get(4).asInt(0) : 0;
            if (values.size() != 23 || values.get(0).asLong(-1) != groupId
                    || currentLevel <= previousLevel || row.path("tableKey").asLong(0) <= 0) {
                return false;
            }
            previousLevel = currentLevel;
        }
        return true;
    }

    public JsonNode getHero(long originalHeroId) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        return hero.deepCopy();
    }

    public OriginalHeroBaseProfile getBaseProfile(long originalHeroId) {
        return OriginalHeroBaseProfile.from(getHero(originalHeroId));
    }

    /**
     * Returns the complete canonical roster in the source table's stable order.
     * Callers receive typed APK profiles, never the retired prototype templates.
     */
    public List<OriginalHeroBaseProfile> getAllBaseProfiles() {
        return heroesById.values().stream()
                .map(OriginalHeroBaseProfile::from)
                .toList();
    }

    /** Returns canonical IDs in the same stable order as the original source table. */
    public List<Long> getOriginalHeroIds() {
        return List.copyOf(heroesById.keySet());
    }

    public OriginalHeroSkillLevel getSkillLevel(long originalHeroId, long groupId, int level) {
        JsonNode hero = getHero(originalHeroId);
        JsonNode normalAttack = hero.path("normalAttack");
        if (normalAttack.path("groupId").asLong(-1) == groupId) {
            for (JsonNode row : normalAttack.path("levels")) {
                JsonNode values = row.path("values");
                if (values.size() == 23 && values.get(4).asInt(-1) == level) {
                    return OriginalHeroSkillLevel.from(values);
                }
            }
        }
        for (JsonNode group : hero.path("skills")) {
            if (group.path("groupId").asLong(-1) != groupId) {
                continue;
            }
            for (JsonNode row : group.path("levels")) {
                JsonNode values = row.path("values");
                if (values.size() == 23 && values.get(4).asInt(-1) == level) {
                    return OriginalHeroSkillLevel.from(values);
                }
            }
        }
        throw new IllegalArgumentException("Unknown original skill group/level: "
                + originalHeroId + "/" + groupId + "/" + level);
    }

    /** Trả về toàn bộ các cấp (từ TAB_Skill) của 1 nhóm kỹ năng tướng gốc, xếp tăng dần theo Level. */
    public List<OriginalHeroSkillLevel> getSkillLevels(long originalHeroId, long groupId) {
        JsonNode hero = getHero(originalHeroId);
        List<OriginalHeroSkillLevel> out = new ArrayList<>();
        for (JsonNode group : hero.path("skills")) {
            if (group.path("groupId").asLong(-1) != groupId) continue;
            for (JsonNode row : group.path("levels")) {
                JsonNode values = row.path("values");
                if (values.size() == 23) {
                    out.add(OriginalHeroSkillLevel.from(values));
                }
            }
            break;
        }
        return List.copyOf(out);
    }

    public int size() {
        return heroesById.size();
    }

    public boolean contains(long originalHeroId) {
        return heroesById.containsKey(originalHeroId);
    }
}
