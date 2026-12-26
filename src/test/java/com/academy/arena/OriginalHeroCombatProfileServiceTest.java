package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;

class OriginalHeroCombatProfileServiceTest {

    private final ObjectMapper mapper = new ObjectMapper();
    private final OriginalHeroCatalog heroes = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
    private final OriginalHeroSourceCatalog source = new OriginalHeroSourceCatalog(mapper, new DefaultResourceLoader());
    private final OriginalHeroProgressionCatalog progression =
            new OriginalHeroProgressionCatalog(mapper, new DefaultResourceLoader());

    private OriginalHeroCombatProfileService service() {
        return new OriginalHeroCombatProfileService(heroes, source, progression,
                mock(PlayerBootstrapService.class), mock(OriginalHeroInstanceRepository.class));
    }

    @Test
    void buildsSourceBackedProfilesForAllNinetySevenHeroes() {
        var profiles = service().getAll();

        assertEquals(99, profiles.size());
        assertTrue(profiles.stream().allMatch(profile -> profile.normalAttack() != null));
        assertTrue(profiles.stream().allMatch(profile ->
                profile.skills().size() == profile.base().skillGroupIds().size()));
    }

    @Test
    void keepsTohkaSkillGroupsReferencesAndOriginalScripts() {
        var profile = service().getDefaultProfile(41514L);

        assertEquals(41514L, profile.originalHeroId());
        assertEquals(415140L, profile.normalAttack().groupId());
        assertEquals(4, profile.skills().size());
        assertEquals(415141L, profile.skills().get(0).groupId());
        assertEquals(415141L, profile.skills().get(0).referenceId());
        assertTrue(profile.skills().get(0).unlocked());
        assertNotNull(profile.skills().get(0).sourceSkill());
        assertFalse(profile.skills().get(0).sourceSkill().script().isBlank());
    }

    @Test
    void keepsSkillSlotsBoundToTheirOriginalUnlockState() {
        var profiles = service().getAll();
        assertTrue(profiles.stream().flatMap(profile -> profile.skills().stream())
                .allMatch(slot -> slot.unlocked()
                        ? slot.unlockedLevel() > 0 && slot.sourceSkill() != null
                        : slot.unlockedLevel() == 0 && slot.sourceSkill() == null));
    }
}
