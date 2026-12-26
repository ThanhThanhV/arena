package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroBreakthrough;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Resolves player-owned canonical instances against the exact APK progression tables. */
@Service
public class OriginalHeroInstanceProgressionService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepository;
    private final OriginalHeroInstanceRepository heroRepository;
    private final OriginalHeroProgressionCatalog progressionCatalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroSourceCatalog sourceCatalog;
    private final OriginalHeroCombatProfileService combatProfileService;
    private final OriginalHeroStatCalculatorService statCalculatorService;
    private final OriginalEquipmentInstanceRepository equipRepository;
    private final SigilRepository sigilRepository;
    private final TalentItemRepository talentRepository;
    private final RelicRepository relicRepository;
    private final GuildTechRepository guildTechRepository;
    private OriginalMissionService missionService;
    private ObjectProvider<StatCalculatorService> statCalcProvider;
    private ObjectProvider<OriginalHeroExpansionService> expansionServiceProvider;
    private ObjectProvider<OriginalHallowsService> hallowsServiceProvider;
    private ObjectProvider<OriginalSupportService> supportServiceProvider;
    private ObjectProvider<OriginalArtifactService> artifactServiceProvider;
    private ObjectProvider<OriginalDuelDiskService> duelDiskServiceProvider;
    private ObjectProvider<OriginalGuildService> guildServiceProvider;
    private ObjectProvider<OriginalFavorService> favorServiceProvider;
    private ObjectProvider<ResonanceService> resonanceServiceProvider;
    private ObjectProvider<OriginalSupportVehicleService> supportVehicleServiceProvider;

    @Autowired(required = false)
    public void setResonanceServiceProvider(ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

    @Autowired(required = false)
    public void setSupportVehicleServiceProvider(ObjectProvider<OriginalSupportVehicleService> supportVehicleServiceProvider) {
        this.supportVehicleServiceProvider = supportVehicleServiceProvider;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setProgressionBonusProviders(
            ObjectProvider<StatCalculatorService> statCalcProvider,
            ObjectProvider<OriginalHeroExpansionService> expansionServiceProvider,
            ObjectProvider<OriginalHallowsService> hallowsServiceProvider,
            ObjectProvider<OriginalSupportService> supportServiceProvider,
            ObjectProvider<OriginalArtifactService> artifactServiceProvider,
            ObjectProvider<OriginalDuelDiskService> duelDiskServiceProvider,
            ObjectProvider<OriginalGuildService> guildServiceProvider,
            ObjectProvider<OriginalFavorService> favorServiceProvider) {
        this.statCalcProvider = statCalcProvider;
        this.expansionServiceProvider = expansionServiceProvider;
        this.hallowsServiceProvider = hallowsServiceProvider;
        this.supportServiceProvider = supportServiceProvider;
        this.artifactServiceProvider = artifactServiceProvider;
        this.duelDiskServiceProvider = duelDiskServiceProvider;
        this.guildServiceProvider = guildServiceProvider;
        this.favorServiceProvider = favorServiceProvider;
    }

    public OriginalHeroInstanceProgressionService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepository,
            OriginalHeroInstanceRepository heroRepository,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog) {
        this(bootstrapService, playerRepository, heroRepository, progressionCatalog, heroCatalog, sourceCatalog,
                null, null, null, null, null, null, null);
    }

    @Autowired
    public OriginalHeroInstanceProgressionService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepository,
            OriginalHeroInstanceRepository heroRepository,
            OriginalHeroProgressionCatalog progressionCatalog,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroSourceCatalog sourceCatalog,
            OriginalHeroCombatProfileService combatProfileService,
            OriginalHeroStatCalculatorService statCalculatorService,
            OriginalEquipmentInstanceRepository equipRepository,
            SigilRepository sigilRepository,
            TalentItemRepository talentRepository,
            RelicRepository relicRepository,
            GuildTechRepository guildTechRepository) {
        this.bootstrapService = bootstrapService;
        this.playerRepository = playerRepository;
        this.heroRepository = heroRepository;
        this.progressionCatalog = progressionCatalog;
        this.heroCatalog = heroCatalog;
        this.sourceCatalog = sourceCatalog;
        this.combatProfileService = combatProfileService;
        this.statCalculatorService = statCalculatorService;
        this.equipRepository = equipRepository;
        this.sigilRepository = sigilRepository;
        this.talentRepository = talentRepository;
        this.relicRepository = relicRepository;
        this.guildTechRepository = guildTechRepository;
    }

    /** Level up a canonical owned instance using the exact TAB_HeroExp costs. */
    @Transactional
    public InstanceProgressionDto levelUp(long heroInstanceId, int requestedTimes) {
        int times = Math.max(1, Math.min(20, requestedTimes));
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance instance = heroRepository.findByIdAndPlayerId(heroInstanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng gốc #" + heroInstanceId + " trong tài khoản."));
        if (resonanceServiceProvider != null) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            if (rs != null && rs.isHeroInResonanceSlot(player.getId(), instance.getId())) {
                throw new org.springframework.web.server.ResponseStatusException(
                        org.springframework.http.HttpStatus.CONFLICT,
                        "Tướng đang nằm trong ô Tháp Cộng Hưởng không thể tăng cấp trực tiếp (Luật 21).");
            }
        }

        JsonNode progression = progressionCatalog.getHero(instance.getOriginalHeroId());
        JsonNode canonicalHero = heroCatalog.getHero(instance.getOriginalHeroId());
        if (instance.getLevel() <= 0) instance.setLevel(1);
        if (instance.getBreakthrough() < 0) instance.setBreakthrough(0);
        if (instance.getStars() <= 0) instance.setStars(canonicalHero.path("initialStar").asInt(1));

        OriginalHeroStarModel currentStarModel = progressionCatalog.getStarModel(
                instance.getOriginalHeroId(), instance.getStars());
        OriginalHeroStarProgression currentStarProgression = progressionCatalog.getStarProgression(
                instance.getOriginalHeroId(), instance.getStars());
        OriginalHeroBreakthrough currentBreakthrough = progressionCatalog.getBreakthrough(
                instance.getOriginalHeroId(), instance.getBreakthrough());
        // UIMyHero.lua: maxLv = min(starMd.Level, breakMd.MaxLevel), nâng trần lên 340/360/390 theo TAB_ElevateStar khi Giải Phóng (13★..23★).
        int maxLevel = resolveEffectiveMaxLevel(instance, currentStarModel, currentStarProgression, currentBreakthrough);
        int upgraded = 0;
        for (int i = 0; i < times && instance.getLevel() < maxLevel; i++) {
            OriginalHeroProgressionCatalog.HeroLevelCost cost =
                    progressionCatalog.getHeroLevelCost(instance.getLevel());
            if (player.getGold() < cost.gold() || player.getHeroExp() < cost.heroExp()) {
                if (upgraded == 0) {
                    throw new IllegalStateException("Không đủ Vàng hoặc EXP Tướng để tăng cấp.");
                }
                break;
            }
            player.setGold(player.getGold() - cost.gold());
            player.setHeroExp(player.getHeroExp() - cost.heroExp());
            instance.setLevel(instance.getLevel() + 1);
            upgraded++;
        }
        if (upgraded == 0) {
            throw new IllegalStateException("Tướng đã đạt cấp tối đa của bậc hiện tại (" + maxLevel + ").");
        }
        playerRepository.save(player);
        heroRepository.save(instance);
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_BREAKTHROUGH, 1);
        }
        return getProgression(heroInstanceId);
    }

    /** Break through a canonical owned instance using the current TAB_BreakThrough row costs. */
    @Transactional
    public InstanceProgressionDto breakthrough(long heroInstanceId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalHeroInstance instance = heroRepository.findByIdAndPlayerId(heroInstanceId, player.getId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "Không tìm thấy tướng gốc #" + heroInstanceId + " trong tài khoản."));
        if (resonanceServiceProvider != null) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            if (rs != null && rs.isHeroInResonanceSlot(player.getId(), instance.getId())) {
                throw new org.springframework.web.server.ResponseStatusException(
                        org.springframework.http.HttpStatus.CONFLICT,
                        "Tướng đang nằm trong ô Tháp Cộng Hưởng không thể tăng cấp trực tiếp (Luật 21).");
            }
        }

        int currentBreakthroughLevel = Math.max(0, instance.getBreakthrough());
        if (instance.getLevel() <= 0) instance.setLevel(1);
        if (instance.getBreakthrough() < 0) instance.setBreakthrough(0);
        JsonNode canonicalHero = heroCatalog.getHero(instance.getOriginalHeroId());
        if (instance.getStars() <= 0) instance.setStars(canonicalHero.path("initialStar").asInt(1));
        JsonNode heroProgression = progressionCatalog.getHero(instance.getOriginalHeroId());
        boolean hasNextBreakthrough = false;
        for (JsonNode row : heroProgression.path("breakthroughs")) {
            JsonNode values = row.path("values");
            if (values.isArray() && values.size() == 8
                    && values.get(1).asInt(-1) == currentBreakthroughLevel + 1) {
                hasNextBreakthrough = true;
                break;
            }
        }
        if (!hasNextBreakthrough) {
            throw new IllegalStateException("Tướng đã đạt bậc đột phá tối đa theo dữ liệu APK.");
        }

        OriginalHeroBreakthrough current = progressionCatalog.getBreakthrough(
                instance.getOriginalHeroId(), currentBreakthroughLevel);
        OriginalHeroStarModel starModel = progressionCatalog.getStarModel(
                instance.getOriginalHeroId(), instance.getStars());
        int currentMaximumLevel = Math.min(starModel.maxLevel(), current.maxLevel());
        if (instance.getLevel() < currentMaximumLevel || instance.getLevel() >= starModel.maxLevel()) {
            throw new IllegalStateException("Chỉ có thể đột phá khi tướng chạm giới hạn cấp của bậc hiện tại.");
        }
        long requiredStones = 0L;
        long requiredGold = 0L;
        JsonNode requiredItems = current.requiredItems();
        if (!requiredItems.isArray()) {
            throw new IllegalStateException("Dữ liệu chi phí đột phá APK không hợp lệ.");
        }
        for (JsonNode item : requiredItems) {
            if (!item.isArray() || item.size() < 2) continue;
            long itemId = item.get(0).asLong(-1);
            long amount = item.get(1).asLong(-1);
            if (amount < 0) {
                throw new IllegalStateException("Dữ liệu số lượng vật phẩm đột phá không hợp lệ.");
            }
            if (itemId == 1001L) {
                requiredStones = Math.addExact(requiredStones, amount);
            } else if (itemId == 8001L) {
                requiredGold = Math.addExact(requiredGold, amount);
            } else {
                throw new IllegalStateException("Chưa hỗ trợ vật phẩm đột phá APK ID " + itemId + ".");
            }
        }
        if (player.getBreakthroughStones() < requiredStones || player.getGold() < requiredGold) {
            throw new IllegalStateException("Không đủ Đá Tiến Bậc hoặc Vàng để đột phá.");
        }

        player.setBreakthroughStones(player.getBreakthroughStones() - requiredStones);
        player.setGold(player.getGold() - requiredGold);
        instance.setBreakthrough(currentBreakthroughLevel + 1);
        playerRepository.save(player);
        heroRepository.save(instance);
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_BREAKTHROUGH, 1);
        }
        return getProgression(heroInstanceId);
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
        int maxLevel = resolveEffectiveMaxLevel(instance, starModel, starProgression, breakthrough);

        Map<String, Long> attributes = new LinkedHashMap<>();
        for (var attribute : starModel.attributes().entrySet()) {
            String name = progressionCatalog.getAttributeName(attribute.getKey());
            if (!name.isBlank()) attributes.put(name, attribute.getValue());
        }

        OriginalHeroCombatProfileService.CombatProfileDto combatProfile = combatProfileService != null
                ? combatProfileService.getOwnedProfile(instance.getId(), player.getId())
                : null;
        Map<Long, Integer> skillLevels = combatProfile != null
                ? combatProfile.unlockedSkillLevels()
                : resolveSkillLevels(originalHeroId, starProgression);
        HeroStatsDto computedStats = computeInstanceStats(player.getId(), instance, combatProfile);
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        boolean resonating = rs != null && rs.isHeroInResonance(player.getId(), instance.getId());
        return new InstanceProgressionDto(
                instance.getId(), originalHeroId, level, maxLevel, breakthroughLevel, stars, instance.getShards(),
                Map.copyOf(attributes), Map.copyOf(skillLevels), starModel, starProgression, breakthrough,
                source.path("starProgression").size(), source.path("breakthroughs").size(),
                computedStats,
                resonating
        );
    }

    private static int resolveEffectiveMaxLevel(
            OriginalHeroInstance instance,
            OriginalHeroStarModel starModel,
            OriginalHeroStarProgression starProgression,
            OriginalHeroBreakthrough breakthrough) {
        int baseMax = Math.min(starModel.maxLevel(), breakthrough.maxLevel());
        if (instance.getStars() >= 14
                || (instance.getStars() == 13 && (instance.getLiberationFireMask() & 0b1111) != 0)) {
            if (instance.getBreakthrough() >= 6) {
                int elevatedMax = Math.max(starModel.maxLevel(), starProgression != null ? starProgression.maxLevel() : 340);
                return Math.max(baseMax, Math.max(340, elevatedMax));
            }
        }
        return baseMax;
    }

    /** Chỉ số tướng của một người chơi bất kỳ, cùng công thức với màn chi tiết tướng của chính họ. */
    public HeroStatsDto statsOf(long playerId, OriginalHeroInstance instance,
                                OriginalHeroCombatProfileService.CombatProfileDto combatProfile) {
        return computeInstanceStats(playerId, instance, combatProfile);
    }

    private HeroStatsDto computeInstanceStats(
            Long playerId,
            OriginalHeroInstance instance,
            OriginalHeroCombatProfileService.CombatProfileDto combatProfile) {
        if (combatProfile == null || statCalculatorService == null) {
            return null;
        }
        List<OriginalEquipmentInstance> eqs = equipRepository != null
                ? equipRepository.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, instance.getId())
                : List.of();
        List<SigilInstance> sigils = sigilRepository != null
                ? sigilRepository.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, instance.getId())
                : List.of();
        List<TalentItemInstance> talents = talentRepository != null
                ? talentRepository.findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(playerId, instance.getId())
                : List.of();
        List<RelicInstance> relics = relicRepository != null
                ? relicRepository.findByPlayerIdAndEquippedOriginalHeroInstanceId(playerId, instance.getId())
                : List.of();
        // F20 (I2): áp dụng Kế Thừa Trang Bị (Luật 108) nếu tướng là con trong chuỗi kế thừa
        if (resonanceServiceProvider != null) {
            ResonanceService rs = resonanceServiceProvider.getIfAvailable();
            if (rs != null) {
                ResonanceService.EffectiveLoadout eff = rs.resolveEffectiveLoadout(playerId, instance.getId(), eqs, talents, sigils, relics);
                eqs = eff.equipments();
                sigils = eff.sigils();
                talents = eff.talents();
                relics = eff.relics();
            }
        }
        HeroRole role = OriginalHeroStatCalculatorService.mapHeroTypeToRole(combatProfile.base().type());
        int techLv = 0;
        if (guildTechRepository != null) {
            for (GuildTech t : guildTechRepository.findByPlayerId(playerId)) {
                if (t.getHeroRole() == role) {
                    techLv = t.getLevel();
                    break;
                }
            }
        }
        OriginalHeroExpansionService expSvc = expansionServiceProvider != null ? expansionServiceProvider.getIfAvailable() : null;
        HeroStatsDto stats = statCalculatorService.computeHeroStats(combatProfile, eqs, talents, sigils, relics, techLv);
        boolean isMagicHero = role == HeroRole.CONTROL || role == HeroRole.SUPPORT;
        // Cộng đồng bộ toàn bộ nguồn thưởng chỉ số đang có tác dụng khi ra trận (trừ Trận Pháp & Hào Quang Đội Hình)
        StatCalculatorService statCalc = statCalcProvider != null ? statCalcProvider.getIfAvailable() : null;
        if (statCalc != null) {
            OriginalDuelDiskService duelDiskSvc = duelDiskServiceProvider != null ? duelDiskServiceProvider.getIfAvailable() : null;
            if (duelDiskSvc != null) {
                var aura = duelDiskSvc.computeTeamAura(playerId);
                if (aura != null) stats = statCalc.applyDuelDiskAura(stats, aura);
            }
            OriginalGuildService guildSvc = guildServiceProvider != null ? guildServiceProvider.getIfAvailable() : null;
            if (guildSvc != null) {
                var aura = guildSvc.computeActiveAura(playerId);
                if (aura != null) stats = statCalc.applyDuelDiskAura(stats, aura);
            }
        }
        OriginalFavorService favorSvc = favorServiceProvider != null ? favorServiceProvider.getIfAvailable() : null;
        if (favorSvc != null) {
            Map<Integer, Long> favMap = favorSvc.computeFavorAttrMap(playerId);
            if (!favMap.isEmpty()) stats = statCalculatorService.applyOriginalAttrMap(stats, favMap, isMagicHero);
        }
        OriginalSupportService supportSvc = supportServiceProvider != null ? supportServiceProvider.getIfAvailable() : null;
        if (supportSvc != null) {
            Map<Integer, Long> supMap = supportSvc.computeTeamAttrMap(playerId);
            if (!supMap.isEmpty()) stats = statCalculatorService.applyOriginalAttrMap(stats, supMap, isMagicHero);
        }
        OriginalArtifactService artSvc = artifactServiceProvider != null ? artifactServiceProvider.getIfAvailable() : null;
        if (artSvc != null) {
            Map<Integer, Long> artMap = artSvc.computeTeamAttrMap(playerId);
            if (!artMap.isEmpty()) stats = statCalculatorService.applyOriginalAttrMap(stats, artMap, isMagicHero);
        }
        OriginalHallowsService hallowsSvc = hallowsServiceProvider != null ? hallowsServiceProvider.getIfAvailable() : null;
        if (hallowsSvc != null && combatProfile.base().race() > 0) {
            Map<Integer, Long> hallowsMap = hallowsSvc.computeAttrMapForHeroRace(playerId, combatProfile.base().race());
            if (hallowsMap != null && !hallowsMap.isEmpty()) {
                stats = statCalculatorService.applyOriginalAttrMap(stats, hallowsMap, isMagicHero);
            }
        }
        OriginalSupportVehicleService vehicleSvc = supportVehicleServiceProvider != null ? supportVehicleServiceProvider.getIfAvailable() : null;
        if (vehicleSvc != null) {
            Map<Integer, Long> vehicleMap = vehicleSvc.computeVehicleAttrMap(playerId);
            if (vehicleMap != null && !vehicleMap.isEmpty()) {
                stats = statCalculatorService.applyOriginalAttrMap(stats, vehicleMap, isMagicHero);
            }
        }
        if (expSvc != null) {
            Map<Integer, Long> expMap = expSvc.computeHeroAttrMap(instance.getId());
            if (!expMap.isEmpty()) stats = statCalculatorService.applyOriginalAttrMap(stats, expMap, isMagicHero);
        }
        return StatCalculatorService.withDisplayedGuards(stats, StatCalculatorService.mergeTalentAndSigilSkills(talents, sigils));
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
            int maxLevel,
            int currentBreakthrough,
            int currentStars,
            int shards,
            Map<String, Long> attributes,
            Map<Long, Integer> skillLevels,
            OriginalHeroStarModel starModel,
            OriginalHeroStarProgression currentStarProgression,
            OriginalHeroBreakthrough currentBreakthroughData,
            int availableStarLevels,
            int availableBreakthroughLevels,
            HeroStatsDto computedStats,
            boolean inResonance
    ) { }

    /** Kept for API compatibility while old clients may still send a retired prototype instance ID. */
    public static class LegacyHeroInstanceException extends IllegalStateException {
        public LegacyHeroInstanceException(String message) { super(message); }
    }
}
