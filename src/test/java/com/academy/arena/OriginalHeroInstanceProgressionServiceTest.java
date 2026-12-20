package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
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
    void resolvesProgressionFromCanonicalInstanceAndSourceTables() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var progression = new OriginalHeroProgressionCatalog(mapper, loader);
        var heroes = new OriginalHeroCatalog(mapper, loader);
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var playerRepository = mock(PlayerProfileRepository.class);

        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);

        var instance = new OriginalHeroInstance();
        instance.setId(901L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(41514L);
        instance.setLevel(1);
        instance.setBreakthrough(0);
        instance.setStars(5);
        instance.setShards(0);
        when(repository.findByIdAndPlayerId(901L, 77L)).thenReturn(Optional.of(instance));

        var source = new OriginalHeroSourceCatalog(mapper, loader);
        var service = new OriginalHeroInstanceProgressionService(bootstrap, playerRepository, repository, progression, heroes, source);
        var result = service.getProgression(901L);

        assertEquals(1, result.currentLevel());
        assertEquals(30, result.maxLevel());
        assertEquals(0, result.currentBreakthrough());
        assertEquals(5, result.currentStars());
        assertEquals(0, result.shards());
        assertEquals(12923L, result.attributes().get("HP"));
        assertEquals(2644L, result.attributes().get("Công"));
        assertEquals(767L, result.attributes().get("Thủ"));
        assertEquals(731L, result.attributes().get("Tốc Độ"));
        assertEquals(4, result.skillLevels().size());
        assertEquals(1, result.skillLevels().get(415141L));
        assertEquals(1, result.skillLevels().get(415142L));
        assertEquals(1, result.skillLevels().get(415143L));
        assertEquals(1, result.skillLevels().get(415144L));
        verify(repository, never()).save(any());
    }

    @Test
    void resolvesNpcSkillGroupIdsWithoutConfusingHeroReferenceKeys() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var playerRepository = mock(PlayerProfileRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);

        var instance = new OriginalHeroInstance();
        instance.setId(903L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(52512L);
        instance.setLevel(1);
        instance.setBreakthrough(0);
        instance.setStars(5);
        instance.setShards(0);
        when(repository.findByIdAndPlayerId(903L, 77L)).thenReturn(Optional.of(instance));

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, playerRepository, repository,
                new OriginalHeroProgressionCatalog(mapper, loader),
                new OriginalHeroCatalog(mapper, loader),
                new OriginalHeroSourceCatalog(mapper, loader));
        var result = service.getProgression(903L);

        assertEquals(2, result.skillLevels().size());
        assertEquals(1, result.skillLevels().get(12002L));
        assertEquals(1, result.skillLevels().get(12003L));
    }

    @Test
    void levelsUpCanonicalInstanceUsingExactApkHeroExpAndGoldCosts() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var bootstrap = mock(PlayerBootstrapService.class);
        var playerRepository = mock(PlayerProfileRepository.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        player.setGold(1000L);
        player.setHeroExp(100L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(playerRepository.findByIdForUpdate(77L)).thenReturn(Optional.of(player));

        var instance = new OriginalHeroInstance();
        instance.setId(904L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(41514L);
        instance.setLevel(1);
        instance.setBreakthrough(0);
        instance.setStars(5);
        instance.setShards(0);
        when(repository.findByIdAndPlayerId(904L, 77L)).thenReturn(Optional.of(instance));

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, playerRepository, repository,
                new OriginalHeroProgressionCatalog(mapper, loader),
                new OriginalHeroCatalog(mapper, loader),
                new OriginalHeroSourceCatalog(mapper, loader));
        var result = service.levelUp(904L, 1);

        assertEquals(2, result.currentLevel());
        assertEquals(947L, player.getGold());
        assertEquals(88L, player.getHeroExp());
        verify(playerRepository).save(player);
        verify(repository).save(instance);
    }

    @Test
    void breaksThroughCanonicalInstanceUsingCurrentApkRowCosts() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var bootstrap = mock(PlayerBootstrapService.class);
        var playerRepository = mock(PlayerProfileRepository.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        player.setGold(20_000L);
        player.setBreakthroughStones(100L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(playerRepository.findByIdForUpdate(77L)).thenReturn(Optional.of(player));

        var instance = new OriginalHeroInstance();
        instance.setId(905L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(41514L);
        instance.setLevel(30);
        instance.setBreakthrough(0);
        instance.setStars(5);
        instance.setShards(0);
        when(repository.findByIdAndPlayerId(905L, 77L)).thenReturn(Optional.of(instance));

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, playerRepository, repository,
                new OriginalHeroProgressionCatalog(mapper, loader),
                new OriginalHeroCatalog(mapper, loader),
                new OriginalHeroSourceCatalog(mapper, loader));
        var result = service.breakthrough(905L);

        assertEquals(1, result.currentBreakthrough());
        assertEquals(40, result.maxLevel());
        assertEquals(10_000L, player.getGold());
        assertEquals(50L, player.getBreakthroughStones());
        verify(playerRepository).save(player);
        verify(repository).save(instance);
    }

    @Test
    void rejectsBreakthroughBeforeCurrentLevelCapWithoutSpendingResources() {
        var loader = new DefaultResourceLoader();
        var mapper = new ObjectMapper();
        var bootstrap = mock(PlayerBootstrapService.class);
        var playerRepository = mock(PlayerProfileRepository.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        player.setGold(20_000L);
        player.setBreakthroughStones(100L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(playerRepository.findByIdForUpdate(77L)).thenReturn(Optional.of(player));

        var instance = new OriginalHeroInstance();
        instance.setId(906L);
        instance.setPlayerId(77L);
        instance.setOriginalHeroId(41514L);
        instance.setLevel(29);
        instance.setBreakthrough(0);
        instance.setStars(5);
        instance.setShards(0);
        when(repository.findByIdAndPlayerId(906L, 77L)).thenReturn(Optional.of(instance));

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, playerRepository, repository,
                new OriginalHeroProgressionCatalog(mapper, loader),
                new OriginalHeroCatalog(mapper, loader),
                new OriginalHeroSourceCatalog(mapper, loader));

        assertThrows(IllegalStateException.class, () -> service.breakthrough(906L));
        assertEquals(20_000L, player.getGold());
        assertEquals(100L, player.getBreakthroughStones());
        verify(playerRepository, never()).save(player);
        verify(repository, never()).save(instance);
    }

    @Test
    void rejectsInstancesNotOwnedByCurrentPlayer() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var repository = mock(OriginalHeroInstanceRepository.class);
        var playerRepository = mock(PlayerProfileRepository.class);
        var player = new PlayerProfile();
        player.setId(77L);
        when(bootstrap.getOrCreateDefaultPlayer()).thenReturn(player);
        when(repository.findByIdAndPlayerId(902L, 77L)).thenReturn(Optional.empty());

        var service = new OriginalHeroInstanceProgressionService(
                bootstrap, playerRepository, repository,
                new OriginalHeroProgressionCatalog(new ObjectMapper(), new DefaultResourceLoader()),
                new OriginalHeroCatalog(new ObjectMapper(), new DefaultResourceLoader()),
                new OriginalHeroSourceCatalog(new ObjectMapper(), new DefaultResourceLoader()));
        assertThrows(IllegalArgumentException.class, () -> service.getProgression(902L));
    }
}
