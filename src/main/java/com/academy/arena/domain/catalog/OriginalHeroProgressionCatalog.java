package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

/** Original APK star, level and breakthrough progression tables keyed by original hero ID. */
@Component
public class OriginalHeroProgressionCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-hero-progression.json";
    private static final int EXPECTED_HERO_COUNT = 99;

    private final Map<Long, JsonNode> heroesById;
    private final JsonNode sharedTables;

    public OriginalHeroProgressionCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode heroes = root.path("heroes");
            if (!heroes.isArray() || heroes.size() != EXPECTED_HERO_COUNT
                    || root.path("heroCount").asInt(-1) != EXPECTED_HERO_COUNT) {
                throw new IllegalStateException("Original progression data must contain exactly "
                        + EXPECTED_HERO_COUNT + " heroes.");
            }

            Map<Long, JsonNode> indexed = new LinkedHashMap<>();
            for (JsonNode hero : heroes) {
                long id = hero.path("id").asLong(0);
                long starId = hero.path("starId").asLong(0);
                long breakId = hero.path("breakId").asLong(0);
                if (id <= 0 || starId <= 0 || breakId <= 0
                        || !validRows(hero.path("starModels"), starId, 1)
                        || !validRows(hero.path("breakthroughs"), breakId, 1)
                        || !validRows(hero.path("starProgression"), starId, 1)) {
                    throw new IllegalStateException("Invalid original progression record: " + id);
                }
                if (indexed.putIfAbsent(id, hero.deepCopy()) != null) {
                    throw new IllegalStateException("Duplicate original progression hero ID: " + id);
                }
            }
            JsonNode attributes = root.path("attributeDefinitions");
            JsonNode maxLevels = root.path("heroMaxLevels");
            JsonNode expLevels = root.path("heroExpLevels");
            if (!attributes.isArray() || attributes.size() != 51
                    || !maxLevels.isArray() || maxLevels.size() != 10
                    || !expLevels.isArray() || expLevels.size() != 400) {
                throw new IllegalStateException("Original shared progression tables are incomplete.");
            }

            this.heroesById = Collections.unmodifiableMap(indexed);
            ObjectNode tables = mapper.createObjectNode();
            for (String field : new String[]{"schemaVersion", "sourceFiles", "tableHeaders",
                    "attributeDefinitions", "heroMaxLevels", "heroExpLevels"}) {
                tables.set(field, root.path(field).deepCopy());
            }
            this.sharedTables = tables;
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original APK progression data from "
                    + RESOURCE, ex);
        }
    }

    private boolean validRows(JsonNode rows, long expectedId, int idIndex) {
        if (!rows.isArray() || rows.isEmpty()) {
            return false;
        }
        int previousLevel = Integer.MIN_VALUE;
        for (JsonNode row : rows) {
            JsonNode values = row.path("values");
            if (!values.isArray() || values.size() <= idIndex
                    || values.get(0).asLong(-1) != expectedId) {
                return false;
            }
            if (values.size() > 1 && values.get(1).canConvertToInt()) {
                int level = values.get(1).asInt();
                if (previousLevel != Integer.MIN_VALUE && level <= previousLevel) {
                    return false;
                }
                previousLevel = level;
            }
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

    public OriginalHeroStarProgression getStarProgression(long originalHeroId, int starLevel) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        for (JsonNode row : hero.path("starProgression")) {
            JsonNode values = row.path("values");
            if (values.size() == 16 && values.get(1).asInt(-1) == starLevel) {
                return OriginalHeroStarProgression.from(originalHeroId, values);
            }
        }
        throw new IllegalArgumentException("No original star progression for hero "
                + originalHeroId + " at star " + starLevel);
    }

    public int getMaxStar(long originalHeroId) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) return 13;
        int max = 1;
        for (JsonNode row : hero.path("starProgression")) {
            JsonNode values = row.path("values");
            if (values.size() == 16) max = Math.max(max, values.get(1).asInt(1));
        }
        return max;
    }

    public OriginalHeroBreakthrough getBreakthrough(long originalHeroId, int breakLevel) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        for (JsonNode row : hero.path("breakthroughs")) {
            JsonNode values = row.path("values");
            if (values.size() == 8 && values.get(1).asInt(-1) == breakLevel) {
                return OriginalHeroBreakthrough.from(originalHeroId, values);
            }
        }
        throw new IllegalArgumentException("No original breakthrough for hero "
                + originalHeroId + " at break level " + breakLevel);
    }

    public OriginalHeroStarModel getStarModel(long originalHeroId, int star) {
        JsonNode hero = heroesById.get(originalHeroId);
        if (hero == null) {
            throw new IllegalArgumentException("Unknown original hero ID: " + originalHeroId);
        }
        for (JsonNode row : hero.path("starModels")) {
            JsonNode values = row.path("values");
            if (values.size() > 9 && values.get(1).asInt(-1) == star) {
                Map<Integer, Long> attributes = new LinkedHashMap<>();
                for (JsonNode attribute : values.get(9)) {
                    if (attribute.isArray() && attribute.size() >= 2) {
                        attributes.put(attribute.get(0).asInt(), attribute.get(1).asLong());
                    }
                }
                return new OriginalHeroStarModel(
                        originalHeroId,
                        values.get(0).asLong(),
                        values.get(1).asInt(),
                        values.get(2).asInt(),
                        values.get(3).asLong(),
                        values.get(4).asLong(),
                        values.get(5).asLong(),
                        values.get(8).asInt(),
                        attributes
                );
            }
        }
        throw new IllegalArgumentException("No original star model for hero "
                + originalHeroId + " at star " + star);
    }

    /** Exact TAB_HeroExp row: required hero EXP and gold item 8001 for one level step. */
    public HeroLevelCost getHeroLevelCost(int currentLevel) {
        for (JsonNode row : sharedTables.path("heroExpLevels")) {
            JsonNode values = row.path("values");
            if (!values.isArray() || values.size() < 3 || values.get(0).asInt(-1) != currentLevel) {
                continue;
            }
            long heroExp = values.get(1).asLong(-1);
            long gold = 0;
            JsonNode consumes = values.get(2);
            if (!consumes.isArray()) {
                throw new IllegalStateException("Invalid TAB_HeroExp consume row at level " + currentLevel);
            }
            for (JsonNode consume : consumes) {
                if (!consume.isArray() || consume.size() < 2) continue;
                long itemId = consume.get(0).asLong();
                long amount = consume.get(1).asLong();
                if (itemId != 8001L) {
                    throw new IllegalStateException("Unsupported original hero level-up cost item " + itemId);
                }
                gold = Math.addExact(gold, amount);
            }
            if (heroExp < 0 || gold < 0) {
                throw new IllegalStateException("Invalid TAB_HeroExp cost at level " + currentLevel);
            }
            return new HeroLevelCost(heroExp, gold);
        }
        throw new IllegalArgumentException("No original hero EXP cost for level " + currentLevel);
    }

    public record HeroLevelCost(long heroExp, long gold) { }

    public String getAttributeName(int attributeId) {
        for (JsonNode definition : sharedTables.path("attributeDefinitions")) {
            if (definition.path("id").asInt(-1) == attributeId) {
                return definition.path("values").path(0).asText("");
            }
        }
        return "";
    }

    public JsonNode getSharedTables() {
        return sharedTables.deepCopy();
    }

    public int size() {
        return heroesById.size();
    }
}
