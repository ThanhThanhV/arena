package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.HashSet;
import java.util.Set;

/**
 * Source-backed acquisition and recycling facts extracted from the original APK tables.
 * This catalog keeps summon, event exchange and prophet exchange identities separate
 * from the retired prototype roster.
 */
@Component
public class OriginalHeroAcquisitionCatalog {

    private static final String RESOURCE =
            "classpath:static/classic/data/original-hero-acquisition.json";

    private final JsonNode root;
    private final TutorialFirstSummon tutorialFirstSummon;

    public OriginalHeroAcquisitionCatalog(
            ObjectMapper mapper,
            ResourceLoader resourceLoader,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSummonCatalog summonCatalog) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            this.root = mapper.readTree(input);
            JsonNode firstSummon = root.path("tutorialFirstSummon");
            long originalHeroId = firstSummon.path("originalHeroId").asLong(0);
            int guideTaskId = firstSummon.path("guideTaskId").asInt(0);
            int nextGuideTaskId = firstSummon.path("nextGuideTaskId").asInt(0);
            String action = firstSummon.path("action").asText("");
            boolean fixedReward = firstSummon.path("fixedHeroReward").asBoolean(false);

            if (root.path("schemaVersion").asInt(-1) != 2
                    || root.path("sourceFile").asText("").isBlank()
                    || !root.path("sourceFiles").isArray()
                    || guideTaskId <= 0
                    || nextGuideTaskId <= 0
                    || action.isBlank()
                    || !fixedReward
                    || !heroCatalog.contains(originalHeroId)) {
                throw new IllegalStateException("Invalid source-backed tutorial acquisition record.");
            }

            validateExchangeTables(heroCatalog);
            validatePlayableAcquisitionCoverage(heroCatalog, summonCatalog);
            this.tutorialFirstSummon = new TutorialFirstSummon(
                    guideTaskId, nextGuideTaskId, action, originalHeroId, fixedReward,
                    root.path("sourceFile").asText()
            );
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original hero acquisition data from "
                    + RESOURCE, ex);
        }
    }

    private void validateExchangeTables(OriginalHeroCatalog heroCatalog) {
        JsonNode activity = root.path("activityHeroExchange");
        JsonNode prophet = root.path("prophetExchange");
        JsonNode souls = root.path("heroSoul");
        JsonNode nonPlayable = root.path("nonPlayableHeroes");
        if (!activity.isArray() || !prophet.isArray() || !souls.isArray()
                || !nonPlayable.isArray() || nonPlayable.size() != 2) {
            throw new IllegalStateException("Original hero acquisition tables are incomplete.");
        }

        for (JsonNode row : activity) {
            long heroId = row.path("originalHeroId").asLong(0);
            if (!heroCatalog.contains(heroId) || row.path("exchangeValue").asInt(0) <= 0) {
                throw new IllegalStateException("Invalid activity hero exchange row: " + heroId);
            }
        }

        for (JsonNode row : prophet) {
            if (row.path("race").asInt(0) <= 0 || row.path("star").asInt(0) <= 0
                    || row.path("heroes").isEmpty()
                    || row.path("cost").path("itemId").asLong(0) <= 0
                    || row.path("cost").path("count").asInt(0) <= 0) {
                throw new IllegalStateException("Invalid prophet exchange row: " + row.path("id"));
            }
            for (JsonNode candidate : row.path("heroes")) {
                long heroId = candidate.path("originalHeroId").asLong(0);
                if (!heroCatalog.contains(heroId) || candidate.path("weight").asInt(0) <= 0) {
                    throw new IllegalStateException("Invalid prophet exchange hero: " + heroId);
                }
            }
        }

        for (JsonNode row : souls) {
            long heroId = row.path("originalHeroId").asLong(0);
            if (!heroCatalog.contains(heroId) || row.path("score").asInt(0) <= 0) {
                throw new IllegalStateException("Invalid hero soul row: " + heroId);
            }
        }

        for (JsonNode row : nonPlayable) {
            long heroId = row.path("originalHeroId").asLong(0);
            if (!heroCatalog.contains(heroId) || row.path("kind").asText("").isBlank()
                    || row.path("reason").asText("").isBlank()) {
                throw new IllegalStateException("Invalid non-playable original hero classification: " + heroId);
            }
        }
    }

    private void validatePlayableAcquisitionCoverage(
            OriginalHeroCatalog heroCatalog, OriginalHeroSummonCatalog summonCatalog) {
        Set<Long> allHeroIds = new HashSet<>();
        heroCatalog.getAllHeroes().forEach(hero -> allHeroIds.add(hero.path("id").asLong()));

        Set<Long> playableIds = readIds(root.path("acquisitionCoverage").path("playableHeroIds"));
        Set<Long> nonPlayableIds = new HashSet<>();
        root.path("nonPlayableHeroes").forEach(row ->
                nonPlayableIds.add(row.path("originalHeroId").asLong()));

        Set<Long> acquiredIds = new HashSet<>();
        JsonNode summon = summonCatalog.getSourceData().path("dropPools");
        summon.fields().forEachRemaining(entry -> entry.getValue().forEach(row -> {
            if (row.path("type").asInt() == 1) acquiredIds.add(row.path("itemId").asLong());
        }));
        root.path("activityHeroExchange").forEach(row ->
                acquiredIds.add(row.path("originalHeroId").asLong()));
        root.path("prophetExchange").forEach(row -> row.path("heroes").forEach(candidate ->
                acquiredIds.add(candidate.path("originalHeroId").asLong())));

        // Bể Ước Nguyện (TAB_WishTotal): nguồn duy nhất của Naruto
        acquiredIds.addAll(readIds(root.path("acquisitionCoverage").path("wishHeroIds")));

        Set<Long> union = new HashSet<>(playableIds);
        union.addAll(nonPlayableIds);
        if (allHeroIds.size() != 99 || playableIds.size() != 97 || nonPlayableIds.size() != 2
                || !union.equals(allHeroIds) || !java.util.Collections.disjoint(playableIds, nonPlayableIds)
                || !acquiredIds.containsAll(playableIds)
                || !readIds(root.path("acquisitionCoverage").path("uncoveredPlayableHeroIds")).isEmpty()) {
            throw new IllegalStateException("Original hero acquisition coverage does not cover the 97 playable heroes.");
        }
    }

    private static Set<Long> readIds(JsonNode values) {
        Set<Long> result = new HashSet<>();
        if (values.isArray()) values.forEach(value -> result.add(value.asLong()));
        return result;
    }

    public TutorialFirstSummon getTutorialFirstSummon() {
        return tutorialFirstSummon;
    }

    public JsonNode getSourceData() { return root.deepCopy(); }
    public JsonNode getActivityHeroExchange() { return root.path("activityHeroExchange").deepCopy(); }
    public JsonNode getProphetExchange() { return root.path("prophetExchange").deepCopy(); }
    public JsonNode getHeroSoulRules() { return root.path("heroSoul").deepCopy(); }
    public JsonNode getNonPlayableHeroes() { return root.path("nonPlayableHeroes").deepCopy(); }
    public JsonNode getAcquisitionCoverage() { return root.path("acquisitionCoverage").deepCopy(); }

    public record TutorialFirstSummon(
            int guideTaskId,
            int nextGuideTaskId,
            String action,
            long originalHeroId,
            boolean fixedHeroReward,
            String sourceFile
    ) { }
}
