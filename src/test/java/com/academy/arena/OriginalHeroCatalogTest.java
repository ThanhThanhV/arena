package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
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
        assertEquals("Yatogami Tohka", tohka.path("originalName").asText());
        assertEquals("415141", tohka.path("modelId").asText());
        assertEquals(4, tohka.path("skills").size());

        assertThrows(IllegalArgumentException.class, () -> catalog.getHero(-1L));
    }

    @Test
    void returnsDefensiveCopiesOfCatalogEntries() {
        var first = catalog.getHero(41514L);
        first.put("name", "modified");
        assertNotEquals("modified", catalog.getHero(41514L).path("name").asText());
    }
}
