package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.Collections;
import java.util.LinkedHashMap;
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
                    || heroes.size() != EXPECTED_HERO_COUNT) {
                throw new IllegalStateException("Original source data must contain exactly "
                        + EXPECTED_HERO_COUNT + " heroes.");
            }

            Map<Long, JsonNode> indexed = new LinkedHashMap<>();
            for (JsonNode hero : heroes) {
                long id = hero.path("id").asLong(0);
                JsonNode source = hero.path("source");
                JsonNode skillGroups = hero.path("skills");
                JsonNode normalAttack = hero.path("normalAttack");
                JsonNode starModels = hero.path("starModels");
                JsonNode breakthroughs = hero.path("breakthroughs");
                JsonNode starProgression = hero.path("starProgression");
                if (id <= 0 || !source.path("s_Name").isTextual()
                        || !source.path("u_SkillID").isArray()
                        || source.path("u_SkillID").size() != skillGroups.size()
                        || normalAttack.path("groupId").asLong(-1) != source.path("NormalAttID").asLong(0)
                        || !normalAttack.path("levels").isArray()
                        || !starModels.isArray() || starModels.isEmpty()
                        || !breakthroughs.isArray() || breakthroughs.isEmpty()
                        || !starProgression.isArray() || starProgression.isEmpty()
                        || (normalAttack.path("levels").isEmpty()
                            && !(id == 52512L && normalAttack.path("groupId").asLong() == 120011L))) {
                    throw new IllegalStateException("Invalid source hero record: " + id);
                }

                for (JsonNode model : starModels) {
                    if (model.path("HeroId").asLong(-1) != source.path("StarID").asLong(0)) {
                        throw new IllegalStateException("Invalid star model reference for hero " + id);
                    }
                }
                for (JsonNode breakthrough : breakthroughs) {
                    if (breakthrough.path("BreakID").asLong(-1) != source.path("BreakID").asLong(0)) {
                        throw new IllegalStateException("Invalid breakthrough reference for hero " + id);
                    }
                }
                for (JsonNode progression : starProgression) {
                    if (progression.path("StarID").asLong(-1) != source.path("StarID").asLong(0)) {
                        throw new IllegalStateException("Invalid star progression reference for hero " + id);
                    }
                }

                for (int i = 0; i < skillGroups.size(); i++) {
                    JsonNode group = skillGroups.get(i);
                    long groupId = group.path("groupId").asLong(0);
                    if (groupId != source.path("u_SkillID").get(i).asLong(-1)
                            || !group.path("levels").isArray()) {
                        throw new IllegalStateException("Invalid source skill group for hero " + id);
                    }
                    if (group.path("levels").isEmpty()
                            && !(id == 52512L && (groupId == 120021L || groupId == 120031L))) {
                        throw new IllegalStateException("Missing source skill levels for hero "
                                + id + ", group " + groupId);
                    }
                    int previousLevel = 0;
                    for (JsonNode level : group.path("levels")) {
                        JsonNode values = level.path("values");
                        int currentLevel = values.size() > 4 ? values.get(4).asInt(0) : 0;
                        if (values.size() != 23 || values.get(0).asLong(-1) != groupId
                                || currentLevel <= previousLevel || level.path("tableKey").asLong(0) <= 0) {
                            throw new IllegalStateException("Invalid skill progression for hero "
                                    + id + ", group " + groupId);
                        }
                        previousLevel = currentLevel;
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

    public JsonNode getHero(long originalHeroId) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        return hero.deepCopy();
    }

    public int size() {
        return heroesById.size();
    }

    public boolean contains(long originalHeroId) {
        return heroesById.containsKey(originalHeroId);
    }
}
