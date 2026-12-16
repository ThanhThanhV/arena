package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Read-only bridge between an owned canonical hero instance and the exact APK
 * progression rows. It intentionally performs no legacy HeroTemplate/stat
 * calculation and does not spend resources or mutate player state.
 */
@Service
public class OriginalHeroInstanceProgressionService {

    private final PlayerBootstrapService bootstrapService;
    private final HeroInstanceRepository heroRepository;
    private final OriginalHeroProgressionCatalog progressionCatalog;

    public OriginalHeroInstanceProgressionService(
            PlayerBootstrapService bootstrapService,
            HeroInstanceRepository heroRepository,
            OriginalHeroProgressionCatalog progressionCatalog) {
        this.bootstrapService = bootstrapService;
        this.heroRepository = heroRepository;
        this.progressionCatalog = progressionCatalog;
    }

    @Transactional
    public InstanceProgressionDto getProgression(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        HeroInstance instance = heroRepository.findByIdAndPlayerId(heroInstanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng #" + heroInstanceId + " trong tài khoản."));

        Long originalHeroId = instance.getOriginalHeroId();
        if (originalHeroId == null) {
            throw new LegacyHeroInstanceException(
                    "Tướng này vẫn thuộc dữ liệu prototype cũ; chưa thể đọc tiến trình APK.");
        }

        JsonNode source = progressionCatalog.getHero(originalHeroId);
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(originalHeroId, instance.getStars());
        OriginalHeroStarProgression starProgression =
                progressionCatalog.getStarProgression(originalHeroId, instance.getStars());
        OriginalHeroBreakthrough breakthrough =
                progressionCatalog.getBreakthrough(originalHeroId, instance.getTier());
        java.util.Map<String, Long> attributes = new java.util.LinkedHashMap<>();
        for (var attribute : starModel.attributes().entrySet()) {
            String name = progressionCatalog.getAttributeName(attribute.getKey());
            if (!name.isBlank()) {
                attributes.put(name, attribute.getValue());
            }
        }

        return new InstanceProgressionDto(
                instance.getId(),
                originalHeroId,
                instance.getLevel(),
                instance.getTier(),
                instance.getStars(),
                instance.getShards(),
                java.util.Map.copyOf(attributes),
                starModel,
                starProgression,
                breakthrough,
                source.path("starProgression").size(),
                source.path("breakthroughs").size()
        );
    }

    public record InstanceProgressionDto(
            long heroInstanceId,
            long originalHeroId,
            int currentLevel,
            int currentBreakthrough,
            int currentStars,
            int shards,
            java.util.Map<String, Long> attributes,
            OriginalHeroStarModel starModel,
            OriginalHeroStarProgression currentStarProgression,
            OriginalHeroBreakthrough currentBreakthroughData,
            int availableStarLevels,
            int availableBreakthroughLevels
    ) {
    }

    public static class LegacyHeroInstanceException extends IllegalStateException {
        public LegacyHeroInstanceException(String message) {
            super(message);
        }
    }
}
