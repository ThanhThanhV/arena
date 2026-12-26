package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalHeroCollectionService;
import com.academy.arena.service.OriginalHeroAcquisitionService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class OriginalHeroCollectionServiceTest {

    @Test
    void grantsTheFixedTutorialHeroWhenTheOriginalRosterIsEmpty() throws Exception {
        var mapper = new ObjectMapper();
        var catalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var acquisition = mock(OriginalHeroAcquisitionService.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);

        var starter = new OriginalHeroInstance();
        starter.setId(902L);
        starter.setPlayerId(77L);
        starter.setOriginalHeroId(41514L);
        starter.setLevel(1);
        starter.setBreakthrough(0);
        starter.setStars(5);
        starter.setShards(0);
        when(repository.getCollectionRevision(77L))
                .thenReturn(List.<Object[]>of(new Object[]{0L, 0L, 0L}), List.<Object[]>of(new Object[]{1L, 0L, 902L}));
        when(repository.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(starter));

        var service = new OriginalHeroCollectionService(catalog, bootstrap, repository, acquisition);
        var collection = service.getCollection();

        verify(acquisition).grantTutorialFirstSummon();
        assertEquals(1, collection.ownedHeroes());
        assertTrue(collection.heroes().stream()
                .filter(hero -> hero.originalHeroId() == 41514L)
                .findFirst().orElseThrow().owned());
    }

    @Test
    void exposesOnlyCanonicalOwnedInstancesAcrossAllNinetySevenHeroes() throws Exception {
        var mapper = new ObjectMapper();
        var catalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var acquisition = mock(OriginalHeroAcquisitionService.class);

        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);

        var tohka = new OriginalHeroInstance();
        tohka.setId(901L);
        tohka.setPlayerId(77L);
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(1);
        tohka.setBreakthrough(0);
        tohka.setStars(5);
        tohka.setShards(0);
        when(repository.getCollectionRevision(77L))
                .thenReturn(List.<Object[]>of(new Object[]{1L, 0L, 901L}), List.<Object[]>of(new Object[]{1L, 0L, 901L}));
        when(repository.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(tohka));

        var service = new OriginalHeroCollectionService(catalog, bootstrap, repository, acquisition);
        var collection = service.getCollection();
        var cachedCollection = service.getCollection();

        assertSame(collection, cachedCollection);
        verify(repository, times(1)).findByPlayerIdOrderByIdAsc(77L);
        assertEquals(3, collection.schemaVersion());
        assertEquals(99, collection.totalHeroes());
        assertEquals(1, collection.ownedHeroes());
        var entry = collection.heroes().stream()
                .filter(hero -> hero.originalHeroId() == 41514L)
                .findFirst().orElseThrow();
        assertTrue(entry.owned());
        assertEquals(901L, entry.instances().getFirst().instanceId());
        verify(acquisition, never()).grantTutorialFirstSummon();

        String json = mapper.writeValueAsString(collection);
        assertFalse(json.contains("LEGACY_"));
        assertFalse(json.contains("\"templateCode\""));
    }

    @Test
    void rebuildsCollectionWhenEntityVersionFingerprintChanges() throws Exception {
        var mapper = new ObjectMapper();
        var catalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var acquisition = mock(OriginalHeroAcquisitionService.class);
        var player = new PlayerProfile();
        player.setId(88L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);

        var tohka = new OriginalHeroInstance();
        tohka.setId(901L);
        tohka.setPlayerId(88L);
        tohka.setOriginalHeroId(41514L);
        tohka.setLevel(1);
        tohka.setBreakthrough(0);
        tohka.setStars(5);
        tohka.setShards(0);
        when(repository.getCollectionRevision(88L))
                .thenReturn(List.<Object[]>of(new Object[]{1L, 1L, 901L}), List.<Object[]>of(new Object[]{1L, 2L, 901L}));
        when(repository.findByPlayerIdOrderByIdAsc(88L)).thenReturn(List.of(tohka));

        var service = new OriginalHeroCollectionService(catalog, bootstrap, repository, acquisition);
        var first = service.getCollection();
        var second = service.getCollection();

        assertNotSame(first, second);
        verify(repository, times(2)).findByPlayerIdOrderByIdAsc(88L);
    }
}
