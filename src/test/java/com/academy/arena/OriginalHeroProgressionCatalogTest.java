package com.academy.arena;

import com.academy.arena.controller.OriginalHeroProgressionApiController;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;
import org.springframework.web.server.ResponseStatusException;

import java.util.stream.StreamSupport;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroProgressionCatalogTest {

    private final OriginalHeroProgressionCatalog catalog = new OriginalHeroProgressionCatalog(
            new com.fasterxml.jackson.databind.ObjectMapper(), new DefaultResourceLoader());

    @Test
    void resolvesExactOriginalHeroExpAndGoldCostsFromTabHeroExp() {
        var firstLevel = catalog.getHeroLevelCost(1);
        assertEquals(12L, firstLevel.heroExp());
        assertEquals(53L, firstLevel.gold());

        var lastLevel = catalog.getHeroLevelCost(400);
        assertEquals(3_972_847L, lastLevel.heroExp());
        assertEquals(3_869_851L, lastLevel.gold());
    }

    @Test
    void loadsProgressionForAllNinetySevenOriginalHeroes() {
        assertEquals(99, catalog.size());
        assertEquals(41514, catalog.getHero(41514L).path("id").asInt());
        var starModel = catalog.getStarModel(41514L, 5);
        assertEquals(12923L, starModel.attributes().get(18));
        assertEquals(2644L, starModel.attributes().get(19));
        assertEquals(767L, starModel.attributes().get(20));
        assertEquals(731L, starModel.attributes().get(21));
        assertEquals(100, starModel.maxLevel());
    }

    @Test
    void preservesTohkaStarStatsBreakthroughAndStarProgression() {
        JsonNode tohka = catalog.getHero(41514L);
        assertEquals(19, tohka.path("starModels").size());
        assertEquals(7, tohka.path("breakthroughs").size());
        assertEquals(23, tohka.path("starProgression").size());

        JsonNode fiveStar = StreamSupport.stream(tohka.path("starModels").spliterator(), false)
                .filter(row -> row.path("values").get(1).asInt() == 5)
                .findFirst().orElseThrow();
        JsonNode attributes = fiveStar.path("values").get(9);
        assertEquals(12923L, attributes.get(0).get(1).asInt());
        assertEquals(2644L, attributes.get(1).get(1).asInt());
        assertEquals(767L, attributes.get(2).get(1).asInt());
        assertEquals(731L, attributes.get(3).get(1).asInt());

        assertEquals(30, tohka.path("breakthroughs").get(0).path("values").get(2).asInt());
        assertEquals(15000, tohka.path("starProgression").get(5).path("values").get(2).asInt());
    }

    @Test
    void resolvesTypedStarProgressionMultipliersAndRequirements() {
        var sixthStar = catalog.getStarProgression(41514L, 6);
        assertEquals(41514L, sixthStar.originalHeroId());
        assertEquals(41514L, sixthStar.starId());
        assertEquals(6, sixthStar.starLevel());
        assertEquals(15000L, sixthStar.racialLifeMultiple());
        assertEquals(14000L, sixthStar.racialAttackMultiple());
        assertEquals(6, sixthStar.maxBreakLevel());
        assertEquals(145, sixthStar.maxLevel());
        assertEquals(2, sixthStar.attributes().get(0).get(0).asInt());
        assertEquals(200, sixthStar.attributes().get(0).get(1).asInt());
        assertEquals(1, sixthStar.consume1().size());
        assertEquals(4, sixthStar.consume1().get(0).size());
        assertEquals("Tăng trưởng công/HP tăng: 40%/50%", sixthStar.explanation());
        assertThrows(IllegalArgumentException.class,
                () -> catalog.getStarProgression(41514L, 99));
    }

    @Test
    void starProgressionApiReturnsTypedRowsAndNotFoundForMissingLevels() {
        var api = new OriginalHeroProgressionApiController(catalog);
        assertEquals(15000L, api.getStarProgression(41514L, 6).racialLifeMultiple());
        assertThrows(ResponseStatusException.class,
                () -> api.getStarProgression(41514L, 99));
        assertThrows(ResponseStatusException.class,
                () -> api.getStarProgression(-1L, 6));
    }

    @Test
    void resolvesTypedBreakthroughMultipliersAndUnlocksFromOriginalRows() {
        var first = catalog.getBreakthrough(41514L, 0);
        assertEquals(41514L, first.originalHeroId());
        assertEquals(41514L, first.breakId());
        assertEquals(0, first.breakLevel());
        assertEquals(30, first.maxLevel());
        assertEquals(4761L, first.lifeMultiple());
        assertEquals(4761L, first.attackMultiple());
        assertEquals(1, first.unlock());

        var second = catalog.getBreakthrough(41514L, 1);
        assertEquals(40, second.maxLevel());
        assertEquals(5523L, second.lifeMultiple());
        assertEquals(5523L, second.attackMultiple());
        assertEquals(4, second.additionalAttributes().size());
        assertThrows(IllegalArgumentException.class,
                () -> catalog.getBreakthrough(41514L, 99));
    }

    @Test
    void breakthroughApiReturnsTypedRowsAndNotFoundForMissingLevels() {
        var api = new OriginalHeroProgressionApiController(catalog);
        assertEquals(4761L, api.getBreakthrough(41514L, 0).lifeMultiple());
        assertThrows(ResponseStatusException.class,
                () -> api.getBreakthrough(41514L, 99));
        assertThrows(ResponseStatusException.class,
                () -> api.getBreakthrough(-1L, 0));
    }

    @Test
    void typedStarAndBreakthroughResolversCoverAllNinetySevenOriginalHeroes() {
        var roster = new com.academy.arena.domain.catalog.OriginalHeroCatalog(
                new com.fasterxml.jackson.databind.ObjectMapper(), new DefaultResourceLoader());
        for (JsonNode hero : roster.getAllHeroes()) {
            long id = hero.path("id").asLong();
            var firstStar = catalog.getStarProgression(id, 1);
            var firstBreak = catalog.getBreakthrough(id, 0);
            assertEquals(id, firstStar.originalHeroId());
            assertTrue(firstStar.maxLevel() > 0, "missing star max level for " + id);
            assertEquals(id, firstBreak.originalHeroId());
            assertTrue(firstBreak.maxLevel() > 0, "missing breakthrough max level for " + id);
        }
    }

    @Test
    void everyOriginalHeroHasItsDeclaredInitialStarModel() {
        var roster = new com.academy.arena.domain.catalog.OriginalHeroCatalog(
                new com.fasterxml.jackson.databind.ObjectMapper(), new DefaultResourceLoader());
        for (JsonNode hero : roster.getAllHeroes()) {
            long id = hero.path("id").asLong();
            int initialStar = hero.path("initialStar").asInt();
            var model = catalog.getStarModel(id, initialStar);
            var starProgression = catalog.getStarProgression(id, initialStar);
            assertEquals(id, model.originalHeroId(), "wrong star model for " + id);
            assertEquals(initialStar, model.star(), "wrong initial star for " + id);
            assertEquals(initialStar, starProgression.starLevel(), "missing initial star progression for " + id);
        }
    }

    @Test
    void everyInitialStarUnlockMapsToARealCanonicalSkillGroupForAllHeroes() {
        var mapper = new com.fasterxml.jackson.databind.ObjectMapper();
        var loader = new DefaultResourceLoader();
        var roster = new com.academy.arena.domain.catalog.OriginalHeroCatalog(mapper, loader);
        var source = new com.academy.arena.domain.catalog.OriginalHeroSourceCatalog(mapper, loader);

        for (JsonNode hero : roster.getAllHeroes()) {
            long id = hero.path("id").asLong();
            int initialStar = hero.path("initialStar").asInt();
            var progression = catalog.getStarProgression(id, initialStar);
            var groups = source.getBaseProfile(id).skillGroupIds();
            int resolved = 0;

            for (JsonNode unlock : progression.unlock()) {
                int slot = unlock.get(0).asInt() - 1;
                int level = unlock.get(1).asInt();
                if (slot >= 0 && slot < groups.size() && level > 0) {
                    assertTrue(groups.get(slot) > 0, "invalid skill group for hero " + id);
                    assertEquals(1, level, "initial star should unlock skill level 1 for hero " + id);
                    resolved++;
                }
            }
            assertTrue(resolved > 0, "no initial skill unlocks for hero " + id);
        }
    }

    @Test
    void followsOriginalStarAndBreakIdsForGroupedHeroAliases() {
        JsonNode alias = catalog.getHero(12408L);
        assertEquals(14406, alias.path("starId").asInt());
        assertEquals(14406, alias.path("breakId").asInt());
        assertEquals(14406, alias.path("starModels").get(0).path("values").get(0).asInt());
        assertEquals(14406, alias.path("breakthroughs").get(0).path("values").get(0).asInt());
    }

    @Test
    void exposesOriginalAttributeAndLevelTables() {
        JsonNode tables = catalog.getSharedTables();
        JsonNode hp = StreamSupport.stream(tables.path("attributeDefinitions").spliterator(), false)
                .filter(row -> row.path("id").asInt() == 18)
                .findFirst().orElseThrow();
        assertEquals("HP", hp.path("values").get(0).asText());
        assertEquals("HP", catalog.getAttributeName(18));
        assertEquals("Công", catalog.getAttributeName(19));
        assertEquals("Thủ", catalog.getAttributeName(20));
        assertEquals("Tốc Độ", catalog.getAttributeName(21));
        assertEquals("", catalog.getAttributeName(-1));
        assertEquals(10, tables.path("heroMaxLevels").size());
        assertEquals(400, tables.path("heroExpLevels").size());
    }

    @Test
    void progressionApiReturnsSourceRowsAndNotFoundForUnknownHero() {
        var api = new OriginalHeroProgressionApiController(catalog);
        assertEquals(41514, api.getHeroProgression(41514L).path("id").asInt());
        assertThrows(ResponseStatusException.class, () -> api.getHeroProgression(-1L));
        var starModel = api.getStarModel(41514L, 5);
        assertEquals(12923L, starModel.attributes().get(18));
        assertThrows(ResponseStatusException.class, () -> api.getStarModel(41514L, 99));
        assertEquals(51, api.getSharedTables().path("attributeDefinitions").size());
    }
}
