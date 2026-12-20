package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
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
    private OriginalHeroFormationService formationService;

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

    @Autowired(required = false)
    public void setFormationService(OriginalHeroFormationService formationService) {
        this.formationService = formationService;
    }

    @Transactional
    public TutorialRewardDto grantTutorialFirstSummon() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        var reward = acquisitionCatalog.getTutorialFirstSummon();
        var existing = instanceRepository
                .findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(player.getId(), reward.originalHeroId());
        if (existing.isPresent()) {
            if (formationService != null) {
                formationService.ensureHeroDeployedIfEmpty(player.getId(), existing.get().getId());
            }
            return toReward(existing.get(), reward);
        }
        if (instanceRepository.countByPlayerId(player.getId()) > 0) {
            throw new IllegalStateException(
                    "Phần thưởng tướng hướng dẫn chỉ dành cho tài khoản chưa sở hữu tướng gốc.");
        }
        OriginalHeroInstance created = createTutorialReward(player.getId(), reward.originalHeroId());
        if (formationService != null) {
            formationService.ensureHeroDeployedIfEmpty(player.getId(), created.getId());
        }
        return toReward(created, reward);
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public TutorialRewardDto grantTutorialFirstSummonInNewTx() {
        return grantTutorialFirstSummon();
    }

    private TutorialRewardDto toReward(
            OriginalHeroInstance instance, OriginalHeroAcquisitionCatalog.TutorialFirstSummon reward) {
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
