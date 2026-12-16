package com.academy.arena;

import com.academy.arena.controller.OriginalHeroSourceApiController;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;
import org.springframework.web.server.ResponseStatusException;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;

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
    void resolvesBossGuildSkillsUsingReferencedTableKeysAndCanonicalGroupIds() {
        var boss = catalog.getHero(52512L);
        assertEquals(12001, boss.path("normalAttack").path("groupId").asInt());
        assertEquals(120011, boss.path("normalAttack").path("referenceId").asInt());
        assertEquals(1, boss.path("normalAttack").path("levels").size());
        assertEquals(2, boss.path("skills").size());
        assertEquals(12002, boss.path("skills").get(0).path("groupId").asInt());
        assertEquals(120021, boss.path("skills").get(0).path("referenceId").asInt());
        assertEquals(1, boss.path("skills").get(0).path("levels").size());
        assertEquals(12003, boss.path("skills").get(1).path("groupId").asInt());
        assertEquals(120031, boss.path("skills").get(1).path("referenceId").asInt());
        assertEquals(1, boss.path("skills").get(1).path("levels").size());

        var passive = catalog.getSkillLevel(52512L, 12002L, 1);
        assertEquals("Huyết thống Long tộc", passive.name());
        assertEquals(java.util.List.of(32), passive.scriptOperatorIds());
        var active = catalog.getSkillLevel(52512L, 12003L, 1);
        assertEquals("Trăm Nghìn Vụ Nổ", active.name());
        assertEquals(java.util.List.of(19), active.scriptOperatorIds());
        assertEquals(52512, boss.path("id").asInt());
    }

    @Test
    void exposesTypedSourceBaseProfileWithoutTreatingItAsFinalCombatStats() {
        var tohka = catalog.getBaseProfile(41514L);

        assertEquals(41514L, tohka.originalHeroId());
        assertEquals("Yatogami Tohka", tohka.name());
        assertEquals(4, tohka.race());
        assertEquals(1, tohka.type());
        assertEquals(41514L, tohka.heroGroupId());
        assertEquals(5, tohka.initialStar());
        assertEquals(41514L, tohka.starId());
        assertEquals(41514L, tohka.breakId());
        assertEquals(415140L, tohka.normalAttackGroupId());
        assertEquals(List.of(415141L, 415142L, 415143L, 415144L), tohka.skillGroupIds());
        assertEquals(1_113_900L, tohka.racialLife());
        assertEquals(228_200L, tohka.racialAttack());
        assertEquals(63_800L, tohka.racialDefense());
        assertEquals(57_600L, tohka.racialSpeed());
        assertEquals(784L, tohka.initialAttributes().get(2));
        assertEquals(162L, tohka.initialAttributes().get(3));
        assertEquals(49L, tohka.initialAttributes().get(4));
        assertEquals(105L, tohka.initialAttributes().get(5));
        assertEquals(17, tohka.quality());
        assertTrue(tohka.coreHero());
        assertThrows(IllegalArgumentException.class, () -> catalog.getBaseProfile(-1L));
    }

    @Test
    void allNinetySevenHeroesHaveTypedBaseProfilesAndSourceIdentityLinks() {
        var roster = new com.academy.arena.domain.catalog.OriginalHeroCatalog(
                new ObjectMapper(), new DefaultResourceLoader());
        for (var hero : roster.getAllHeroes()) {
            long id = hero.path("id").asLong();
            var profile = catalog.getBaseProfile(id);
            assertEquals(id, profile.originalHeroId());
            assertTrue(profile.racialLife() > 0, "missing racial life for " + id);
            assertTrue(profile.racialAttack() > 0, "missing racial attack for " + id);
            assertTrue(profile.racialDefense() > 0, "missing racial defense for " + id);
            assertTrue(profile.racialSpeed() > 0, "missing racial speed for " + id);
            assertTrue(profile.starId() > 0, "missing star ID for " + id);
            assertTrue(profile.breakId() > 0, "missing break ID for " + id);
            assertFalse(profile.skillGroupIds().isEmpty(), "missing skill IDs for " + id);
        }
    }

    @Test
    void resolvesTohkaOriginalUltimateAtEachSkillLevel() {
        var levelOne = catalog.getSkillLevel(41514L, 415143L, 1);
        var levelEight = catalog.getSkillLevel(41514L, 415143L, 8);

        assertEquals("Halvanhelev", levelOne.name());
        assertEquals(java.util.List.of(76), levelOne.scriptOperatorIds());
        assertEquals(1, levelOne.hurtType());
        assertTrue(levelOne.description().contains("161%"));
        assertTrue(levelEight.description().contains("263%"));
        assertEquals(3, levelOne.cooldown());
        assertEquals(java.util.List.of(76), levelEight.scriptOperatorIds());
        assertEquals(java.util.List.of(37, 19), catalog.getSkillLevel(41514L, 415141L, 1).scriptOperatorIds());
        assertEquals(java.util.List.of(32, 37), catalog.getSkillLevel(41514L, 415142L, 1).scriptOperatorIds());
        assertEquals(java.util.List.of(2), catalog.getSkillLevel(41514L, 415140L, 1).scriptOperatorIds());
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

    @Test
    void catalogIdentityAndGameplayReferencesMatchTheOriginalTabHeroRowsForAllNinetySevenHeroes() {
        var displayCatalog = new OriginalHeroCatalog(new ObjectMapper(), new DefaultResourceLoader());

        for (var hero : displayCatalog.getAllHeroes()) {
            long id = hero.path("id").asLong();
            var source = catalog.getBaseProfile(id);

            assertEquals(source.originalHeroId(), id, "original hero ID mismatch: " + id);
            assertEquals(source.name(), hero.path("originalName").asText(), "source name mismatch: " + id);
            assertEquals(source.description(), hero.path("originalDescription").asText(), "description mismatch: " + id);
            assertEquals(source.race(), hero.path("race").asInt(), "race mismatch: " + id);
            assertEquals(source.type(), hero.path("type").asInt(), "type mismatch: " + id);
            assertEquals(source.typeDescription(), hero.path("typeInfo").asText(), "type description mismatch: " + id);
            assertEquals(source.heroGroupId(), hero.path("heroGroup").asLong(), "hero group mismatch: " + id);
            assertEquals(source.initialStar(), hero.path("initialStar").asInt(), "initial star mismatch: " + id);
            assertEquals(source.quality(), hero.path("quality").asInt(), "quality mismatch: " + id);
            assertEquals(source.sequence(), hero.path("sequence").asLong(), "sequence mismatch: " + id);
            assertEquals(source.coreHero(), hero.path("isCoreHero").asInt() == 1, "core hero mismatch: " + id);
            assertEquals(source.normalAttackReferenceId(), hero.path("normalAttackId").asLong(),
                    "normal attack reference mismatch: " + id);

            var skillIds = new java.util.ArrayList<Long>();
            hero.path("skillIds").forEach(value -> skillIds.add(value.asLong()));
            assertEquals(source.skillReferenceIds(), skillIds, "skill reference mapping mismatch: " + id);
            assertEquals(source.skillGroupIds(), catalog.getHero(id).path("skills").findValuesAsText("groupId")
                    .stream().map(Long::parseLong).toList(), "canonical skill group mismatch: " + id);

            assertFalse(skillIds.isEmpty(), "missing source skill group: " + id);
            assertEquals(Long.toString(skillIds.get(0)), hero.path("modelId").asText(),
                    "default model must resolve from the original first skill/model group: " + id);
        }
    }
}
