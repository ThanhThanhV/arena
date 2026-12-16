package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.HashSet;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroSourceCatalogTest {

    private OriginalHeroSourceCatalog catalog;

    @BeforeEach
    void setUp() {
        catalog = new OriginalHeroSourceCatalog(new ObjectMapper(), new DefaultResourceLoader());
    }

    @Test
    void exposesExactlyNinetySevenCanonicalProfilesInStableSourceOrder() {
        var profiles = catalog.getAllBaseProfiles();
        var ids = catalog.getOriginalHeroIds();

        assertEquals(97, catalog.size());
        assertEquals(97, profiles.size());
        assertEquals(97, ids.size());
        assertEquals(97, new HashSet<>(ids).size());
        assertEquals(ids, profiles.stream().map(OriginalHeroBaseProfile::originalHeroId).toList());
    }

    @Test
    void exposesTohkaFromOriginalApkIdentityAndSkillGroups() {
        OriginalHeroBaseProfile tohka = catalog.getBaseProfile(41514L);

        assertEquals("Yatogami Tohka", tohka.name());
        assertEquals(41514L, tohka.originalHeroId());
        assertEquals(415140L, tohka.normalAttackGroupId());
        assertEquals(java.util.List.of(415141L, 415142L, 415143L, 415144L), tohka.skillGroupIds());

        OriginalHeroSkillLevel skill = catalog.getSkillLevel(41514L, 415141L, 1);
        assertEquals(415141L, skill.groupId());
        assertEquals(1, skill.level());
        assertEquals(java.util.List.of(37, 19), skill.scriptOperatorIds());
    }


    @Test
    void exposesOriginalEquipmentAndRuneSlotRequirements() {
        OriginalHeroBaseProfile tohka = catalog.getBaseProfile(41514L);
        assertEquals(java.util.List.of(4001, 4002, 4003, 4004), tohka.equipmentTypes());
        assertEquals(2, tohka.runeSlots().size());
        assertEquals(new OriginalHeroBaseProfile.RuneSlot(1, 7001, 100, 0), tohka.runeSlots().get(0));
        assertEquals(new OriginalHeroBaseProfile.RuneSlot(2, 7001, 0, 7), tohka.runeSlots().get(1));

        OriginalHeroBaseProfile alex = catalog.getBaseProfile(11202L);
        assertEquals(java.util.List.of(4001, 4002, 4003, 4004), alex.equipmentTypes());
        assertTrue(alex.runeSlots().isEmpty());
    }

    @Test
    void separatesBossGuildTabHeroReferencesFromSkillGroupIds() {
        OriginalHeroBaseProfile boss = catalog.getBaseProfile(52512L);

        assertEquals(12001L, boss.normalAttackGroupId());
        assertEquals(120011L, boss.normalAttackReferenceId());
        assertEquals(java.util.List.of(12002L, 12003L), boss.skillGroupIds());
        assertEquals(java.util.List.of(120021L, 120031L), boss.skillReferenceIds());

        OriginalHeroSkillLevel passive = catalog.getSkillLevel(52512L, 12002L, 1);
        assertEquals(12002L, passive.groupId());
        assertEquals("Huyết thống Long tộc", passive.name());
        OriginalHeroSkillLevel active = catalog.getSkillLevel(52512L, 12003L, 1);
        assertEquals(12003L, active.groupId());
        assertEquals("Trăm Nghìn Vụ Nổ", active.name());
    }

    @Test
    void returnsDefensiveCopiesOfRawHeroRows() {
        var first = catalog.getHero(41514L);
        ((ObjectNode) first.path("source")).put("s_Name", "Prototype alias");

        assertEquals("Yatogami Tohka", catalog.getHero(41514L).path("source").path("s_Name").asText());
    }

    @Test
    void rejectsUnknownOriginalHeroIds() {
        assertThrows(IllegalArgumentException.class, () -> catalog.getBaseProfile(-1L));
        assertThrows(IllegalArgumentException.class, () -> catalog.getHero(999999L));
    }

    @Test
    void exposesImmutableRosterCollections() {
        assertThrows(UnsupportedOperationException.class, () -> catalog.getOriginalHeroIds().add(999999L));
        assertThrows(UnsupportedOperationException.class, () -> catalog.getAllBaseProfiles().clear());
    }
}
