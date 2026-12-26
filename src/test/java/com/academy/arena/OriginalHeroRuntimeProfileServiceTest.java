package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.service.OriginalHeroRuntimeProfileService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroRuntimeProfileServiceTest {

    private final ObjectMapper mapper = new ObjectMapper();
    private final OriginalHeroRuntimeProfileService service = new OriginalHeroRuntimeProfileService(
            new OriginalHeroCatalog(mapper, new DefaultResourceLoader()),
            new OriginalHeroSourceCatalog(mapper, new DefaultResourceLoader())
    );

    @Test
    void exposesAllNinetySevenOriginalProfilesWithoutPrototypeEnums() {
        var profiles = service.getAll();

        assertEquals(99, profiles.size());
        assertTrue(profiles.stream().anyMatch(profile -> profile.originalHeroId() == 41514L));
        assertTrue(profiles.stream().allMatch(profile -> profile.modelId() != null
                && !profile.modelId().isBlank()));
    }

    @Test
    void keepsTohkaIdentityModelAndSourceSkillGroupsTogether() {
        var tohka = service.get(41514L);

        assertEquals("Yatogami Tohka", tohka.name());
        assertEquals("Yatogami Tohka", tohka.originalName());
        assertEquals(17, tohka.quality());
        assertEquals(5, tohka.initialStar());
        assertEquals(4, tohka.race());
        assertEquals(1, tohka.type());
        assertEquals(415140L, tohka.normalAttackGroupId());
        assertEquals(java.util.List.of(415141L, 415142L, 415143L, 415144L),
                tohka.skillGroupIds());
        assertEquals("415141", tohka.modelId());
        assertTrue(tohka.modelAvailable());
        assertTrue(tohka.headAvailable());
        assertTrue(tohka.drawAvailable());
    }

    @Test
    void preservesExplicitMissingVisualAssetState() {
        var profile = service.get(52512L);

        assertFalse(profile.modelAvailable());
        assertEquals("120021", profile.modelId());
    }

    @Test
    void resolvesBossGuildSkillReferencesToActualTabSkillGroups() {
        var boss = service.get(52512L);

        assertEquals(12001L, boss.normalAttackGroupId());
        assertEquals(120011L, boss.normalAttackReferenceId());
        assertEquals(java.util.List.of(12002L, 12003L), boss.skillGroupIds());
        assertEquals(java.util.List.of(120021L, 120031L), boss.skillReferenceIds());
        assertEquals("120021", boss.modelId());
    }

    @Test
    void rejectsUnknownOriginalHeroIds() {
        assertThrows(IllegalArgumentException.class, () -> service.get(-1L));
    }
}
