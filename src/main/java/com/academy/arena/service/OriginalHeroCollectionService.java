package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/** Player-facing view of the 97-hero APK roster backed by isolated canonical instances. */
@Service
public class OriginalHeroCollectionService {

    private final OriginalHeroCatalog catalog;
    private final PlayerBootstrapService bootstrapService;
    private final OriginalHeroInstanceRepository heroRepository;
    private final OriginalHeroAcquisitionService acquisitionService;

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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        List<OriginalHeroInstance> ownedInstances = heroRepository.findByPlayerIdOrderByIdAsc(player.getId());
        // Tài khoản mới phải nhận phần thưởng hướng dẫn gốc trước khi vào túi Anh Hùng.
        // Chỉ cấp khi chưa sở hữu bất kỳ tướng APK nào; không đụng tới 19 tướng prototype.
        if (ownedInstances.isEmpty()) {
            acquisitionService.grantTutorialFirstSummon();
            ownedInstances = heroRepository.findByPlayerIdOrderByIdAsc(player.getId());
        }
        Map<Long, List<OriginalHeroInstance>> ownedByOriginalId = ownedInstances.stream()
                .collect(Collectors.groupingBy(OriginalHeroInstance::getOriginalHeroId));

        List<EntryDto> entries = catalog.getAllHeroes().stream()
                .map(hero -> toEntry(hero, ownedByOriginalId))
                .toList();

        int ownedCount = (int) entries.stream().filter(EntryDto::owned).count();
        return new CollectionDto(3, catalog.size(), ownedCount, entries);
    }

    private EntryDto toEntry(JsonNode source, Map<Long, List<OriginalHeroInstance>> ownedByOriginalId) {
        long originalHeroId = source.path("id").asLong();
        List<OwnedInstanceDto> instances = ownedByOriginalId
                .getOrDefault(originalHeroId, List.of()).stream()
                .map(OwnedInstanceDto::from)
                .toList();
        return new EntryDto(originalHeroId, source, !instances.isEmpty(), instances);
    }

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
