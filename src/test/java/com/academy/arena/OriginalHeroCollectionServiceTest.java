package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.service.OriginalHeroCollectionService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class OriginalHeroCollectionServiceTest {

    @Test
    void exposesCanonicalOwnershipWithoutPrototypeProgressionFields() throws Exception {
        var mapper = new ObjectMapper();
        var catalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(HeroInstanceRepository.class);

        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);

        var ownedOriginalHero = new HeroInstance();
        ownedOriginalHero.setId(901L);
        ownedOriginalHero.setPlayerId(77L);
        ownedOriginalHero.setOriginalHeroId(41514L);
        ownedOriginalHero.setTemplateCode("LEGACY_KAEL");
        ownedOriginalHero.setLevel(99);
        ownedOriginalHero.setTier(8);
        ownedOriginalHero.setStars(5);
        ownedOriginalHero.setShards(12345);

        var prototypeOnly = new HeroInstance();
        prototypeOnly.setId(902L);
        prototypeOnly.setPlayerId(77L);
        prototypeOnly.setTemplateCode("LEGACY_AEGIS");
        prototypeOnly.setLevel(50);

        when(repository.findByPlayerIdOrderByIdAsc(77L))
                .thenReturn(List.of(ownedOriginalHero, prototypeOnly));

        var service = new OriginalHeroCollectionService(catalog, bootstrap, repository);
        var collection = service.getCollection();

        assertEquals(2, collection.schemaVersion());
        assertEquals(97, collection.totalHeroes());
        assertEquals(1, collection.ownedHeroes());

        var tohka = collection.heroes().stream()
                .filter(entry -> entry.originalHeroId() == 41514L)
                .findFirst().orElseThrow();
        assertTrue(tohka.owned());
        assertEquals(1, tohka.instances().size());
        assertEquals(901L, tohka.instances().getFirst().instanceId());

        String json = mapper.writeValueAsString(collection);
        assertFalse(json.contains("\"level\""));
        assertFalse(json.contains("\"tier\""));
        assertFalse(json.contains("\"stars\""));
        assertFalse(json.contains("\"shards\""));
        assertFalse(json.contains("\"skinCode\""));
        assertFalse(json.contains("LEGACY_KAEL"));
        assertFalse(json.contains("LEGACY_AEGIS"));
    }
}
