package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;

/**
 * Source-backed acquisition facts extracted from the original APK tutorial tables.
 * This is deliberately not a gacha pool or a translation into prototype rarity/faction enums.
 */
@Component
public class OriginalHeroAcquisitionCatalog {

    private static final String RESOURCE =
            "classpath:static/classic/data/original-hero-acquisition.json";

    private final TutorialFirstSummon tutorialFirstSummon;

    public OriginalHeroAcquisitionCatalog(ObjectMapper mapper,
                                          ResourceLoader resourceLoader,
                                          OriginalHeroCatalog heroCatalog) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode firstSummon = root.path("tutorialFirstSummon");
            long originalHeroId = firstSummon.path("originalHeroId").asLong(0);
            int guideTaskId = firstSummon.path("guideTaskId").asInt(0);
            int nextGuideTaskId = firstSummon.path("nextGuideTaskId").asInt(0);
            String action = firstSummon.path("action").asText("");
            boolean fixedReward = firstSummon.path("fixedHeroReward").asBoolean(false);

            if (root.path("schemaVersion").asInt(-1) != 1
                    || root.path("sourceFile").asText("").isBlank()
                    || guideTaskId <= 0
                    || nextGuideTaskId <= 0
                    || action.isBlank()
                    || !fixedReward
                    || !heroCatalog.contains(originalHeroId)) {
                throw new IllegalStateException("Invalid source-backed tutorial acquisition record.");
            }

            this.tutorialFirstSummon = new TutorialFirstSummon(
                    guideTaskId, nextGuideTaskId, action, originalHeroId, fixedReward,
                    root.path("sourceFile").asText()
            );
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original hero acquisition data from "
                    + RESOURCE, ex);
        }
    }

    public TutorialFirstSummon getTutorialFirstSummon() {
        return tutorialFirstSummon;
    }

    public record TutorialFirstSummon(
            int guideTaskId,
            int nextGuideTaskId,
            String action,
            long originalHeroId,
            boolean fixedHeroReward,
            String sourceFile
    ) {
    }
}
