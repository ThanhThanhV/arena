package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.Map;

/** Resolves player-owned canonical instances against the exact APK progression tables. */
@Service
public class OriginalHeroInstanceProgressionService {

    private final PlayerBootstrapService bootstrapService;
    private final OriginalHeroInstanceRepository heroRepository;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;

    public OriginalHeroInstanceProgressionService(
            PlayerBootstrapService bootstrapService,
            OriginalHeroInstanceRepository heroRepository,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog) {
        this.bootstrapService = bootstrapService;
        this.heroRepository = heroRepository;
        this.progressionCatalog = progressionCatalog;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
    }

    @Transactional
    public InstanceProgressionDto getProgression(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalHeroInstance instance = heroRepository.findByIdAndPlayerId(heroInstanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng gốc #" + heroInstanceId + " trong tài khoản."));

        long originalHeroId = instance.getOriginalHeroId();
        JsonNode source = progressionCatalog.getHero(originalHeroId);
        JsonNode canonicalHero = heroCatalog.getHero(originalHeroId);

        if (instance.getLevel() <= 0) instance.setLevel(1);
        if (instance.getBreakthrough() < 0) instance.setBreakthrough(0);
        if (instance.getStars() <= 0) instance.setStars(canonicalHero.path("initialStar").asInt(1));
        if (instance.getShards() < 0) instance.setShards(0);

        int level = instance.getLevel();
        int breakthroughLevel = instance.getBreakthrough();
        int stars = instance.getStars();
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(originalHeroId, stars);
        OriginalHeroStarProgression starProgression =
                progressionCatalog.getStarProgression(originalHeroId, stars);
        OriginalHeroBreakthrough breakthrough =
                progressionCatalog.getBreakthrough(originalHeroId, breakthroughLevel);

        Map<String, Long> attributes = new LinkedHashMap<>();
        for (var attribute : starModel.attributes().entrySet()) {
            String name = progressionCatalog.getAttributeName(attribute.getKey());
            if (!name.isBlank()) attributes.put(name, attribute.getValue());
        }

        Map<Long, Integer> skillLevels = resolveSkillLevels(originalHeroId, starProgression);
        return new InstanceProgressionDto(
                instance.getId(), originalHeroId, level, breakthroughLevel, stars, instance.getShards(),
                Map.copyOf(attributes), Map.copyOf(skillLevels), starModel, starProgression, breakthrough,
                source.path("starProgression").size(), source.path("breakthroughs").size()
        );
    }

    /**
     * TAB_ElevateStar.unlock stores [1-based skill slot, unlocked skill level] pairs.
     * Resolve slots through canonical TAB_Skill GroupIDs, never the prototype skill enum.
     */
    private Map<Long, Integer> resolveSkillLevels(
            long originalHeroId, OriginalHeroStarProgression starProgression) {
        var skillGroups = sourceCatalog.getBaseProfile(originalHeroId).skillGroupIds();
        Map<Long, Integer> levels = new LinkedHashMap<>();
        JsonNode unlocks = starProgression.unlock();
        if (!unlocks.isArray()) return levels;

        for (JsonNode unlock : unlocks) {
            if (!unlock.isArray() || unlock.size() < 2) continue;
            int slot = unlock.get(0).asInt(0) - 1;
            int skillLevel = unlock.get(1).asInt(0);
            if (slot >= 0 && slot < skillGroups.size() && skillLevel > 0) {
                levels.put(skillGroups.get(slot), skillLevel);
            }
        }
        return levels;
    }

    public record InstanceProgressionDto(
            long heroInstanceId,
            long originalHeroId,
            int currentLevel,
            int currentBreakthrough,
            int currentStars,
            int shards,
            Map<String, Long> attributes,
            Map<Long, Integer> skillLevels,
            OriginalHeroStarModel starModel,
            OriginalHeroStarProgression currentStarProgression,
            OriginalHeroBreakthrough currentBreakthroughData,
            int availableStarLevels,
            int availableBreakthroughLevels
    ) { }

    /** Kept for API compatibility while old clients may still send a retired prototype instance ID. */
    public static class LegacyHeroInstanceException extends IllegalStateException {
        public LegacyHeroInstanceException(String message) { super(message); }
    }
}
