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
import java.util.Locale;

/**
 * Read-only source catalog for the 97 original Học Viện Bá Vương heroes.
 *
 * This catalog deliberately does not convert original heroes into legacy
 * {@link HeroTemplate} instances. Combat conversion belongs in a separate,
 * source-backed adapter so original identity and combat tuning stay distinct.
 */
@Component
public class OriginalHeroCatalog {

    private static final String CATALOG_RESOURCE =
            "classpath:static/classic/data/hero-catalog.json";
    private static final int EXPECTED_HERO_COUNT = 97;

    private final Map<Long, JsonNode> heroesById;

    public OriginalHeroCatalog(ObjectMapper objectMapper, ResourceLoader resourceLoader) {
        this.heroesById = load(objectMapper, resourceLoader);
    }

    private Map<Long, JsonNode> load(ObjectMapper objectMapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(CATALOG_RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = objectMapper.readTree(input);
            JsonNode heroes = root.path("heroes");
            if (!heroes.isArray()) {
                throw new IllegalStateException("Original hero catalog has no heroes array.");
            }

            int declaredCount = root.path("heroCount").asInt(-1);
            if (declaredCount != EXPECTED_HERO_COUNT || heroes.size() != EXPECTED_HERO_COUNT) {
                throw new IllegalStateException("Expected " + EXPECTED_HERO_COUNT
                        + " original heroes, declared=" + declaredCount
                        + ", actual=" + heroes.size() + ".");
            }

            Map<Long, JsonNode> indexed = new LinkedHashMap<>();
            for (JsonNode hero : heroes) {
                long id = hero.path("id").asLong(0);
                String name = hero.path("name").asText("");
                String originalName = hero.path("originalName").asText("");
                String modelId = hero.path("modelId").asText("");
                JsonNode skills = hero.path("skills");
                JsonNode skillIds = hero.path("skillIds");
                if (id <= 0 || name.isBlank() || originalName.isBlank() || modelId.isBlank()
                        || !skills.isArray() || !skillIds.isArray()) {
                    throw new IllegalStateException("Invalid original hero entry: " + hero);
                }
                JsonNode models = hero.path("models");
                if (models.isArray() && !models.isEmpty()) {
                    boolean defaultModelListed = false;
                    for (JsonNode model : models) {
                        if (modelId.equals(model.path("id").asText())) {
                            defaultModelListed = true;
                            break;
                        }
                    }
                    if (!defaultModelListed) {
                        throw new IllegalStateException("Default model is not listed for original hero ID: " + id);
                    }
                }
                if (indexed.putIfAbsent(id, hero.deepCopy()) != null) {
                    throw new IllegalStateException("Duplicate original hero ID: " + id);
                }
            }
            return Collections.unmodifiableMap(indexed);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original hero catalog from "
                    + CATALOG_RESOURCE, ex);
        }
    }

    public JsonNode getHero(long originalHeroId) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        return hero.deepCopy();
    }

    public List<JsonNode> getAllHeroes() {
        List<JsonNode> result = new ArrayList<>(heroesById.size());
        heroesById.values().forEach(hero -> result.add(hero.deepCopy()));
        return List.copyOf(result);
    }

    public List<JsonNode> searchHeroes(String query, Integer race, Integer type, Integer quality) {
        String normalizedQuery = query == null ? "" : query.trim().toLowerCase(Locale.ROOT);
        List<JsonNode> result = new ArrayList<>();
        for (JsonNode hero : heroesById.values()) {
            if (race != null && hero.path("race").asInt(Integer.MIN_VALUE) != race) {
                continue;
            }
            if (type != null && hero.path("type").asInt(Integer.MIN_VALUE) != type) {
                continue;
            }
            if (quality != null && hero.path("quality").asInt(Integer.MIN_VALUE) != quality) {
                continue;
            }
            if (!normalizedQuery.isEmpty()) {
                String name = hero.path("name").asText("").toLowerCase(Locale.ROOT);
                String originalName = hero.path("originalName").asText("").toLowerCase(Locale.ROOT);
                if (!name.contains(normalizedQuery) && !originalName.contains(normalizedQuery)) {
                    continue;
                }
            }
            result.add(hero.deepCopy());
        }
        return List.copyOf(result);
    }

    public boolean contains(long originalHeroId) {
        return heroesById.containsKey(originalHeroId);
    }

    public int size() {
        return heroesById.size();
    }
}
