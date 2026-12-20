package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.concurrent.TimeUnit;

/** Player-facing view of the 97-hero APK roster backed by isolated canonical instances. */
@Service
public class OriginalHeroCollectionService {

    private final OriginalHeroCatalog catalog;
    private final PlayerBootstrapService bootstrapService;
    private final OriginalHeroInstanceRepository heroRepository;
    private final OriginalHeroAcquisitionService acquisitionService;
    private final Cache<CollectionCacheKey, CollectionDto> collectionCache = Caffeine.newBuilder()
            .maximumSize(1_000)
            .expireAfterWrite(10, TimeUnit.SECONDS)
            .build();

    public OriginalHeroCollectionService(OriginalHeroCatalog catalog,
                                         PlayerBootstrapService bootstrapService,
                                         OriginalHeroInstanceRepository heroRepository,
                                         OriginalHeroAcquisitionService acquisitionService) {
        this.catalog = catalog;
        this.bootstrapService = bootstrapService;
        this.heroRepository = heroRepository;
        this.acquisitionService = acquisitionService;
    }

    @Transactional
    public CollectionDto getCollection() {
        Long playerId = bootstrapService.resolveCurrentPlayerId();
        if (playerId == null || playerId <= 0L) {
            playerId = bootstrapService.getOrCreateDefaultPlayerForUpdate().getId();
        }
        CollectionRevision revision = readRevision(playerId);

        // Tài khoản mới phải nhận phần thưởng hướng dẫn gốc trước khi vào túi Anh Hùng.
        // Không được để cache bỏ qua side effect cấp thưởng lần đầu.
        if (revision.count() == 0) {
            acquisitionService.grantTutorialFirstSummon();
            revision = readRevision(playerId);
        }

        CollectionCacheKey key = new CollectionCacheKey(playerId, revision.count(),
                revision.versionSum(), revision.maxId());
        CollectionDto cached = collectionCache.getIfPresent(key);
        if (cached != null) {
            return cached;
        }

        List<OriginalHeroInstance> ownedInstances = heroRepository.findByPlayerIdOrderByIdAsc(playerId);
        Map<Long, List<OriginalHeroInstance>> ownedByOriginalId = ownedInstances.stream()
                .collect(Collectors.groupingBy(OriginalHeroInstance::getOriginalHeroId));

        List<EntryDto> entries = catalog.getAllHeroes().stream()
                .map(hero -> toEntry(hero, ownedByOriginalId))
                .toList();

        int ownedCount = (int) entries.stream().filter(EntryDto::owned).count();
        CollectionDto result = new CollectionDto(3, catalog.size(), ownedCount, entries);
        collectionCache.put(key, result);
        return result;
    }

    private CollectionRevision readRevision(Long playerId) {
        List<Object[]> rows = heroRepository.getCollectionRevision(playerId);
        if (rows.isEmpty()) {
            throw new IllegalStateException("Collection revision query returned no rows for player " + playerId);
        }
        Object[] row = rows.getFirst();
        return new CollectionRevision(
                ((Number) row[0]).longValue(),
                ((Number) row[1]).longValue(),
                ((Number) row[2]).longValue()
        );
    }

    private EntryDto toEntry(JsonNode source, Map<Long, List<OriginalHeroInstance>> ownedByOriginalId) {
        long originalHeroId = source.path("id").asLong();
        List<OwnedInstanceDto> instances = ownedByOriginalId
                .getOrDefault(originalHeroId, List.of()).stream()
                .map(OwnedInstanceDto::from)
                .toList();
        return new EntryDto(originalHeroId, source, !instances.isEmpty(), instances);
    }

    private record CollectionRevision(long count, long versionSum, long maxId) { }
    private record CollectionCacheKey(Long playerId, long count, long versionSum, long maxId) { }

    public record CollectionDto(int schemaVersion, int totalHeroes, int ownedHeroes, List<EntryDto> heroes) { }
    public record EntryDto(long originalHeroId, JsonNode source, boolean owned, List<OwnedInstanceDto> instances) { }
    public record OwnedInstanceDto(
            long instanceId,
            int level,
            int stars,
            int breakthroughLevel,
            String selectedModelId,
            boolean locked
    ) {
        static OwnedInstanceDto from(OriginalHeroInstance hero) {
            return new OwnedInstanceDto(
                    hero.getId(),
                    hero.getLevel(),
                    hero.getStars(),
                    hero.getBreakthrough(),
                    hero.getSelectedModelId(),
                    hero.isLocked()
            );
        }
    }
}
