package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.HeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Canonical progression bridge between an owned hero instance and exact APK
 * progression rows. It seeds the separate original_* state once from catalog
 * defaults, and never reads prototype level/tier/stars/shards or HeroTemplate stats.
 */
@Service
public class OriginalHeroInstanceProgressionService {

    private final PlayerBootstrapService bootstrapService;
    private final HeroInstanceRepository heroRepository;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalHeroCatalog heroCatalog;

    public OriginalHeroInstanceProgressionService(
            PlayerBootstrapService bootstrapService,
            HeroInstanceRepository heroRepository,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroCatalog heroCatalog) {
        this.bootstrapService = bootstrapService;
        this.heroRepository = heroRepository;
        this.progressionCatalog = progressionCatalog;
        this.heroCatalog = heroCatalog;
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
        JsonNode canonicalHero = heroCatalog.getHero(originalHeroId);

        // Never read prototype level/tier/stars/shards to initialise or resolve APK progress.
        // New canonical fields are seeded from the original catalog on first access.
        boolean initialise = instance.getOriginalLevel() == null
                || instance.getOriginalBreakthrough() == null
                || instance.getOriginalStars() == null
                || instance.getOriginalShards() == null;
        if (instance.getOriginalLevel() == null) instance.setOriginalLevel(1);
        if (instance.getOriginalBreakthrough() == null) instance.setOriginalBreakthrough(0);
        if (instance.getOriginalStars() == null) instance.setOriginalStars(canonicalHero.path("initialStar").asInt(1));
        if (instance.getOriginalShards() == null) instance.setOriginalShards(0);
        if (initialise) instance = heroRepository.save(instance);

        int level = instance.getOriginalLevel();
        int breakthroughLevel = instance.getOriginalBreakthrough();
        int stars = instance.getOriginalStars();
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(originalHeroId, stars);
        OriginalHeroStarProgression starProgression =
                progressionCatalog.getStarProgression(originalHeroId, stars);
        OriginalHeroBreakthrough breakthrough =
                progressionCatalog.getBreakthrough(originalHeroId, breakthroughLevel);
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
                level,
                breakthroughLevel,
                stars,
                instance.getOriginalShards(),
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
