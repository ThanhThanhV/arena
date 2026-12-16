package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Builds an immutable combat-data view directly from the original APK tables.
 * It intentionally does not translate source scripts into the retired prototype skill model.
 */
@Service
public class OriginalHeroCombatProfileService {

    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final PlayerBootstrapService bootstrapService;
    private final OriginalHeroInstanceRepository instanceRepository;

    public OriginalHeroCombatProfileService(
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroProgressionCatalog progressionCatalog,
            PlayerBootstrapService bootstrapService,
            OriginalHeroInstanceRepository instanceRepository) {
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.progressionCatalog = progressionCatalog;
        this.bootstrapService = bootstrapService;
        this.instanceRepository = instanceRepository;
    }

    public List<CombatProfileDto> getAll() {
        List<CombatProfileDto> result = new ArrayList<>(heroCatalog.size());
        for (JsonNode hero : heroCatalog.getAllHeroes()) {
            long id = hero.path("id").asLong();
            int initialStar = hero.path("initialStar").asInt(1);
            result.add(build(id, 1, initialStar, 0, null));
        }
        return List.copyOf(result);
    }

    public CombatProfileDto getDefaultProfile(long originalHeroId) {
        JsonNode hero = heroCatalog.getHero(originalHeroId);
        return build(originalHeroId, 1, hero.path("initialStar").asInt(1), 0, null);
    }

    @Transactional
    public CombatProfileDto getOwnedProfile(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        return getOwnedProfile(heroInstanceId, player.getId());
    }

    /**
     * Resolves an owned instance against the player whose team is being built.
     * Combat callers must not silently fall back to the default account context.
     */
    @Transactional(readOnly = true)
    public CombatProfileDto getOwnedProfile(long heroInstanceId, long playerId) {
        OriginalHeroInstance instance = instanceRepository.findByIdAndPlayerId(heroInstanceId, playerId)
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng gốc instance #" + heroInstanceId + " trong tài khoản."));
        JsonNode canonical = heroCatalog.getHero(instance.getOriginalHeroId());
        int stars = instance.getStars() > 0 ? instance.getStars() : canonical.path("initialStar").asInt(1);
        int level = Math.max(1, instance.getLevel());
        int breakthrough = Math.max(0, instance.getBreakthrough());
        return build(instance.getOriginalHeroId(), level, stars, breakthrough, instance.getId(), instance.getLiberationFireMask());
    }

    private CombatProfileDto build(
            long originalHeroId, int level, int stars, int breakthroughLevel, Long instanceId) {
        return build(originalHeroId, level, stars, breakthroughLevel, instanceId, 0);
    }

    private CombatProfileDto build(
            long originalHeroId, int level, int stars, int breakthroughLevel, Long instanceId, int liberationFireMask) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(originalHeroId);
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(originalHeroId, stars);
        OriginalHeroStarProgression starProgression =
                progressionCatalog.getStarProgression(originalHeroId, stars);
        OriginalHeroBreakthrough breakthrough =
                progressionCatalog.getBreakthrough(originalHeroId, breakthroughLevel);
        int maxLevel = Math.min(starModel.maxLevel(), breakthrough.maxLevel());
        if (stars >= 14 || (stars == 13 && (liberationFireMask & 0b1111) != 0)) {
            maxLevel = Math.max(maxLevel, 340);
        }

        OriginalHeroSkillLevel normalAttack =
                sourceCatalog.getSkillLevel(originalHeroId, base.normalAttackGroupId(), 1);
        Map<Long, Integer> unlockedLevels = resolveUnlockedSkillLevels(base, starProgression);
        List<SkillSlotDto> skillSlots = new ArrayList<>(base.skillGroupIds().size());
        for (int i = 0; i < base.skillGroupIds().size(); i++) {
            long groupId = base.skillGroupIds().get(i);
            long referenceId = base.skillReferenceIds().get(i);
            Integer skillLevel = unlockedLevels.get(groupId);
            OriginalHeroSkillLevel skill = skillLevel == null
                    ? null : sourceCatalog.getSkillLevel(originalHeroId, groupId, skillLevel);
            skillSlots.add(new SkillSlotDto(i + 1, groupId, referenceId,
                    skillLevel == null ? 0 : skillLevel, skillLevel != null, skill));
        }

        return new CombatProfileDto(
                instanceId, originalHeroId, level, maxLevel, stars, breakthroughLevel,
                base, starModel, starProgression, breakthrough, normalAttack,
                Map.copyOf(unlockedLevels), List.copyOf(skillSlots), liberationFireMask);
    }

    private Map<Long, Integer> resolveUnlockedSkillLevels(
            OriginalHeroBaseProfile base, OriginalHeroStarProgression progression) {
        Map<Long, Integer> levels = new LinkedHashMap<>();
        JsonNode unlocks = progression.unlock();
        if (!unlocks.isArray()) return levels;
        for (JsonNode unlock : unlocks) {
            if (!unlock.isArray() || unlock.size() < 2) continue;
            int slot = unlock.get(0).asInt(0) - 1;
            int skillLevel = unlock.get(1).asInt(0);
            if (slot < 0 || slot >= base.skillGroupIds().size() || skillLevel <= 0) continue;
            levels.put(base.skillGroupIds().get(slot), skillLevel);
        }
        return levels;
    }

    public record SkillSlotDto(
            int slot,
            long groupId,
            long referenceId,
            int unlockedLevel,
            boolean unlocked,
            OriginalHeroSkillLevel sourceSkill
    ) { }

    public record CombatProfileDto(
            Long heroInstanceId,
            long originalHeroId,
            int level,
            int maxLevel,
            int stars,
            int breakthrough,
            OriginalHeroBaseProfile base,
            OriginalHeroStarModel starModel,
            OriginalHeroStarProgression starProgression,
            OriginalHeroBreakthrough breakthroughData,
            OriginalHeroSkillLevel normalAttack,
            Map<Long, Integer> unlockedSkillLevels,
            List<SkillSlotDto> skills,
            int liberationFireMask
    ) {
        public CombatProfileDto(
                Long heroInstanceId,
                long originalHeroId,
                int level,
                int maxLevel,
                int stars,
                int breakthrough,
                OriginalHeroBaseProfile base,
                OriginalHeroStarModel starModel,
                OriginalHeroStarProgression starProgression,
                OriginalHeroBreakthrough breakthroughData,
                OriginalHeroSkillLevel normalAttack,
                Map<Long, Integer> unlockedSkillLevels,
                List<SkillSlotDto> skills) {
            this(heroInstanceId, originalHeroId, level, maxLevel, stars, breakthrough,
                    base, starModel, starProgression, breakthroughData, normalAttack,
                    unlockedSkillLevels, skills, 0);
        }
    }
}
