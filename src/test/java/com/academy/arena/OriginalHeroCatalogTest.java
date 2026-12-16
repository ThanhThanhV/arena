package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.controller.OriginalHeroApiController;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroCatalogTest {

    private final OriginalHeroCatalog catalog = new OriginalHeroCatalog(
            new ObjectMapper(), new DefaultResourceLoader());

    @Test
    void loadsAllNinetySevenOriginalHeroesWithoutLegacyTemplateAliases() {
        assertEquals(97, catalog.size());
        assertTrue(catalog.contains(41514L));

        var tohka = catalog.getHero(41514L);
        assertEquals("Yatogami Tohka", tohka.path("name").asText());
        assertEquals("Yatogami Tohka", tohka.path("originalName").asText());
        assertEquals("415141", tohka.path("modelId").asText());
        assertEquals(4, tohka.path("skills").size());

        assertThrows(IllegalArgumentException.class, () -> catalog.getHero(-1L));
    }

    @Test
    void everyEntryHasCanonicalIdentityAndExplicitModelAvailability() {
        for (var hero : catalog.getAllHeroes()) {
            assertTrue(hero.path("id").asLong() > 0);
            assertFalse(hero.path("name").asText().isBlank());
            assertFalse(hero.path("originalName").asText().isBlank());
            assertFalse(hero.path("modelId").asText().isBlank());
            assertTrue(hero.path("skills").isArray());
            assertTrue(hero.path("skillIds").isArray());
            assertTrue(hero.path("modelAvailable").isBoolean());
        }

        assertFalse(catalog.getHero(52512L).path("modelAvailable").asBoolean());
        assertFalse(catalog.getHero(52517L).path("modelAvailable").asBoolean());
    }

    @Test
    void originalHeroApiExposesOnlyTheCanonicalNinetySevenEntryRoster() {
        var api = new OriginalHeroApiController(catalog, null);

        var roster = api.getRoster(null, null, null, null);

        assertEquals(1, roster.schemaVersion());
        assertEquals(97, roster.heroCount());
        assertEquals(97, roster.heroes().size());
        assertTrue(roster.heroes().stream().anyMatch(hero -> hero.path("id").asLong() == 41514L));
        assertFalse(roster.heroes().stream().anyMatch(hero -> hero.path("name").asText().equalsIgnoreCase("Kael")));
    }

    @Test
    void originalHeroCatalogFiltersByOriginalNameAndApkMetadata() {
        var tohka = catalog.searchHeroes("tohka", 4, 1, 17);
        assertEquals(1, tohka.size());
        assertEquals(41514L, tohka.get(0).path("id").asLong());

        assertTrue(catalog.searchHeroes("tohka", 1, null, null).isEmpty());
        assertEquals(97, catalog.searchHeroes(" ", null, null, null).size());
        assertEquals(1, catalog.searchHeroes(null, null, null, 17).stream()
                .filter(hero -> hero.path("id").asLong() == 41514L).count());
    }

    @Test
    void originalHeroApiFiltersRosterWithoutChangingSourceIdentity() {
        var api = new OriginalHeroApiController(catalog, null);
        var filtered = api.getRoster("Tohka", 4, 1, 17);

        assertEquals(1, filtered.heroCount());
        assertEquals(41514L, filtered.heroes().get(0).path("id").asLong());
        assertEquals("415141", filtered.heroes().get(0).path("modelId").asText());
    }

    @Test
    void originalHeroApiReturnsTheExactSourceModelAndSkillIdentity() {
        var api = new OriginalHeroApiController(catalog, null);

        var tohka = api.getHero(41514L);

        assertEquals(41514L, tohka.path("id").asLong());
        assertEquals("415141", tohka.path("modelId").asText());
        assertEquals(4, tohka.path("skills").size());
    }

    @Test
    void returnsDefensiveCopiesOfCatalogEntries() {
        var first = catalog.getHero(41514L);
        ((ObjectNode) first).put("name", "modified");
        assertNotEquals("modified", catalog.getHero(41514L).path("name").asText());
    }
}
