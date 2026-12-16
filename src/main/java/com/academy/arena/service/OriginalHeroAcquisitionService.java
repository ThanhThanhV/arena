package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Implements only acquisition guaranteed by the extracted APK tutorial data.
 * No summon pool, probability, or unsupported reward is inferred here.
 */
@Service
public class OriginalHeroAcquisitionService {

    private final PlayerBootstrapService bootstrapService;
    private final OriginalHeroInstanceRepository instanceRepository;
    private final OriginalHeroAcquisitionCatalog acquisitionCatalog;
    private final OriginalHeroCatalog heroCatalog;

    public OriginalHeroAcquisitionService(
            PlayerBootstrapService bootstrapService,
            OriginalHeroInstanceRepository instanceRepository,
            OriginalHeroAcquisitionCatalog acquisitionCatalog,
            OriginalHeroCatalog heroCatalog) {
        this.bootstrapService = bootstrapService;
        this.instanceRepository = instanceRepository;
        this.acquisitionCatalog = acquisitionCatalog;
        this.heroCatalog = heroCatalog;
    }

    @Transactional
    public TutorialRewardDto grantTutorialFirstSummon() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        var reward = acquisitionCatalog.getTutorialFirstSummon();
        OriginalHeroInstance instance = instanceRepository
                .findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(player.getId(), reward.originalHeroId())
                .orElseGet(() -> createTutorialReward(player.getId(), reward.originalHeroId()));
        JsonNode hero = heroCatalog.getHero(instance.getOriginalHeroId());
        return new TutorialRewardDto(
                instance.getId(),
                instance.getOriginalHeroId(),
                hero.path("name").asText(),
                instance.getStars(),
                reward.guideTaskId(),
                reward.nextGuideTaskId(),
                reward.action()
        );
    }

    private OriginalHeroInstance createTutorialReward(long playerId, long originalHeroId) {
        JsonNode hero = heroCatalog.getHero(originalHeroId);
        OriginalHeroInstance instance = new OriginalHeroInstance();
        instance.setPlayerId(playerId);
        instance.setOriginalHeroId(originalHeroId);
        instance.setLevel(1);
        instance.setBreakthrough(0);
        instance.setStars(hero.path("initialStar").asInt(1));
        instance.setShards(0);
        return instanceRepository.save(instance);
    }

    public record TutorialRewardDto(
            long instanceId,
            long originalHeroId,
            String name,
            int stars,
            int completedGuideTaskId,
            int nextGuideTaskId,
            String sourceAction
    ) { }
}
