package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.controller.OriginalHeroApiController;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroCatalogTest {

    private final ObjectMapper mapper = new ObjectMapper();
    private final DefaultResourceLoader resourceLoader = new DefaultResourceLoader();
    private final OriginalHeroCatalog catalog = new OriginalHeroCatalog(mapper, resourceLoader);
    private final OriginalHeroSourceCatalog sourceCatalog = new OriginalHeroSourceCatalog(mapper, resourceLoader);
    private final OriginalEquipmentCatalog equipmentCatalog = new OriginalEquipmentCatalog(mapper, resourceLoader);

    private OriginalHeroApiController api() {
        return new OriginalHeroApiController(catalog, sourceCatalog, equipmentCatalog, null, null, null, null);
    }

    @Test
    void loadsAllNinetySevenOriginalHeroesWithoutLegacyTemplateAliases() {
        assertEquals(99, catalog.size());
        assertTrue(catalog.contains(41514L));

        var tohka = catalog.getHero(41514L);
        assertEquals("Yatogami Tohka", tohka.path("name").asText());
        assertEquals("Yatogami Tohka", tohka.path("originalName").asText());
        assertEquals("415141", tohka.path("modelId").asText());
        assertEquals(4, tohka.path("skills").size());

        assertThrows(IllegalArgumentException.class, () -> catalog.getHero(-1L));
    }

    @Test
    void distinguishesNinetyFivePlayableHeroesFromPlaceholderAndNpcCatalogEntries() {
        assertEquals(97, catalog.getAllHeroes().stream()
                .filter(hero -> hero.path("playable").asBoolean()).count());
        for (var hero : catalog.getAllHeroes()) {
            assertTrue(hero.path("playable").isBoolean(),
                    "Every canonical entry must explicitly declare playable status: " + hero.path("id"));
            if (!hero.path("playable").asBoolean()) {
                assertFalse(hero.path("playableKind").asText().isBlank(),
                        "Every non-playable entry must declare its classification: " + hero.path("id"));
            }
        }
        assertFalse(catalog.getHero(12408L).path("playable").asBoolean());
        assertEquals("placeholder", catalog.getHero(12408L).path("playableKind").asText());
        assertFalse(catalog.getHero(52512L).path("playable").asBoolean());
        assertEquals("npc", catalog.getHero(52512L).path("playableKind").asText());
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
    void everyOriginalHeroHasResolvedSourceSkillNamesAndDescriptions() {
        for (var hero : catalog.getAllHeroes()) {
            assertTrue(hero.path("skills").isArray());
            for (var skill : hero.path("skills")) {
                assertTrue(skill.path("id").asLong() > 0, "missing skill reference for hero " + hero.path("id"));
                assertTrue(skill.path("groupId").asLong() > 0, "missing canonical skill group for hero " + hero.path("id"));
                assertFalse(skill.path("name").asText().isBlank(), "missing skill name for hero " + hero.path("id"));
                assertFalse(skill.path("description").asText().isBlank(),
                        "missing skill description for hero " + hero.path("id"));
                assertTrue(skill.path("iconAvailable").asBoolean(),
                        "missing skill icon for hero " + hero.path("id"));
            }
        }

        var boss = catalog.getHero(52512L);
        assertEquals("Huyết thống Long tộc", boss.path("skills").get(0).path("name").asText());
        assertEquals("Trăm Nghìn Vụ Nổ", boss.path("skills").get(1).path("name").asText());
        assertTrue(boss.path("skills").get(0).path("iconAvailable").asBoolean());
        assertTrue(boss.path("skills").get(1).path("iconAvailable").asBoolean());
    }

    @Test
    void originalHeroApiExposesOnlyTheCanonicalNinetySevenEntryRoster() {
        var roster = api().getRoster(null, null, null, null);

        assertEquals(1, roster.schemaVersion());
        assertEquals(99, roster.heroCount());
        assertEquals(99, roster.heroes().size());
        assertTrue(roster.heroes().stream().anyMatch(hero -> hero.path("id").asLong() == 41514L));
        assertFalse(roster.heroes().stream().anyMatch(hero -> hero.path("name").asText().equalsIgnoreCase("Kael")));
    }

    @Test
    void originalHeroCatalogFiltersByOriginalNameAndApkMetadata() {
        var tohka = catalog.searchHeroes("tohka", 4, 1, 17);
        assertEquals(1, tohka.size());
        assertEquals(41514L, tohka.get(0).path("id").asLong());

        assertTrue(catalog.searchHeroes("tohka", 1, null, null).isEmpty());
        assertEquals(99, catalog.searchHeroes(" ", null, null, null).size());
        assertEquals(1, catalog.searchHeroes(null, null, null, 17).stream()
                .filter(hero -> hero.path("id").asLong() == 41514L).count());
    }

    @Test
    void originalHeroApiFiltersRosterWithoutChangingSourceIdentity() {
        var filtered = api().getRoster("Tohka", 4, 1, 17);

        assertEquals(1, filtered.heroCount());
        assertEquals(41514L, filtered.heroes().get(0).path("id").asLong());
        assertEquals("415141", filtered.heroes().get(0).path("modelId").asText());
    }

    @Test
    void originalHeroApiReturnsTheExactSourceModelAndSkillIdentity() {
        var tohka = api().getHero(41514L);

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
