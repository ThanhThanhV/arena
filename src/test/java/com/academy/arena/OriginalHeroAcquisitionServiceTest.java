package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalHeroAcquisitionService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class OriginalHeroAcquisitionServiceTest {

    @Test
    void grantsOnlyTheFixedTutorialHeroAndUsesCanonicalIdentity() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var heroCatalog = new OriginalHeroCatalog(mapper, loader);
        var summonCatalog = new OriginalHeroSummonCatalog(mapper, loader, heroCatalog);
        var acquisitionCatalog = new OriginalHeroAcquisitionCatalog(mapper, loader, heroCatalog, summonCatalog);
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(repository.countByPlayerId(77L)).thenReturn(0L);
        when(repository.findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(
                77L, acquisitionCatalog.getTutorialFirstSummon().originalHeroId()))
                .thenReturn(Optional.empty());
        when(repository.save(any(OriginalHeroInstance.class))).thenAnswer(invocation -> {
            OriginalHeroInstance saved = invocation.getArgument(0);
            saved.setId(901L);
            return saved;
        });

        var service = new OriginalHeroAcquisitionService(
                bootstrap, repository, acquisitionCatalog, heroCatalog);
        var reward = service.grantTutorialFirstSummon();

        assertEquals(901L, reward.instanceId());
        assertEquals(acquisitionCatalog.getTutorialFirstSummon().originalHeroId(), reward.originalHeroId());
        assertTrue(heroCatalog.contains(reward.originalHeroId()));
        assertEquals(heroCatalog.getHero(reward.originalHeroId()).path("initialStar").asInt(), reward.stars());
        verify(repository).save(argThat(instance ->
                instance.getPlayerId().equals(77L)
                        && instance.getOriginalHeroId().equals(reward.originalHeroId())
                        && instance.getLevel() == 1
                        && instance.getBreakthrough() == 0
                        && instance.getShards() == 0));
    }

    @Test
    void rejectsTutorialRewardAfterAnyOtherOriginalHeroHasBeenAcquired() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var heroCatalog = new OriginalHeroCatalog(mapper, loader);
        var summonCatalog = new OriginalHeroSummonCatalog(mapper, loader, heroCatalog);
        var acquisitionCatalog = new OriginalHeroAcquisitionCatalog(mapper, loader, heroCatalog, summonCatalog);
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(repository.findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(
                77L, acquisitionCatalog.getTutorialFirstSummon().originalHeroId()))
                .thenReturn(Optional.empty());
        when(repository.countByPlayerId(77L)).thenReturn(1L);

        var service = new OriginalHeroAcquisitionService(
                bootstrap, repository, acquisitionCatalog, heroCatalog);
        assertThrows(IllegalStateException.class, service::grantTutorialFirstSummon);
        verify(repository, never()).save(any());
    }

    @Test
    void doesNotCreateDuplicateTutorialRewardWhenAlreadyOwned() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var heroCatalog = new OriginalHeroCatalog(mapper, loader);
        var summonCatalog = new OriginalHeroSummonCatalog(mapper, loader, heroCatalog);
        var acquisitionCatalog = new OriginalHeroAcquisitionCatalog(mapper, loader, heroCatalog, summonCatalog);
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        long originalHeroId = acquisitionCatalog.getTutorialFirstSummon().originalHeroId();
        var existing = new OriginalHeroInstance();
        existing.setId(902L);
        existing.setPlayerId(77L);
        existing.setOriginalHeroId(originalHeroId);
        existing.setStars(heroCatalog.getHero(originalHeroId).path("initialStar").asInt());
        when(repository.findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(77L, originalHeroId))
                .thenReturn(Optional.of(existing));

        var service = new OriginalHeroAcquisitionService(
                bootstrap, repository, acquisitionCatalog, heroCatalog);
        assertEquals(902L, service.grantTutorialFirstSummon().instanceId());
        verify(repository, never()).save(any());
    }
}
