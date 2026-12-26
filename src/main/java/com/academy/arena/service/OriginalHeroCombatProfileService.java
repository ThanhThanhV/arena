package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalForgeCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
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
    private OriginalEquipmentInstanceRepository equipRepository;
    private OriginalEquipmentCatalog equipmentCatalog;
    private OriginalForgeCatalog forgeCatalog;

    @Autowired(required = false)
    public void setSoulDependencies(
            OriginalEquipmentInstanceRepository equipRepository,
            OriginalEquipmentCatalog equipmentCatalog,
            OriginalForgeCatalog forgeCatalog) {
        this.equipRepository = equipRepository;
        this.equipmentCatalog = equipmentCatalog;
        this.forgeCatalog = forgeCatalog;
    }

    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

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

    /** Dựng hồ sơ chiến đấu tổng hợp cho đối thủ robot Đấu Trường gốc (C1) dùng 100% tướng APK. */
    public CombatProfileDto buildSyntheticProfile(long originalHeroId, int level, int stars, int breakthrough) {
        JsonNode hero = heroCatalog.getHero(originalHeroId);
        int st = stars > 0 ? stars : hero.path("initialStar").asInt(5);
        int lv = Math.max(1, level);
        int bt = Math.max(0, breakthrough);
        return build(originalHeroId, lv, st, bt, null, 0);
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
    /** Chỉ đọc: nơi gọi có thể bỏ qua một tướng lỗi dữ liệu (bảng xếp hạng, so tài) nên không được hủy cả giao dịch của họ. */
    @Transactional(readOnly = true, noRollbackFor = RuntimeException.class)
    public CombatProfileDto getOwnedProfile(long heroInstanceId, long playerId) {
        OriginalHeroInstance instance = instanceRepository.findByIdAndPlayerId(heroInstanceId, playerId)
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng gốc instance #" + heroInstanceId + " trong tài khoản."));
        JsonNode canonical = heroCatalog.getHero(instance.getOriginalHeroId());
        int stars = instance.getStars() > 0 ? instance.getStars() : canonical.path("initialStar").asInt(1);
        int level = Math.max(1, instance.getLevel());
        int breakthrough = Math.max(0, instance.getBreakthrough());
        // Kế Thừa Trang Bị: Phụ Linh đi theo trang bị của tướng Cha (UIResonanceShow.drawSoul)
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        ResonanceService.InheritLink link = rs == null ? null : rs.findInheritLink(playerId, instance.getId());
        OriginalHeroInstance soulOwner = link == null ? instance
                : instanceRepository.findByIdAndPlayerId(link.parentHeroId(), playerId).orElse(instance);
        int[] soulHoles = soulOwner.parseSoulHoles();
        Map<Integer, OriginalEquipmentCatalog.EquipmentItem> equippedBySlot = Map.of();
        if (equipRepository != null && equipmentCatalog != null && hasAnyOpenedSoul(soulHoles)) {
            Map<Integer, OriginalEquipmentCatalog.EquipmentItem> bySlot = new LinkedHashMap<>();
            for (OriginalEquipmentInstance eq : equipRepository
                    .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, soulOwner.getId())) {
                OriginalEquipmentCatalog.EquipmentItem def = equipmentCatalog.get(eq.getConfigId());
                if (soulOwner != instance && !ResonanceService.isQualifyingEquipment(def)) continue;
                int pos = def.itemType() - 4000; // 4001..4004 -> 1..4
                if (pos >= 1 && pos <= 4) bySlot.put(pos, def);
            }
            equippedBySlot = bySlot;
        }
        return build(instance.getOriginalHeroId(), level, stars, breakthrough, instance.getId(),
                instance.getLiberationFireMask(), soulHoles, equippedBySlot, instance.getSelectedLiberationShapeId());
    }

    private static boolean hasAnyOpenedSoul(int[] soulHoles) {
        if (soulHoles == null) return false;
        for (int s : soulHoles) {
            if (s >= 0) return true;
        }
        return false;
    }

    private CombatProfileDto build(
            long originalHeroId, int level, int stars, int breakthroughLevel, Long instanceId) {
        return build(originalHeroId, level, stars, breakthroughLevel, instanceId, 0, null, Map.of(), null);
    }

    private CombatProfileDto build(
            long originalHeroId, int level, int stars, int breakthroughLevel, Long instanceId, int liberationFireMask) {
        return build(originalHeroId, level, stars, breakthroughLevel, instanceId, liberationFireMask, null, Map.of(), null);
    }

    private CombatProfileDto build(
            long originalHeroId, int level, int stars, int breakthroughLevel, Long instanceId,
            int liberationFireMask, int[] soulHoles,
            Map<Integer, OriginalEquipmentCatalog.EquipmentItem> equippedBySlot,
            Integer selectedLiberationShapeId) {
        OriginalHeroBaseProfile base = sourceCatalog.getBaseProfile(originalHeroId);
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(originalHeroId, stars);
        OriginalHeroStarProgression starProgression =
                progressionCatalog.getStarProgression(originalHeroId, stars);
        OriginalHeroBreakthrough breakthrough =
                progressionCatalog.getBreakthrough(originalHeroId, breakthroughLevel);
        int maxLevel = Math.min(starModel.maxLevel(), breakthrough.maxLevel());
        if (stars >= 14 || (stars == 13 && (liberationFireMask & 0b1111) != 0)) {
            int elevMax = Math.max(starModel.maxLevel(), starProgression != null ? starProgression.maxLevel() : 340);
            maxLevel = Math.max(maxLevel, Math.max(340, elevMax));
        }

        OriginalHeroSkillLevel normalAttack =
                sourceCatalog.getSkillLevel(originalHeroId, base.normalAttackGroupId(), 1);
        Map<Long, Integer> unlockedLevels = resolveUnlockedSkillLevels(base, starProgression);
        // A13 — Cộng cấp Phụ Linh (TAB_ForgeLevel) vào 4 kỹ năng cố định khi trang bị đang mặc đạt EffQuality/EffStar
        if (soulHoles != null && forgeCatalog != null) {
            for (int pos = 1; pos <= Math.min(4, base.skillGroupIds().size()); pos++) {
                int soulLv = soulHoles[pos - 1];
                if (soulLv <= 0) continue;
                OriginalEquipmentCatalog.EquipmentItem eq = equippedBySlot.get(pos);
                OriginalForgeCatalog.ForgeLevelRule rule = forgeCatalog.findLevelRule(pos, soulLv);
                if (eq == null || rule == null) continue;
                boolean meetsEquip = eq.quality() > rule.effQuality()
                        || (eq.quality() == rule.effQuality() && eq.star() >= rule.effStar());
                if (!meetsEquip) continue;
                long groupId = base.skillGroupIds().get(pos - 1);
                Integer baseLv = unlockedLevels.get(groupId);
                if (baseLv == null || baseLv <= 0) continue;
                List<OriginalHeroSkillLevel> allLevels = sourceCatalog.getSkillLevels(originalHeroId, groupId);
                int maxLv = allLevels.isEmpty() ? baseLv : allLevels.get(allLevels.size() - 1).level();
                int targetLv = Math.min(maxLv, baseLv + rule.skillUp());
                unlockedLevels.put(groupId, targetLv);
            }
        }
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

        List<Integer> holeList = soulHoles == null
                ? List.of(-1, -1, -1, -1)
                : List.of(soulHoles[0], soulHoles[1], soulHoles[2], soulHoles[3]);
        return new CombatProfileDto(
                instanceId, originalHeroId, level, maxLevel, stars, breakthroughLevel,
                base, starModel, starProgression, breakthrough, normalAttack,
                Map.copyOf(unlockedLevels), List.copyOf(skillSlots), liberationFireMask, holeList, selectedLiberationShapeId);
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
            int liberationFireMask,
            List<Integer> soulHoles,
            Integer selectedLiberationShapeId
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
                    unlockedSkillLevels, skills, 0, List.of(-1, -1, -1, -1), null);
        }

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
                List<SkillSlotDto> skills,
                int liberationFireMask) {
            this(heroInstanceId, originalHeroId, level, maxLevel, stars, breakthrough,
                    base, starModel, starProgression, breakthroughData, normalAttack,
                    unlockedSkillLevels, skills, liberationFireMask, List.of(-1, -1, -1, -1), null);
        }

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
                List<SkillSlotDto> skills,
                int liberationFireMask,
                List<Integer> soulHoles) {
            this(heroInstanceId, originalHeroId, level, maxLevel, stars, breakthrough,
                    base, starModel, starProgression, breakthroughData, normalAttack,
                    unlockedSkillLevels, skills, liberationFireMask, soulHoles, null);
        }
    }
}
