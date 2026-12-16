package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Player-facing view of the canonical APK roster.
 *
 * Prototype template codes are deliberately ignored: only a persisted originalHeroId
 * can establish ownership in this collection.
 */
@Service
public class OriginalHeroCollectionService {

    private final OriginalHeroCatalog catalog;
    private final PlayerBootstrapService bootstrapService;
    private final HeroInstanceRepository heroRepository;

    public OriginalHeroCollectionService(OriginalHeroCatalog catalog,
                                         PlayerBootstrapService bootstrapService,
                                         HeroInstanceRepository heroRepository) {
        this.catalog = catalog;
        this.bootstrapService = bootstrapService;
        this.heroRepository = heroRepository;
    }

    @Transactional(readOnly = true)
    public CollectionDto getCollection() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        Map<Long, List<HeroInstance>> ownedByOriginalId = heroRepository
                .findByPlayerIdOrderByIdAsc(player.getId()).stream()
                .filter(hero -> hero.getOriginalHeroId() != null)
                .collect(Collectors.groupingBy(HeroInstance::getOriginalHeroId));

        List<EntryDto> entries = catalog.getAllHeroes().stream()
                .map(hero -> toEntry(hero, ownedByOriginalId))
                .toList();

        int ownedCount = (int) entries.stream().filter(EntryDto::owned).count();
        return new CollectionDto(1, catalog.size(), ownedCount, entries);
    }

    private EntryDto toEntry(JsonNode source, Map<Long, List<HeroInstance>> ownedByOriginalId) {
        long originalHeroId = source.path("id").asLong();
        List<OwnedInstanceDto> instances = ownedByOriginalId
                .getOrDefault(originalHeroId, List.of()).stream()
                .map(OwnedInstanceDto::from)
                .toList();
        return new EntryDto(originalHeroId, source, !instances.isEmpty(), instances);
    }

    public record CollectionDto(
            int schemaVersion,
            int totalHeroes,
            int ownedHeroes,
            List<EntryDto> heroes
    ) {
    }

    public record EntryDto(
            long originalHeroId,
            JsonNode source,
            boolean owned,
            List<OwnedInstanceDto> instances
    ) {
    }

    public record OwnedInstanceDto(
            long instanceId,
            int level,
            int tier,
            int stars,
            int shards,
            String skinCode
    ) {
        static OwnedInstanceDto from(HeroInstance hero) {
            return new OwnedInstanceDto(
                    hero.getId(),
                    hero.getLevel(),
                    hero.getTier(),
                    hero.getStars(),
                    hero.getShards(),
                    hero.getSkinCode()
            );
        }
    }
}
