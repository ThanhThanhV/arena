package com.academy.arena;

import com.academy.arena.controller.OriginalHeroSourceApiController;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;
import org.springframework.web.server.ResponseStatusException;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroSourceCatalogTest {

    private final OriginalHeroSourceCatalog catalog = new OriginalHeroSourceCatalog(
            new ObjectMapper(), new DefaultResourceLoader());

    @Test
    void loadsSourceRowsForAllNinetySevenOriginalHeroes() {
        assertEquals(97, catalog.size());
        assertTrue(catalog.contains(41514L));
        assertFalse(catalog.contains(999999L));
        assertEquals(14406, catalog.getHero(12408L).path("source").path("HeroGroup").asInt());
    }

    @Test
    void preservesTohkaOriginalBaseAttributesAndAllSkillLevels() {
        var tohka = catalog.getHero(41514L);
        var source = tohka.path("source");

        assertEquals(1113900, source.path("RacialLife").asInt());
        assertEquals(228200, source.path("RacialAtt").asInt());
        assertEquals(63800, source.path("RacialDef").asInt());
        assertEquals(57600, source.path("RacialSpeed").asInt());
        assertEquals(415140, source.path("NormalAttID").asInt());
        assertEquals(4, tohka.path("skills").size());

        var ultimate = tohka.path("skills").get(2);
        assertEquals(415143, ultimate.path("groupId").asInt());
        assertEquals(8, ultimate.path("levels").size());
        assertTrue(ultimate.path("levels").get(7).path("values").get(14).asText().contains("263%"));
        assertEquals("Halvanhelev", ultimate.path("levels").get(0).path("values").get(18).asText());
    }

    @Test
    void recordsTheTwoSourceSkillGroupsThatAreAbsentForBossGuild() {
        var boss = catalog.getHero(52512L);
        assertEquals(120011, boss.path("normalAttack").path("groupId").asInt());
        assertTrue(boss.path("normalAttack").path("levels").isEmpty());
        assertEquals(2, boss.path("skills").size());
        assertTrue(boss.path("skills").get(0).path("levels").isEmpty());
        assertTrue(boss.path("skills").get(1).path("levels").isEmpty());
        assertEquals(52512, boss.path("id").asInt());
    }

    @Test
    void resolvesTohkaOriginalUltimateAtEachSkillLevel() {
        var levelOne = catalog.getSkillLevel(41514L, 415143L, 1);
        var levelEight = catalog.getSkillLevel(41514L, 415143L, 8);

        assertEquals("Halvanhelev", levelOne.name());
        assertEquals(1, levelOne.hurtType());
        assertTrue(levelOne.description().contains("161%"));
        assertTrue(levelEight.description().contains("263%"));
        assertEquals(3, levelOne.cooldown());
        assertThrows(IllegalArgumentException.class,
                () -> catalog.getSkillLevel(41514L, 415143L, 9));
    }

    @Test
    void sourceDataApiReturnsRawDataAndRejectsUnknownIds() {
        var api = new OriginalHeroSourceApiController(catalog);
        var tohka = api.getSourceData(41514L);

        assertEquals(41514, tohka.path("id").asInt());
        assertEquals(1113900, tohka.path("source").path("RacialLife").asInt());
        assertEquals("Sandalphon", api.getSkillLevel(41514L, 415141L, 1).name());
        assertThrows(ResponseStatusException.class, () -> api.getSourceData(-1L));
        assertThrows(ResponseStatusException.class, () -> api.getSkillLevel(41514L, 415143L, 99));
    }

    @Test
    void returnsDefensiveCopiesOfRawSourceData() {
        var first = catalog.getHero(41514L);
        ((com.fasterxml.jackson.databind.node.ObjectNode) first.path("source"))
                .put("s_Name", "tampered");
        assertEquals("Yatogami Tohka",
                catalog.getHero(41514L).path("source").path("s_Name").asText());
    }
}
