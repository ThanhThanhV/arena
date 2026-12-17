package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.SkillDefinition;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SkillTargetType;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class CombatTeamBuilderService {

    public record TeamBuild(
            List<CombatUnit> units,
            FactionAuraDto aura,
            CombatEngineService.ArtifactCombatSpec artifactSpec,
            CombatEngineService.DuelDiskCombatSpec duelDiskSpec,
            long totalPower
    ) {
    }

    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final GuildTechRepository guildTechRepo;
    private final TalentItemRepository talentItemRepo;
    private final SigilRepository sigilRepo;
    private final RelicRepository relicRepo;
    private final ArtifactService artifactService;
    private final DuelDiskService duelDiskService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;
    private final OriginalHeroInstanceRepository originalHeroRepo;
    private final OriginalHeroCatalog originalHeroCatalog;
    private final OriginalHeroCombatProfileService originalCombatProfiles;
    private final OriginalEquipmentInstanceRepository originalEquipRepo;
    private final OriginalHeroStatCalculatorService originalStatCalc;
    private final OriginalHeroSkillAdapter originalSkillAdapter;

    public CombatTeamBuilderService(HeroInstanceRepository heroRepo,
                                    FormationSlotRepository slotRepo,
                                    EquipmentInstanceRepository equipmentRepo,
                                    GuildTechRepository guildTechRepo,
                                    TalentItemRepository talentItemRepo,
                                    SigilRepository sigilRepo,
                                    RelicRepository relicRepo,
                                    ArtifactService artifactService,
                                    DuelDiskService duelDiskService,
                                    GameCatalog catalog,
                                    StatCalculatorService statCalc) {
        this(heroRepo, slotRepo, equipmentRepo, guildTechRepo, talentItemRepo, sigilRepo, relicRepo,
                artifactService, duelDiskService, catalog, statCalc, null, null, null, null, null, null);
    }

    public CombatTeamBuilderService(HeroInstanceRepository heroRepo,
                                    FormationSlotRepository slotRepo,
                                    EquipmentInstanceRepository equipmentRepo,
                                    GuildTechRepository guildTechRepo,
                                    TalentItemRepository talentItemRepo,
                                    SigilRepository sigilRepo,
                                    RelicRepository relicRepo,
                                    ArtifactService artifactService,
                                    DuelDiskService duelDiskService,
                                    GameCatalog catalog,
                                    StatCalculatorService statCalc,
                                    OriginalHeroInstanceRepository originalHeroRepo,
                                    OriginalHeroCatalog originalHeroCatalog,
                                    OriginalHeroCombatProfileService originalCombatProfiles) {
        this(heroRepo, slotRepo, equipmentRepo, guildTechRepo, talentItemRepo, sigilRepo, relicRepo,
                artifactService, duelDiskService, catalog, statCalc,
                originalHeroRepo, originalHeroCatalog, originalCombatProfiles, null, null, null);
    }

    @Autowired
    public CombatTeamBuilderService(HeroInstanceRepository heroRepo,
                                    FormationSlotRepository slotRepo,
                                    EquipmentInstanceRepository equipmentRepo,
                                    GuildTechRepository guildTechRepo,
                                    TalentItemRepository talentItemRepo,
                                    SigilRepository sigilRepo,
                                    RelicRepository relicRepo,
                                    ArtifactService artifactService,
                                    DuelDiskService duelDiskService,
                                    GameCatalog catalog,
                                    StatCalculatorService statCalc,
                                    OriginalHeroInstanceRepository originalHeroRepo,
                                    OriginalHeroCatalog originalHeroCatalog,
                                    OriginalHeroCombatProfileService originalCombatProfiles,
                                    OriginalEquipmentInstanceRepository originalEquipRepo,
                                    OriginalHeroStatCalculatorService originalStatCalc,
                                    OriginalHeroSkillAdapter originalSkillAdapter) {
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.guildTechRepo = guildTechRepo;
        this.talentItemRepo = talentItemRepo;
        this.sigilRepo = sigilRepo;
        this.relicRepo = relicRepo;
        this.artifactService = artifactService;
        this.duelDiskService = duelDiskService;
        this.catalog = catalog;
        this.statCalc = statCalc;
        this.originalHeroRepo = originalHeroRepo;
        this.originalHeroCatalog = originalHeroCatalog;
        this.originalCombatProfiles = originalCombatProfiles;
        this.originalEquipRepo = originalEquipRepo;
        this.originalStatCalc = originalStatCalc;
        this.originalSkillAdapter = originalSkillAdapter;
    }

    public Map<HeroRole, Integer> loadGuildTechLevels(Long playerId) {
        Map<HeroRole, Integer> levels = new EnumMap<>(HeroRole.class);
        for (HeroRole role : HeroRole.values()) {
            levels.put(role, 0);
        }
        for (GuildTech tech : guildTechRepo.findByPlayerId(playerId)) {
            levels.put(tech.getHeroRole(), tech.getLevel());
        }
        return levels;
    }

    public Map<Long, List<EquipmentInstance>> loadEquipmentByHero(Long playerId) {
        Map<Long, List<EquipmentInstance>> eqByHero = new HashMap<>();
        for (EquipmentInstance eq : equipmentRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (eq.getEquippedHeroId() != null) {
                eqByHero.computeIfAbsent(eq.getEquippedHeroId(), k -> new ArrayList<>()).add(eq);
            }
        }
        return eqByHero;
    }

    public Map<Long, List<TalentItemInstance>> loadTalentsByHero(Long playerId) {
        Map<Long, List<TalentItemInstance>> byHero = new HashMap<>();
        for (TalentItemInstance ht : talentItemRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (ht.getEquippedHeroId() != null) {
                byHero.computeIfAbsent(ht.getEquippedHeroId(), k -> new ArrayList<>()).add(ht);
            }
        }
        return byHero;
    }

    public Map<Long, List<SigilInstance>> loadSigilsByHero(Long playerId) {
        Map<Long, List<SigilInstance>> byHero = new HashMap<>();
        for (SigilInstance s : sigilRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (s.getEquippedHeroId() != null) {
                byHero.computeIfAbsent(s.getEquippedHeroId(), k -> new ArrayList<>()).add(s);
            }
        }
        return byHero;
    }

    public Map<Long, List<RelicInstance>> loadRelicsByHero(Long playerId) {
        Map<Long, List<RelicInstance>> byHero = new HashMap<>();
        for (RelicInstance r : relicRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (r.getEquippedHeroId() != null) {
                byHero.computeIfAbsent(r.getEquippedHeroId(), k -> new ArrayList<>()).add(r);
            }
        }
        return byHero;
    }

    private Map<TalentCode, Integer> toSkillMap(List<TalentItemInstance> heroTalents, List<SigilInstance> heroSigils) {
        return StatCalculatorService.mergeTalentAndSigilSkills(heroTalents, heroSigils);
    }

    public HeroStatsDto computeFullUnitStats(HeroTemplate template,
                                             HeroInstance hero,
                                             List<EquipmentInstance> gear,
                                             Map<HeroRole, Integer> techLevels,
                                             CombatEngineService.ArtifactCombatSpec artifactSpec,
                                             int slotIndex,
                                             FormationPattern pattern,
                                             FactionAuraDto aura) {
        return computeFullUnitStats(template, hero, gear, List.of(), List.of(), techLevels, artifactSpec, slotIndex, pattern, aura);
    }

    public HeroStatsDto computeFullUnitStats(HeroTemplate template,
                                             HeroInstance hero,
                                             List<EquipmentInstance> gear,
                                             List<TalentItemInstance> talents,
                                             Map<HeroRole, Integer> techLevels,
                                             CombatEngineService.ArtifactCombatSpec artifactSpec,
                                             int slotIndex,
                                             FormationPattern pattern,
                                             FactionAuraDto aura) {
        return computeFullUnitStats(template, hero, gear, talents, List.of(), techLevels, artifactSpec, slotIndex, pattern, aura);
    }

    public HeroStatsDto computeFullUnitStats(HeroTemplate template,
                                             HeroInstance hero,
                                             List<EquipmentInstance> gear,
                                             List<TalentItemInstance> talents,
                                             List<SigilInstance> sigils,
                                             Map<HeroRole, Integer> techLevels,
                                             CombatEngineService.ArtifactCombatSpec artifactSpec,
                                             int slotIndex,
                                             FormationPattern pattern,
                                             FactionAuraDto aura) {
        return computeFullUnitStats(template, hero, gear, talents, sigils, List.of(), techLevels, artifactSpec, slotIndex, pattern, aura);
    }

    public HeroStatsDto computeFullUnitStats(HeroTemplate template,
                                             HeroInstance hero,
                                             List<EquipmentInstance> gear,
                                             List<TalentItemInstance> talents,
                                             List<SigilInstance> sigils,
                                             List<RelicInstance> relics,
                                             Map<HeroRole, Integer> techLevels,
                                             CombatEngineService.ArtifactCombatSpec artifactSpec,
                                             int slotIndex,
                                             FormationPattern pattern,
                                             FactionAuraDto aura) {
        HeroStatsDto base = statCalc.computeHeroStatsWithEquipment(template, hero, gear);
        int techLv = techLevels.getOrDefault(template.role(), 0);
        if (techLv > 0) {
            base = statCalc.applyGuildTech(base, template.role(), techLv);
        }
        base = statCalc.applyTalentsAndSigils(base, talents, sigils);
        base = statCalc.applyRelics(base, relics);
        base = statCalc.applyDuelDiskAura(base, duelDiskService.computeTeamAura(hero.getPlayerId()));
        if (artifactSpec != null) {
            base = statCalc.applyArtifactPassive(base, artifactSpec.definition(), artifactSpec.level());
        }
        return statCalc.applyFormationAndAura(base, slotIndex, pattern, aura);
    }

    public TeamBuild buildActiveFormationTeam(PlayerProfile profile) {
        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        boolean hasOriginalHeroes = slots.stream().anyMatch(slot -> slot.getOriginalHeroInstanceId() != null);
        if (hasOriginalHeroes) {
            if (slots.stream().anyMatch(slot -> slot.getOriginalHeroInstanceId() != null
                    && slot.getHeroInstanceId() != null)) {
                throw new IllegalStateException("Đội hình không được trộn tướng gốc và tướng prototype.");
            }
            return buildOriginalHeroFormationTeam(profile, slots);
        }

        // Khi bridge canonical được cấu hình, tuyệt đối không fallback sang đội hình prototype.
        if (originalHeroRepo != null) {
            if (originalHeroCatalog == null || originalCombatProfiles == null) {
                throw new IllegalStateException("Original hero combat bridge is not configured.");
            }
            List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
            OriginalHeroInstance defaultHero = owned.stream()
                    .filter(instance -> {
                        var source = originalHeroCatalog.getHero(instance.getOriginalHeroId());
                        return source != null && source.path("playable").asBoolean(false);
                    })
                    .filter(instance -> instance.getOriginalHeroId() == 12516L)
                    .findFirst()
                    .orElseGet(() -> owned.stream()
                            .filter(instance -> {
                                var source = originalHeroCatalog.getHero(instance.getOriginalHeroId());
                                return source != null && source.path("playable").asBoolean(false);
                            })
                            .findFirst()
                            .orElse(null));
            if (defaultHero == null) {
                // API đọc hồ sơ/đội hình vẫn cần hoạt động khi người chơi chưa có tướng gốc.
                // Các luồng thực sự bắt đầu trận sẽ từ chối đội hình rỗng ở OriginalMonsterBattleService.
                return new TeamBuild(List.of(),
                        new FactionAuraDto("Đội hình gốc", "Chưa bày trận.", 0.0, 0.0, 0.0),
                        null, null, 0L);
            }
            FormationSlot defaultSlot = new FormationSlot();
            defaultSlot.setPlayerId(profile.getId());
            defaultSlot.setSlotIndex(2);
            defaultSlot.setOriginalHeroInstanceId(defaultHero.getId());
            return buildOriginalHeroFormationTeam(profile, List.of(defaultSlot));
        }

        List<Long> slotHeroIds = slots.stream().map(FormationSlot::getHeroInstanceId).toList();
        return buildTeamFromSlotHeroIds(
                profile,
                slotHeroIds,
                "Chưa có tướng nào trong đội hình! Hãy vào tab Đội Hình để xếp tướng."
        );
    }

    /**
     * GĐ 4.5 + 4.6 + 4.7: Xây dựng đội hình chiến đấu chuẩn APK cho 97 tướng gốc.
     * Tính chỉ số thật từ TAB_Hero/TAB_BreakThrough/TAB_ElevateStar + nội tại + trang bị/ấn ký/thiên phú/bảo khí/Guild Tech/Duel Disk/Thần Khí,
     * biên dịch kỹ năng chủ động từ TAB_Skill + TAB_Buffer và áp dụng đầy đủ khắc chế & Hào Quang Hệ theo HeroRace (1..6).
     */
    private TeamBuild buildOriginalHeroFormationTeam(PlayerProfile profile, List<FormationSlot> slots) {
        if (originalHeroRepo == null || originalHeroCatalog == null || originalCombatProfiles == null) {
            throw new IllegalStateException("Original hero combat bridge is not configured.");
        }
        FormationPattern formationPattern = profile.getFormationPattern();
        if (formationPattern == null || !formationPattern.isOriginalApkArrangement()) {
            formationPattern = FormationPattern.APK_RING_WIND;
        }
        Map<Long, OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId())
                .stream().collect(Collectors.toMap(OriginalHeroInstance::getId, instance -> instance));

        Map<Long, List<OriginalEquipmentInstance>> origEqByHero = loadOriginalEquipmentByHero(profile.getId());
        Map<Long, List<TalentItemInstance>> origTalentsByHero = loadOriginalTalentsByHero(profile.getId());
        Map<Long, List<SigilInstance>> origSigilsByHero = loadOriginalSigilsByHero(profile.getId());
        Map<Long, List<RelicInstance>> origRelicsByHero = loadOriginalRelicsByHero(profile.getId());
        Map<HeroRole, Integer> techLevels = loadGuildTechLevels(profile.getId());
        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);
        DuelDiskService.DuelDiskFlatAura duelDiskAura = duelDiskService != null
                ? duelDiskService.computeTeamAura(profile.getId())
                : null;

        record DeployedOriginal(
                int slotIndex,
                OriginalHeroInstance instance,
                OriginalHeroCombatProfileService.CombatProfileDto profileData,
                com.fasterxml.jackson.databind.JsonNode heroJson,
                Faction faction,
                HeroRole role
        ) { }

        List<DeployedOriginal> deployed = new ArrayList<>();
        List<Faction> factions = new ArrayList<>();
        for (FormationSlot slot : slots) {
            Long instanceId = slot.getOriginalHeroInstanceId();
            if (instanceId == null) continue;
            OriginalHeroInstance instance = owned.get(instanceId);
            if (instance == null) {
                throw new IllegalStateException("Tướng gốc #" + instanceId + " không thuộc sở hữu của người chơi.");
            }
            var profileData = originalCombatProfiles.getOwnedProfile(instanceId, profile.getId());
            var base = profileData.base();
            var heroJson = originalHeroCatalog.getHero(profileData.originalHeroId());
            if (!heroJson.path("playable").asBoolean(false)) {
                throw new IllegalStateException("Tướng " + base.name() + " là NPC/placeholder, không thể ra trận.");
            }
            Faction faction = OriginalHeroStatCalculatorService.mapRaceToFaction(base.race());
            HeroRole role = OriginalHeroStatCalculatorService.mapHeroTypeToRole(base.type());
            factions.add(faction);
            deployed.add(new DeployedOriginal(slot.getSlotIndex(), instance, profileData, heroJson, faction, role));
            if (deployed.size() >= FormationPattern.MAX_TEAM_SIZE) break;
        }
        if (deployed.isEmpty()) {
            throw new IllegalStateException("Chưa có tướng gốc nào được xếp vào đội hình.");
        }

        FactionAuraDto aura = statCalc != null ? statCalc.computeFactionAura(factions) : null;
        if (aura == null) {
            aura = new FactionAuraDto("Đội hình gốc", "Chưa kích hoạt Hào Quang hệ.", 0.0, 0.0, 0.0);
        }

        List<CombatUnit> units = new ArrayList<>();
        long totalPower = 0L;
        for (DeployedOriginal d : deployed) {
            var profileData = d.profileData();
            var base = profileData.base();
            int gridCell = formationPattern.getGridCellForSlot(d.slotIndex());
            List<OriginalEquipmentInstance> eqs = origEqByHero.getOrDefault(d.instance().getId(), List.of());
            List<TalentItemInstance> heroTalents = origTalentsByHero.getOrDefault(d.instance().getId(), List.of());
            List<SigilInstance> heroSigils = origSigilsByHero.getOrDefault(d.instance().getId(), List.of());
            List<RelicInstance> heroRelics = origRelicsByHero.getOrDefault(d.instance().getId(), List.of());

            HeroStatsDto stats;
            if (originalStatCalc != null) {
                stats = originalStatCalc.computeFullCombatStats(
                        profileData, eqs, heroTalents, heroSigils, heroRelics,
                        techLevels.getOrDefault(d.role(), 0),
                        duelDiskAura, artifactSpec, gridCell, formationPattern, aura);
            } else {
                Map<Integer, Long> attributes = base.initialAttributes();
                long hp = Math.max(1L, attributes.getOrDefault(2, base.racialLife() / 10000L));
                long atk = Math.max(1L, attributes.getOrDefault(3, base.racialAttack() / 10000L));
                long def = Math.max(0L, attributes.getOrDefault(4, base.racialDefense() / 10000L));
                int spd = (int) Math.max(1L, attributes.getOrDefault(5, base.racialSpeed() / 10000L));
                double accuracy = attributes.getOrDefault(105, 10000L) / 10000.0;
                double critDamage = attributes.getOrDefault(106, 15000L) / 10000.0;
                long power = hp + atk * 5L + def * 2L + spd * 10L;
                stats = new HeroStatsDto(hp, atk, def, spd, 0.0,
                        0.0, critDamage, accuracy, 0.0, 0.0, 0.0, 0.0,
                        0.0, 0.0, 0.0, 0.0, power);
            }

            OriginalHeroSkillAdapter.CompiledKit kit = originalSkillAdapter != null
                    ? originalSkillAdapter.compile(profileData)
                    : new OriginalHeroSkillAdapter.CompiledKit(
                            profileData.normalAttack() == null || profileData.normalAttack().name().isBlank()
                                    ? "Đánh thường" : profileData.normalAttack().name(),
                            OriginalHeroSkillAdapter.unavailableSkill(),
                            OriginalHeroSkillAdapter.unavailableSkill(),
                            "", "",
                            d.role() == HeroRole.CONTROL || d.role() == HeroRole.SUPPORT);

            String activeModelId = (d.instance().getSelectedModelId() != null && !d.instance().getSelectedModelId().isBlank())
                    ? d.instance().getSelectedModelId()
                    : d.heroJson().path("modelId").asText();

            HeroTemplate originalCombatShell = new HeroTemplate(
                    "ORIGINAL_" + profileData.originalHeroId(),
                    base.name(), base.description(), d.faction(), d.role(),
                    base.quality() >= 16 ? Rarity.SSR : base.quality() >= 12 ? Rarity.SR : Rarity.R,
                    (int) Math.min(Integer.MAX_VALUE, stats.hp()),
                    (int) Math.min(Integer.MAX_VALUE, stats.atk()),
                    (int) Math.min(Integer.MAX_VALUE, stats.def()),
                    stats.spd(), stats.critRate(), kit.normalAttackName(),
                    kit.activeSkill1(), kit.ultimateSkill(),
                    kit.passiveName(), kit.passiveDesc(),
                    0.0, 0.0, 0.0, 0, 0.0,
                    null, "", "", 0.0,
                    "sanim_" + activeModelId, d.faction().getColorHex(), "#facc15");

            int tier = Math.max(1, profileData.breakthrough() + 1);
            // Kỹ năng gốc đã lấy đúng dòng TAB_Skill theo cấp mở khóa nên skillLevel = 1 (không nhân chồng multiplier prototype).
            CombatUnit unit = new CombatUnit("P_" + gridCell, true, gridCell, originalCombatShell,
                    profileData.level(), tier, 1, false, stats,
                    toSkillMap(heroTalents, heroSigils), true, kit.magicDamage());
            if (originalSkillAdapter != null) {
                unit.setGojoKit(originalSkillAdapter.buildGojoKit(profileData));
            }
            units.add(unit);
            totalPower += stats.combatPower();
        }
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = duelDiskService != null
                ? duelDiskService.buildCombatSpec(profile, units)
                : null;
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower);
    }

    private Map<Long, List<OriginalEquipmentInstance>> loadOriginalEquipmentByHero(Long playerId) {
        Map<Long, List<OriginalEquipmentInstance>> byHero = new HashMap<>();
        if (originalEquipRepo == null) return byHero;
        for (OriginalEquipmentInstance eq : originalEquipRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (eq.getEquippedOriginalHeroInstanceId() != null) {
                byHero.computeIfAbsent(eq.getEquippedOriginalHeroInstanceId(), k -> new ArrayList<>()).add(eq);
            }
        }
        return byHero;
    }

    private Map<Long, List<TalentItemInstance>> loadOriginalTalentsByHero(Long playerId) {
        Map<Long, List<TalentItemInstance>> byHero = new HashMap<>();
        for (TalentItemInstance ht : talentItemRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (ht.getEquippedOriginalHeroInstanceId() != null) {
                byHero.computeIfAbsent(ht.getEquippedOriginalHeroInstanceId(), k -> new ArrayList<>()).add(ht);
            }
        }
        return byHero;
    }

    private Map<Long, List<SigilInstance>> loadOriginalSigilsByHero(Long playerId) {
        Map<Long, List<SigilInstance>> byHero = new HashMap<>();
        for (SigilInstance s : sigilRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (s.getEquippedOriginalHeroInstanceId() != null) {
                byHero.computeIfAbsent(s.getEquippedOriginalHeroInstanceId(), k -> new ArrayList<>()).add(s);
            }
        }
        return byHero;
    }

    private Map<Long, List<RelicInstance>> loadOriginalRelicsByHero(Long playerId) {
        Map<Long, List<RelicInstance>> byHero = new HashMap<>();
        for (RelicInstance r : relicRepo.findByPlayerIdOrderByIdAsc(playerId)) {
            if (r.getEquippedOriginalHeroInstanceId() != null) {
                byHero.computeIfAbsent(r.getEquippedOriginalHeroInstanceId(), k -> new ArrayList<>()).add(r);
            }
        }
        return byHero;
    }

    public TeamBuild buildTeamFromSlotHeroIds(PlayerProfile profile, List<Long> slotHeroIds, String emptyError) {
        return buildFromSlots(profile, slotHeroIds, emptyError, true);
    }

    /** Nhóm 3: đội thủ Đấu Trường của người chơi khác, đứng phía địch (playerSide=false, id "E_", không Duel Disk). */
    public TeamBuild buildEnemyTeamFromSlotHeroIds(PlayerProfile profile, List<Long> slotHeroIds, String emptyError) {
        return buildFromSlots(profile, slotHeroIds, emptyError, false);
    }

    private TeamBuild buildFromSlots(PlayerProfile profile, List<Long> slotHeroIds, String emptyError, boolean playerSide) {
        Map<Long, HeroInstance> heroMap = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .collect(Collectors.toMap(HeroInstance::getId, h -> h));
        Map<Long, List<EquipmentInstance>> eqByHero = loadEquipmentByHero(profile.getId());
        Map<Long, List<TalentItemInstance>> talentsByHero = loadTalentsByHero(profile.getId());
        Map<Long, List<SigilInstance>> sigilsByHero = loadSigilsByHero(profile.getId());
        Map<Long, List<RelicInstance>> relicsByHero = loadRelicsByHero(profile.getId());
        Map<HeroRole, Integer> techLevels = loadGuildTechLevels(profile.getId());
        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);

        record Deployed(int slotIndex, HeroInstance hero, HeroTemplate tpl) {
        }
        List<Deployed> deployed = new ArrayList<>();
        List<Faction> factions = new ArrayList<>();

        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, slotHeroIds.size()); i++) {
            Long heroId = slotHeroIds.get(i);
            if (heroId != null && heroId > 0) {
                HeroInstance h = heroMap.get(heroId);
                if (h != null) {
                    HeroTemplate t = catalog.getHero(h.getTemplateCode());
                    factions.add(t.faction());
                    deployed.add(new Deployed(i, h, t));
                }
            }
        }
        if (deployed.isEmpty()) {
            throw new IllegalStateException(emptyError);
        }

        FactionAuraDto aura = statCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        long totalPower = 0L;
        for (Deployed d : deployed) {
            int gridCell = profile.getFormationPattern().getGridCellForSlot(d.slotIndex());
            List<EquipmentInstance> gear = eqByHero.getOrDefault(d.hero().getId(), List.of());
            List<TalentItemInstance> heroTalents = talentsByHero.getOrDefault(d.hero().getId(), List.of());
            List<SigilInstance> heroSigils = sigilsByHero.getOrDefault(d.hero().getId(), List.of());
            List<RelicInstance> heroRelics = relicsByHero.getOrDefault(d.hero().getId(), List.of());
            HeroStatsDto effective = computeFullUnitStats(
                    d.tpl(), d.hero(), gear, heroTalents, heroSigils, heroRelics, techLevels, artifactSpec,
                    gridCell, profile.getFormationPattern(), aura
            );
            totalPower += effective.combatPower();
            units.add(new CombatUnit((playerSide ? "P_" : "E_") + gridCell, playerSide, gridCell, d.tpl(), d.hero().getLevel(), d.hero().getTier(),
                    statCalc.getSkillLevelForStars(d.hero().getStars()), false, effective, toSkillMap(heroTalents, heroSigils), true));
        }
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = playerSide ? duelDiskService.buildCombatSpec(profile, units) : null;
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower);
    }

    public TeamBuild buildMonoFactionTeam(PlayerProfile profile, Faction faction) {
        Map<Long, List<EquipmentInstance>> eqByHero = loadEquipmentByHero(profile.getId());
        Map<Long, List<TalentItemInstance>> talentsByHero = loadTalentsByHero(profile.getId());
        Map<Long, List<SigilInstance>> sigilsByHero = loadSigilsByHero(profile.getId());
        Map<Long, List<RelicInstance>> relicsByHero = loadRelicsByHero(profile.getId());
        Map<HeroRole, Integer> techLevels = loadGuildTechLevels(profile.getId());
        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);

        List<HeroInstance> matching = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .filter(h -> catalog.getHero(h.getTemplateCode()).faction() == faction)
                .sorted(Comparator
                        .comparing((HeroInstance h) -> catalog.getHero(h.getTemplateCode()).role() == HeroRole.TANK ? 0 : 1)
                        .thenComparing(Comparator.comparingLong((HeroInstance h) -> {
                            HeroTemplate t = catalog.getHero(h.getTemplateCode());
                            HeroStatsDto base = statCalc.computeHeroStatsWithEquipment(t, h, eqByHero.getOrDefault(h.getId(), List.of()));
                            HeroStatsDto withTech = statCalc.applyGuildTech(base, t.role(), techLevels.getOrDefault(t.role(), 0));
                            HeroStatsDto withTS = statCalc.applyTalentsAndSigils(
                                    withTech,
                                    talentsByHero.getOrDefault(h.getId(), List.of()),
                                    sigilsByHero.getOrDefault(h.getId(), List.of())
                            );
                            return statCalc.applyRelics(withTS, relicsByHero.getOrDefault(h.getId(), List.of())).combatPower();
                        }).reversed()))
                .limit(FormationPattern.MAX_TEAM_SIZE)
                .toList();

        if (matching.isEmpty()) {
            throw new IllegalStateException("Bạn chưa sở hữu anh hùng nào thuộc hệ " + faction.getDisplayName() + ".");
        }

        List<Faction> factions = matching.stream().map(h -> faction).toList();
        FactionAuraDto aura = statCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        long totalPower = 0L;
        for (int i = 0; i < matching.size(); i++) {
            HeroInstance h = matching.get(i);
            HeroTemplate t = catalog.getHero(h.getTemplateCode());
            int gridCell = profile.getFormationPattern().getGridCellForSlot(i);
            List<EquipmentInstance> gear = eqByHero.getOrDefault(h.getId(), List.of());
            List<TalentItemInstance> heroTalents = talentsByHero.getOrDefault(h.getId(), List.of());
            List<SigilInstance> heroSigils = sigilsByHero.getOrDefault(h.getId(), List.of());
            List<RelicInstance> heroRelics = relicsByHero.getOrDefault(h.getId(), List.of());
            HeroStatsDto effective = computeFullUnitStats(
                    t, h, gear, heroTalents, heroSigils, heroRelics, techLevels, artifactSpec, gridCell, profile.getFormationPattern(), aura
            );
            totalPower += effective.combatPower();
            units.add(new CombatUnit("P_" + gridCell, true, gridCell, t, h.getLevel(), h.getTier(),
                    statCalc.getSkillLevelForStars(h.getStars()), false, effective, toSkillMap(heroTalents, heroSigils), true));
        }
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = duelDiskService.buildCombatSpec(profile, units);
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower);
    }
}
