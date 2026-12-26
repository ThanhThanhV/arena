package com.academy.arena;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Test;

import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashSet;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroAssetMappingTest {

    private static Path configuredApkRoot() {
        String configured = System.getProperty("academy.classic.game-dir");
        if (configured == null || configured.isBlank()) {
            configured = System.getenv("ACADEMY_CLASSIC_GAME_DIR");
        }
        return configured == null || configured.isBlank() ? null : Path.of(configured);
    }

    @Test
    void everyCanonicalHeroAndAvailableSkinMapsToTrackedApkAssets() throws Exception {
        ObjectMapper mapper = new ObjectMapper();
        JsonNode catalog;

        try (InputStream input = getClass().getResourceAsStream(
                "/static/classic/data/hero-catalog.json")) {
            assertNotNull(input, "Canonical original hero catalog must be on the test classpath");
            catalog = mapper.readTree(input);
        }

        assertEquals(99, catalog.path("heroCount").asInt());
        JsonNode heroes = catalog.path("heroes");
        assertTrue(heroes.isArray());
        assertEquals(99, heroes.size());
        Path apkRoot = configuredApkRoot();
        Assumptions.assumeTrue(apkRoot != null && Files.isDirectory(apkRoot.resolve("res")),
                "Set academy.classic.game-dir or ACADEMY_CLASSIC_GAME_DIR to the extracted APK assets directory.");
        Path apkAssetRoot = apkRoot.resolve("res");

        Set<Long> heroIds = new HashSet<>();
        int defaultSpineCount = 0;
        int headCount = 0;
        int drawCount = 0;
        int modelVariantCount = 0;
        int availableModelVariantCount = 0;

        for (JsonNode hero : heroes) {
            long heroId = hero.path("id").asLong();
            assertTrue(heroId > 0, "Every original hero must have a positive source ID");
            assertTrue(heroIds.add(heroId), "Duplicate original hero ID: " + heroId);

            String modelId = hero.path("modelId").asText();
            String model = hero.path("model").asText();
            assertFalse(modelId.isBlank(), "Missing model ID for hero " + heroId);
            assertEquals("sanim_" + modelId, model,
                    "Default model key must match its explicit APK model ID for hero " + heroId);

            if (hero.path("modelAvailable").asBoolean()) {
                defaultSpineCount++;
                assertSpineFiles(apkAssetRoot, model, heroId);
            }

            if (hero.path("headAvailable").asBoolean()) {
                headCount++;
                assertTrue(Files.isRegularFile(apkAssetRoot.resolve(
                                "icon/HeroHead/herohead_" + modelId + ".png")),
                        "Missing head portrait for hero " + heroId + " / model " + modelId);
            }

            if (hero.path("drawAvailable").asBoolean()) {
                drawCount++;
                assertTrue(Files.isRegularFile(apkAssetRoot.resolve(
                                "icon/HeroDraw/herodraw_" + modelId + ".png")),
                        "Missing draw portrait for hero " + heroId + " / model " + modelId);
            }

            JsonNode models = hero.path("models");
            assertTrue(models.isArray(), "Model variants must be explicit for hero " + heroId);
            for (JsonNode variant : models) {
                modelVariantCount++;
                if (variant.path("available").asBoolean()) {
                    availableModelVariantCount++;
                    String variantId = variant.path("id").asText();
                    assertFalse(variantId.isBlank(),
                            "Available model variant has no ID for hero " + heroId);
                    assertSpineFiles(apkAssetRoot, "sanim_" + variantId, heroId);
                }
            }
        }

        assertEquals(99, heroIds.size());
        assertEquals(97, defaultSpineCount);
        assertEquals(98, headCount);
        assertEquals(98, drawCount);
        assertEquals(129, modelVariantCount);
        assertEquals(127, availableModelVariantCount);

        JsonNode bossGuild = findHero(heroes, 52512);
        assertFalse(bossGuild.path("modelAvailable").asBoolean());
        assertFalse(bossGuild.path("headAvailable").asBoolean());
        assertFalse(bossGuild.path("drawAvailable").asBoolean());

        JsonNode gojo = findHero(heroes, 52517);
        assertFalse(gojo.path("modelAvailable").asBoolean());
        assertTrue(gojo.path("headAvailable").asBoolean());
        assertTrue(gojo.path("drawAvailable").asBoolean());

        JsonNode zoro = findHero(heroes, 11515);
        assertTrue(zoro.path("modelAvailable").asBoolean());
        assertTrue(zoro.path("headAvailable").asBoolean());
        assertTrue(zoro.path("drawAvailable").asBoolean());

        JsonNode sharedModelHero = findHero(heroes, 12408);
        assertEquals("114071", sharedModelHero.path("modelId").asText());
    }

    private static JsonNode findHero(JsonNode heroes, long originalHeroId) {
        for (JsonNode hero : heroes) {
            if (hero.path("id").asLong() == originalHeroId) {
                return hero;
            }
        }
        fail("Missing original hero ID " + originalHeroId);
        return null;
    }

    private static void assertSpineFiles(Path apkAssetRoot, String model, long originalHeroId) {
        Path spineRoot = apkAssetRoot.resolve("sanim");
        for (String extension : new String[]{"json", "atlas", "png"}) {
            assertTrue(Files.isRegularFile(spineRoot.resolve(model + "." + extension)),
                    "Missing Spine " + extension + " for hero " + originalHeroId
                            + " / model " + model);
        }
    }
}
