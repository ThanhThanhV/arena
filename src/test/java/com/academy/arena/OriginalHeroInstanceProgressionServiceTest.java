package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.PlayerBootstrapService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class OriginalHeroInstanceProgressionServiceTest {

    @Test
    void seedsCanonicalProgressionWithoutReadingPrototypeFields() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var progression = new OriginalHeroProgressionCatalog(mapper, loader);
        var heroes = new OriginalHeroCatalog(mapper, loader);
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(HeroInstanceRepository.class);

        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);

        var instance = new HeroInstance();
        instance.setId(901L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(41514L);
        // Deliberately conflicting legacy values must never leak into canonical progress.
        instance.setLevel(99);
        instance.setTier(8);
        instance.setStars(2);
        instance.setShards(9999);
        when(repository.findByIdAndPlayerId(901L, 77L)).thenReturn(Optional.of(instance));
        when(repository.save(any(HeroInstance.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var service = new OriginalHeroInstanceProgressionService(bootstrap, repository, progression, heroes);
        var result = service.getProgression(901L);

        assertEquals(1, result.currentLevel());
        assertEquals(0, result.currentBreakthrough());
        assertEquals(5, result.currentStars());
        assertEquals(0, result.shards());
        assertEquals(12923L, result.attributes().get("HP"));
        assertEquals(2644L, result.attributes().get("Công"));
        assertEquals(767L, result.attributes().get("Thủ"));
        assertEquals(731L, result.attributes().get("Tốc Độ"));
        assertEquals(1, instance.getOriginalLevel());
        assertEquals(0, instance.getOriginalBreakthrough());
        assertEquals(5, instance.getOriginalStars());
        assertEquals(0, instance.getOriginalShards());
        verify(repository).save(instance);
    }

    @Test
    void refusesPrototypeOnlyInstances() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(HeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);
        var instance = new HeroInstance();
        instance.setId(902L);
        instance.setPlayerId(77L);
        when(repository.findByIdAndPlayerId(902L, 77L)).thenReturn(Optional.of(instance));

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, repository,
                new OriginalHeroProgressionCatalog(new ObjectMapper(), new DefaultResourceLoader()),
                new OriginalHeroCatalog(new ObjectMapper(), new DefaultResourceLoader()));
        assertThrows(OriginalHeroInstanceProgressionService.LegacyHeroInstanceException.class,
                () -> service.getProgression(902L));
        verify(repository, never()).save(any());
    }
}
