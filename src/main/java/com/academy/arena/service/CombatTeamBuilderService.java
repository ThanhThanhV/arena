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
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class CombatTeamBuilderService {

    public record TeamBuild(
            List<CombatUnit> units,
            FactionAuraDto aura,
            CombatEngineService.ArtifactCombatSpec artifactSpec,
            CombatEngineService.DuelDiskCombatSpec duelDiskSpec,
            long totalPower,
            CombatEngineService.SupportCombatSpec supportSpec,
            CombatEngineService.SupportVehicleCombatSpec vehicleSpec,
            CombatUnit reinforcementUnit
    ) {
        public TeamBuild(
                List<CombatUnit> units,
                FactionAuraDto aura,
                CombatEngineService.ArtifactCombatSpec artifactSpec,
                CombatEngineService.DuelDiskCombatSpec duelDiskSpec,
                long totalPower,
                CombatEngineService.SupportCombatSpec supportSpec
        ) {
            this(units, aura, artifactSpec, duelDiskSpec, totalPower, supportSpec, null, null);
        }

        public TeamBuild(
                List<CombatUnit> units,
                FactionAuraDto aura,
                CombatEngineService.ArtifactCombatSpec artifactSpec,
                CombatEngineService.DuelDiskCombatSpec duelDiskSpec,
                long totalPower
        ) {
            this(units, aura, artifactSpec, duelDiskSpec, totalPower, null, null, null);
        }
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
    private OriginalArtifactService originalArtifactService;
    private OriginalGuildService originalGuildService;
    private com.academy.arena.repository.GuildMemberRepository guildMemberRepo;
    private OriginalFavorService originalFavorService;
    private OriginalHeroExpansionService originalHeroExpansionService;
    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;
    private PersistenceFlushScope flushScope;

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

    @Autowired(required = false)
    public void setFlushScope(PersistenceFlushScope flushScope) {
        this.flushScope = flushScope;
    }

    @Autowired(required = false)
    public void setOriginalHeroExpansionService(@org.springframework.context.annotation.Lazy OriginalHeroExpansionService originalHeroExpansionService) {
        this.originalHeroExpansionService = originalHeroExpansionService;
    }

    @Autowired(required = false)
    public void setOriginalArtifactService(@org.springframework.context.annotation.Lazy OriginalArtifactService originalArtifactService) {
        this.originalArtifactService = originalArtifactService;
    }

    @Autowired(required = false)
    public void setOriginalGuildService(@org.springframework.context.annotation.Lazy OriginalGuildService originalGuildService) {
        this.originalGuildService = originalGuildService;
    }

    @Autowired(required = false)
    public void setGuildMemberRepo(com.academy.arena.repository.GuildMemberRepository guildMemberRepo) {
        this.guildMemberRepo = guildMemberRepo;
    }

    private OriginalRoleTitleService roleTitleService;

    @Autowired(required = false)
    public void setRoleTitleService(@org.springframework.context.annotation.Lazy OriginalRoleTitleService roleTitleService) {
        this.roleTitleService = roleTitleService;
    }

    @Autowired(required = false)
    public void setOriginalFavorService(@org.springframework.context.annotation.Lazy OriginalFavorService originalFavorService) {
        this.originalFavorService = originalFavorService;
    }

    private static DuelDiskService.DuelDiskFlatAura mergeFlatAura(DuelDiskService.DuelDiskFlatAura a, DuelDiskService.DuelDiskFlatAura b) {
        if (a == null) return b;
        if (b == null) return a;
        return new DuelDiskService.DuelDiskFlatAura(
                a.hp() + b.hp(),
                a.atk() + b.atk(),
                a.def() + b.def(),
                a.spd() + b.spd(),
                a.extraPower() + b.extraPower()
        );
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
        // Luật 15 #3 (TAB_Describe[870]): rời Bang sẽ tạm mất hiệu lực Kỹ năng Bang; vào Bang mới tự khôi phục cấp đã nâng.
        if (guildMemberRepo != null) {
            boolean inGuild = guildMemberRepo.findByPlayerId(playerId)
                    .map(m -> m.getGuildId() != null)
                    .orElse(false);
            if (!inGuild) {
                return levels;
            }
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
        // PERF-2: dựng đội hình chỉ đọc dữ liệu → không auto-flush/dirty-check lại toàn bộ persistence context ở mỗi truy vấn
        return PersistenceFlushScope.readMostly(flushScope, () -> buildActiveFormationTeamInternal(profile));
    }

    private TeamBuild buildActiveFormationTeamInternal(PlayerProfile profile) {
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
     * C5 — Xây dựng đội hình Tháp Hệ gốc (UILine.lua:6002): chỉ cho phép tướng gốc thuộc đúng {@code requiredHeroRace}
     * (1=Khoa Học, 2=Ma Pháp, 3=Chiến Đấu, 4=Thần Minh, 5=Ác Ma) hoặc {@code 7} (Hỗn Loạn).
     * Ưu tiên các tướng hợp lệ đang có trong đội hình chính, sau đó bổ sung tướng mạnh nhất còn lại tới tối đa 5 tướng.
     */
    public TeamBuild buildOriginalRaceTeam(PlayerProfile profile, int requiredHeroRace) {
        if (originalHeroRepo == null || originalHeroCatalog == null || originalCombatProfiles == null) {
            throw new IllegalStateException("Original hero combat bridge is not configured.");
        }
        List<OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<Long, OriginalHeroInstance> eligibleById = new HashMap<>();
        List<OriginalHeroInstance> eligible = new ArrayList<>();
        for (OriginalHeroInstance inst : owned) {
            var source = originalHeroCatalog.getHero(inst.getOriginalHeroId());
            if (source == null || !source.path("playable").asBoolean(false)) continue;
            int race = source.path("race").asInt(0);
            if (race == requiredHeroRace || race == 7) {
                eligible.add(inst);
                eligibleById.put(inst.getId(), inst);
            }
        }
        if (eligible.isEmpty()) {
            return new TeamBuild(List.of(),
                    new FactionAuraDto("Tháp Hệ", "Chưa có anh hùng hệ phù hợp.", 0.0, 0.0, 0.0),
                    null, null, 0L);
        }
        List<OriginalHeroInstance> picked = new ArrayList<>(5);
        List<FormationSlot> activeSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        for (FormationSlot s : activeSlots) {
            if (picked.size() >= 5) break;
            Long oid = s.getOriginalHeroInstanceId();
            if (oid != null && eligibleById.containsKey(oid)) {
                OriginalHeroInstance inst = eligibleById.remove(oid);
                if (inst != null) picked.add(inst);
            }
        }
        eligible.stream()
                .filter(inst -> eligibleById.containsKey(inst.getId()))
                .sorted(Comparator.comparingInt(OriginalHeroInstance::getStars).reversed()
                        .thenComparing(Comparator.comparingInt(OriginalHeroInstance::getLevel).reversed())
                        .thenComparing(Comparator.comparingInt(OriginalHeroInstance::getBreakthrough).reversed())
                        .thenComparingLong(OriginalHeroInstance::getId))
                .limit(Math.max(0, 5 - picked.size()))
                .forEach(picked::add);

        List<FormationSlot> syntheticSlots = new ArrayList<>(picked.size());
        for (int i = 0; i < picked.size(); i++) {
            FormationSlot slot = new FormationSlot();
            slot.setPlayerId(profile.getId());
            slot.setSlotIndex(i);
            slot.setOriginalHeroInstanceId(picked.get(i).getId());
            syntheticSlots.add(slot);
        }
        return buildOriginalHeroFormationTeam(profile, syntheticSlots);
    }

    /** Xây dựng đội hình tướng gốc từ danh sách originalHeroInstanceId chỉ định (VD: đội phòng thủ Đấu Trường). */
    public TeamBuild buildOriginalTeamForSlotIds(PlayerProfile profile, List<Long> slotHeroIds) {
        if (profile == null || slotHeroIds == null || originalHeroRepo == null) {
            return new TeamBuild(List.of(), null, null, null, 0L);
        }
        Set<Long> ownedOriginalIds = new HashSet<>();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).forEach(h -> ownedOriginalIds.add(h.getId()));
        List<FormationSlot> syntheticSlots = new ArrayList<>();
        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, slotHeroIds.size()); i++) {
            Long id = slotHeroIds.get(i);
            if (id != null && id > 0 && ownedOriginalIds.contains(id)) {
                FormationSlot slot = new FormationSlot();
                slot.setPlayerId(profile.getId());
                slot.setSlotIndex(i);
                slot.setOriginalHeroInstanceId(id);
                syntheticSlots.add(slot);
            }
        }
        if (syntheticSlots.isEmpty()) {
            return new TeamBuild(List.of(), null, null, null, 0L);
        }
        return buildOriginalHeroFormationTeam(profile, syntheticSlots);
    }

    /**
     * GĐ 4.5 + 4.6 + 4.7: Xây dựng đội hình chiến đấu chuẩn APK cho 97 tướng gốc.
     * Tính chỉ số thật từ TAB_Hero/TAB_BreakThrough/TAB_ElevateStar + nội tại + trang bị/ấn ký/thiên phú/bảo khí/Guild Tech/Duel Disk/Thần Khí,
     * biên dịch kỹ năng chủ động từ TAB_Skill + TAB_Buffer và áp dụng đầy đủ khắc chế & Hào Quang Hệ theo HeroRace (1..6).
     */
    private OriginalDuelDiskService originalDuelDiskService;
    private OriginalSupportService originalSupportService;
    private OriginalHallowsService originalHallowsService;
    private OriginalSupportVehicleService originalSupportVehicleService;
    private com.academy.arena.repository.OriginalModeLineupRepository originalModeLineupRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalModeLineupRepo(com.academy.arena.repository.OriginalModeLineupRepository originalModeLineupRepo) {
        this.originalModeLineupRepo = originalModeLineupRepo;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalDuelDiskService(OriginalDuelDiskService originalDuelDiskService) {
        this.originalDuelDiskService = originalDuelDiskService;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalSupportService(OriginalSupportService originalSupportService) {
        this.originalSupportService = originalSupportService;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalHallowsService(OriginalHallowsService originalHallowsService) {
        this.originalHallowsService = originalHallowsService;
    }

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setOriginalSupportVehicleService(OriginalSupportVehicleService originalSupportVehicleService) {
        this.originalSupportVehicleService = originalSupportVehicleService;
    }

    /**
     * Tích hợp I4 ({@code lineup_pb.LINEUPTYPE}): dựng đội hình theo loại chế độ (vd: 1=Ra Trận, 2=Tháp,
     * 3=Phó bản, 6=Phòng thủ Đấu Trường…). Nếu chế độ chưa tùy chỉnh đội riêng sẽ dùng đội Ra Trận (loại 1).
     */
    public TeamBuild buildModeFormationTeam(PlayerProfile profile, int lineupType) {
        return PersistenceFlushScope.readMostly(flushScope, () -> buildModeFormationTeamInternal(profile, lineupType));
    }

    private TeamBuild buildModeFormationTeamInternal(PlayerProfile profile, int lineupType) {
        if (lineupType == com.academy.arena.domain.enums.OriginalLineupType.LEVEL.getCode()
                || originalModeLineupRepo == null
                || originalHeroRepo == null) {
            return buildActiveFormationTeamInternal(profile);
        }
        var savedOpt = originalModeLineupRepo.findByPlayerIdAndLineupType(profile.getId(), lineupType);
        if (savedOpt.isEmpty()) {
            return buildActiveFormationTeamInternal(profile);
        }
        var saved = savedOpt.get();
        Set<Long> ownedIds = new HashSet<>();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).forEach(h -> ownedIds.add(h.getId()));
        List<FormationSlot> syntheticSlots = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            Long id = saved.getSlotInstanceId(i);
            if (id != null && ownedIds.contains(id)) {
                FormationSlot slot = new FormationSlot();
                slot.setPlayerId(profile.getId());
                slot.setSlotIndex(i);
                slot.setOriginalHeroInstanceId(id);
                syntheticSlots.add(slot);
            }
        }
        if (syntheticSlots.isEmpty()) {
            return buildActiveFormationTeamInternal(profile);
        }
        return buildOriginalHeroFormationTeamInternal(profile, syntheticSlots, saved.getFormationPattern(),
                saved.getReliefInstanceId(), true);
    }

    /**
     * Xem trước lực chiến cho đội hình đang bày (chưa lưu) — dùng đúng luồng dựng đội như màn hình chính
     * ({@link #buildActiveFormationTeam}) để hai nơi hiển thị cùng một con số.
     */
    public TeamBuild buildOriginalPreviewTeam(PlayerProfile profile, List<Long> slotHeroIds, FormationPattern pattern) {
        return buildOriginalPreviewTeam(profile, slotHeroIds, pattern, null);
    }

    public TeamBuild buildOriginalPreviewTeam(PlayerProfile profile, List<Long> slotHeroIds,
                                              FormationPattern pattern, Long reliefInstanceId) {
        if (profile == null || slotHeroIds == null || originalHeroRepo == null) {
            return new TeamBuild(List.of(), null, null, null, 0L);
        }
        Set<Long> ownedOriginalIds = new HashSet<>();
        originalHeroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).forEach(h -> ownedOriginalIds.add(h.getId()));
        List<FormationSlot> syntheticSlots = new ArrayList<>();
        Set<Long> seen = new HashSet<>();
        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, slotHeroIds.size()); i++) {
            Long id = slotHeroIds.get(i);
            if (id != null && id > 0 && ownedOriginalIds.contains(id) && seen.add(id)) {
                FormationSlot slot = new FormationSlot();
                slot.setPlayerId(profile.getId());
                slot.setSlotIndex(i);
                slot.setOriginalHeroInstanceId(id);
                syntheticSlots.add(slot);
            }
        }
        if (syntheticSlots.isEmpty()) {
            return new TeamBuild(List.of(), null, null, null, 0L);
        }
        return PersistenceFlushScope.readMostly(flushScope,
                () -> buildOriginalHeroFormationTeamInternal(profile, syntheticSlots, pattern, reliefInstanceId, true));
    }

    private TeamBuild buildOriginalHeroFormationTeam(PlayerProfile profile, List<FormationSlot> slots) {
        return PersistenceFlushScope.readMostly(flushScope,
                () -> buildOriginalHeroFormationTeamInternal(profile, slots, null, null, false));
    }

    private TeamBuild buildOriginalHeroFormationTeamInternal(PlayerProfile profile, List<FormationSlot> slots,
                                                             FormationPattern patternOverride,
                                                             Long reliefInstanceIdOverride,
                                                             boolean explicitReliefOverride) {
        if (originalHeroRepo == null || originalHeroCatalog == null || originalCombatProfiles == null) {
            throw new IllegalStateException("Original hero combat bridge is not configured.");
        }
        FormationPattern formationPattern = patternOverride != null ? patternOverride : profile.getFormationPattern();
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
        CombatEngineService.ArtifactCombatSpec origArtSpec = originalArtifactService != null
                ? originalArtifactService.getEquippedCombatSpec(profile.getId())
                : null;
        CombatEngineService.ArtifactCombatSpec artifactSpec = origArtSpec != null
                ? origArtSpec
                : artifactService.getEquippedCombatSpec(profile);
        // Dùng duy nhất Duel Disk gốc khi có OriginalDuelDiskService; KHÔNG fallback sang prototype cũ tránh cộng chỉ số ảo.
        DuelDiskService.DuelDiskFlatAura origDiskAura = originalDuelDiskService != null
                ? originalDuelDiskService.computeTeamAura(profile.getId())
                : null;
        DuelDiskService.DuelDiskFlatAura duelDiskAura = originalDuelDiskService != null
                ? origDiskAura
                : (duelDiskService != null ? duelDiskService.computeTeamAura(profile.getId()) : null);
        // Tiếp Ứng & Thần Khí gốc mang nhiều thuộc tính % và chỉ số phụ (10..12, 102..112) nên nạp trọn bộ Map<attrId, val>
        Map<Integer, Long> supportAttrMap = originalSupportService != null
                ? originalSupportService.computeTeamAttrMap(profile.getId())
                : Map.of();
        Map<Integer, Long> origArtAttrMap = originalArtifactService != null
                ? originalArtifactService.computeTeamAttrMap(profile.getId())
                : Map.of();
        DuelDiskService.DuelDiskFlatAura guildActiveAura = originalGuildService != null
                ? originalGuildService.computeActiveAura(profile.getId())
                : null;
        if (guildActiveAura != null) {
            duelDiskAura = mergeFlatAura(duelDiskAura, guildActiveAura);
        }
        // Hảo Cảm và tôn hiệu đang đeo đều cộng cho cả đội
        Map<Integer, Long> favorAttrMap = new HashMap<>(originalFavorService != null
                ? originalFavorService.computeFavorAttrMap(profile.getId())
                : Map.of());
        if (roleTitleService != null) roleTitleService.attrMap(profile).forEach((k, v) -> favorAttrMap.merge(k, v, Long::sum));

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
            // F20 (I3): áp dụng Kế Thừa Trang Bị (Luật 108) vào chiến đấu thật
            if (resonanceServiceProvider != null) {
                ResonanceService rs = resonanceServiceProvider.getIfAvailable();
                ResonanceService.InheritedLoadoutOverlay inh = rs != null
                        ? rs.resolveInheritedLoadout(profile.getId(), d.instance().getId()) : null;
                if (inh != null) {
                    if (inh.equips() != null && !inh.equips().isEmpty()) eqs = inh.equips();
                    if (inh.sigils() != null) heroSigils = inh.sigils();
                    if (inh.talents() != null) heroTalents = inh.talents();
                    if (inh.relics() != null) heroRelics = inh.relics();
                }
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

            HeroStatsDto stats;
            if (originalStatCalc != null) {
                stats = originalStatCalc.computeHeroStats(
                        profileData, eqs, heroTalents, heroSigils, heroRelics,
                        techLevels.getOrDefault(d.role(), 0));
                if (duelDiskAura != null && statCalc != null) {
                    stats = statCalc.applyDuelDiskAura(stats, duelDiskAura);
                }
                if (!supportAttrMap.isEmpty()) {
                    stats = originalStatCalc.applyOriginalAttrMap(stats, supportAttrMap, kit.magicDamage());
                }
                if (!origArtAttrMap.isEmpty()) {
                    stats = originalStatCalc.applyOriginalAttrMap(stats, origArtAttrMap, kit.magicDamage());
                }
                if (!favorAttrMap.isEmpty()) {
                    stats = originalStatCalc.applyOriginalAttrMap(stats, favorAttrMap, kit.magicDamage());
                }
                // Cộng trọn bộ 9 thuộc tính Thánh Văn theo hệ + Ánh Sáng Đa Sắc (F29 — TAB_HallowsLevel / Adv / Strengthen)
                if (originalHallowsService != null && base.race() > 0) {
                    Map<Integer, Long> hallowsMap = originalHallowsService.computeAttrMapForHeroRace(profile.getId(), base.race());
                    if (hallowsMap != null && !hallowsMap.isEmpty()) {
                        stats = originalStatCalc.applyOriginalAttrMap(stats, hallowsMap, kit.magicDamage());
                    }
                }
                // F30 — Cộng HP/Công cường hóa Chiến Xa (TAB_SupportUpgrade); buff cải tạo chỉ có 2 hiệp đầu trong trận (Q32)
                if (originalSupportVehicleService != null) {
                    Map<Integer, Long> vehicleMap = originalSupportVehicleService.computeVehicleAttrMap(profile.getId());
                    if (vehicleMap != null && !vehicleMap.isEmpty()) {
                        stats = originalStatCalc.applyOriginalAttrMap(stats, vehicleMap, kit.magicDamage());
                    }
                }
                // Cộng trọn bộ 35 thuộc tính của 6 hệ thống mở rộng trên tướng (E7/E6/E5/E3)
                if (originalHeroExpansionService != null) {
                    Map<Integer, Long> expMap = originalHeroExpansionService.computeHeroAttrMap(d.instance().getId());
                    if (!expMap.isEmpty()) {
                        stats = originalStatCalc.applyOriginalAttrMap(stats, expMap, kit.magicDamage());
                    }
                }
                if (artifactSpec != null && statCalc != null) {
                    stats = statCalc.applyArtifactPassive(stats, artifactSpec.definition(), artifactSpec.level());
                }
                if (statCalc != null) {
                    stats = statCalc.applyFormationAndAura(stats, gridCell, formationPattern, aura);
                }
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

            Map<TalentCode, Integer> skillMap = toSkillMap(heroTalents, heroSigils);
            stats = StatCalculatorService.applyInBattleTalents(stats, skillMap, originalHeroExpansionService != null
                    && originalHeroExpansionService.ignoresSluggishSlow(d.instance().getId()));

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
                    kit.combatPassiveType(), kit.passive2Name(), kit.passive2Desc(), kit.passive2Value(),
                    "sanim_" + activeModelId, d.faction().getColorHex(), "#facc15");

            int tier = Math.max(1, profileData.breakthrough() + 1);
            // Kỹ năng gốc đã lấy đúng dòng TAB_Skill theo cấp mở khóa nên skillLevel = 1 (không nhân chồng multiplier prototype).
            CombatUnit unit = new CombatUnit("P_" + gridCell, true, gridCell, originalCombatShell,
                    profileData.level(), tier, 1, false, stats,
                    skillMap, true, kit.magicDamage());
            unit.setPassiveCounterChance(kit.passiveCounterChance());
            if (originalSkillAdapter != null) {
                unit.setGojoKit(originalSkillAdapter.buildGojoKit(profileData));
                if (originalHeroExpansionService != null) {
                    unit.setExpansionSkills(originalHeroExpansionService.computeCombatExtras(d.instance().getId()));
                }
                unit.setCurseKit(originalSkillAdapter.buildCurseKit(profileData)); unit.setSkillExtras(originalSkillAdapter.buildSkillExtras(profileData));
                unit.setThorAssistSpec(originalSkillAdapter.buildThorAssistSpec(profileData));
                unit.setPassiveKit(originalSkillAdapter.buildPassiveKit(profileData));
                if (originalStatCalc != null) unit.setTreasureSuitKit(originalStatCalc.buildTreasureSuitKit(heroRelics));
                unit.setSoulBarrierExpireHealPct(originalSkillAdapter.buildSoulBarrierExpireHealPct(profileData));
                unit.setTransformKit(originalSkillAdapter.buildTransformKit(profileData, "sanim_" + activeModelId));
            }
            units.add(unit);
            totalPower += stats.combatPower();
        }
        // Dùng duy nhất Duel Disk gốc khi có OriginalDuelDiskService: chưa cài thẻ vào ô thì KHÔNG tự thi triển.
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = originalDuelDiskService != null
                ? originalDuelDiskService.buildCombatSpec(profile, units)
                : (duelDiskService != null ? duelDiskService.buildCombatSpec(profile, units) : null);
        CombatEngineService.SupportCombatSpec supportSpec = originalSupportService != null
                ? originalSupportService.buildCombatSpec(profile.getId())
                : null;
        CombatEngineService.SupportVehicleCombatSpec vehicleSpec = originalSupportVehicleService != null
                ? originalSupportVehicleService.buildCombatSpec(profile.getId())
                : null;

        // Dựng Viện Quân (tướng thứ 6 ngồi trên Chiến Xa) nếu người chơi đã xếp và không trùng 5 tướng chính
        CombatUnit reinforcementUnit = null;
        Long reliefId = explicitReliefOverride
                ? reliefInstanceIdOverride
                : (originalSupportVehicleService != null ? originalSupportVehicleService.getMainReliefHeroInstanceId(profile.getId()) : null);
        Set<Long> mainInstanceIds = deployed.stream().map(d -> d.instance().getId()).collect(Collectors.toSet());
        if (reliefId != null && !mainInstanceIds.contains(reliefId)) {
            OriginalHeroInstance rInst = owned.get(reliefId);
            if (rInst != null) {
                var rHeroJson = originalHeroCatalog.getHero(rInst.getOriginalHeroId());
                if (rHeroJson != null && rHeroJson.path("playable").asBoolean(false)) {
                    var rProfile = originalCombatProfiles.getOwnedProfile(reliefId, profile.getId());
                    var rBase = rProfile.base();
                    Faction rFaction = OriginalHeroStatCalculatorService.mapRaceToFaction(rBase.race());
                    HeroRole rRole = OriginalHeroStatCalculatorService.mapHeroTypeToRole(rBase.type());
                    List<OriginalEquipmentInstance> rEqs = origEqByHero.getOrDefault(reliefId, List.of());
                    List<TalentItemInstance> rTalents = origTalentsByHero.getOrDefault(reliefId, List.of());
                    List<SigilInstance> rSigils = origSigilsByHero.getOrDefault(reliefId, List.of());
                    List<RelicInstance> rRelics = origRelicsByHero.getOrDefault(reliefId, List.of());
                    if (resonanceServiceProvider != null) {
                        ResonanceService rs = resonanceServiceProvider.getIfAvailable();
                        ResonanceService.InheritedLoadoutOverlay inh = rs != null
                                ? rs.resolveInheritedLoadout(profile.getId(), reliefId) : null;
                        if (inh != null) {
                            if (inh.equips() != null && !inh.equips().isEmpty()) rEqs = inh.equips();
                            if (inh.sigils() != null) rSigils = inh.sigils();
                            if (inh.talents() != null) rTalents = inh.talents();
                            if (inh.relics() != null) rRelics = inh.relics();
                        }
                    }
                    OriginalHeroSkillAdapter.CompiledKit rKit = originalSkillAdapter != null
                            ? originalSkillAdapter.compile(rProfile)
                            : new OriginalHeroSkillAdapter.CompiledKit(
                                    rProfile.normalAttack() == null || rProfile.normalAttack().name().isBlank()
                                            ? "Đánh thường" : rProfile.normalAttack().name(),
                                    OriginalHeroSkillAdapter.unavailableSkill(),
                                    OriginalHeroSkillAdapter.unavailableSkill(),
                                    "", "",
                                    rRole == HeroRole.CONTROL || rRole == HeroRole.SUPPORT);
                    HeroStatsDto rStats;
                    if (originalStatCalc != null) {
                        rStats = originalStatCalc.computeHeroStats(
                                rProfile, rEqs, rTalents, rSigils, rRelics,
                                techLevels.getOrDefault(rRole, 0));
                        if (duelDiskAura != null && statCalc != null) {
                            rStats = statCalc.applyDuelDiskAura(rStats, duelDiskAura);
                        }
                        if (!supportAttrMap.isEmpty()) {
                            rStats = originalStatCalc.applyOriginalAttrMap(rStats, supportAttrMap, rKit.magicDamage());
                        }
                        if (!origArtAttrMap.isEmpty()) {
                            rStats = originalStatCalc.applyOriginalAttrMap(rStats, origArtAttrMap, rKit.magicDamage());
                        }
                        if (!favorAttrMap.isEmpty()) {
                            rStats = originalStatCalc.applyOriginalAttrMap(rStats, favorAttrMap, rKit.magicDamage());
                        }
                        if (originalHallowsService != null && rBase.race() > 0) {
                            Map<Integer, Long> hm = originalHallowsService.computeAttrMapForHeroRace(profile.getId(), rBase.race());
                            if (hm != null && !hm.isEmpty()) {
                                rStats = originalStatCalc.applyOriginalAttrMap(rStats, hm, rKit.magicDamage());
                            }
                        }
                        if (originalSupportVehicleService != null) {
                            Map<Integer, Long> vm = originalSupportVehicleService.computeVehicleAttrMap(profile.getId());
                            if (vm != null && !vm.isEmpty()) {
                                rStats = originalStatCalc.applyOriginalAttrMap(rStats, vm, rKit.magicDamage());
                            }
                        }
                        if (originalHeroExpansionService != null) {
                            Map<Integer, Long> em = originalHeroExpansionService.computeHeroAttrMap(reliefId);
                            if (!em.isEmpty()) {
                                rStats = originalStatCalc.applyOriginalAttrMap(rStats, em, rKit.magicDamage());
                            }
                        }
                        if (artifactSpec != null && statCalc != null) {
                            rStats = statCalc.applyArtifactPassive(rStats, artifactSpec.definition(), artifactSpec.level());
                        }
                        if (statCalc != null) {
                            rStats = statCalc.applyFormationAndAura(rStats, formationPattern.getGridCellForSlot(2), formationPattern, aura);
                        }
                    } else {
                        Map<Integer, Long> attributes = rBase.initialAttributes();
                        long hp = Math.max(1L, attributes.getOrDefault(2, rBase.racialLife() / 10000L));
                        long atk = Math.max(1L, attributes.getOrDefault(3, rBase.racialAttack() / 10000L));
                        long def = Math.max(0L, attributes.getOrDefault(4, rBase.racialDefense() / 10000L));
                        int spd = (int) Math.max(1L, attributes.getOrDefault(5, rBase.racialSpeed() / 10000L));
                        double accuracy = attributes.getOrDefault(105, 10000L) / 10000.0;
                        double critDamage = attributes.getOrDefault(106, 15000L) / 10000.0;
                        long power = hp + atk * 5L + def * 2L + spd * 10L;
                        rStats = new HeroStatsDto(hp, atk, def, spd, 0.0,
                                0.0, critDamage, accuracy, 0.0, 0.0, 0.0, 0.0,
                                0.0, 0.0, 0.0, 0.0, power);
                    }
                    Map<TalentCode, Integer> rSkillMap = toSkillMap(rTalents, rSigils);
                    rStats = StatCalculatorService.applyInBattleTalents(rStats, rSkillMap, originalHeroExpansionService != null
                            && originalHeroExpansionService.ignoresSluggishSlow(reliefId));
                    String rModelId = (rInst.getSelectedModelId() != null && !rInst.getSelectedModelId().isBlank())
                            ? rInst.getSelectedModelId()
                            : rHeroJson.path("modelId").asText();
                    HeroTemplate rShell = new HeroTemplate(
                            "ORIGINAL_" + rProfile.originalHeroId(),
                            rBase.name(), rBase.description(), rFaction, rRole,
                            rBase.quality() >= 16 ? Rarity.SSR : rBase.quality() >= 12 ? Rarity.SR : Rarity.R,
                            (int) Math.min(Integer.MAX_VALUE, rStats.hp()),
                            (int) Math.min(Integer.MAX_VALUE, rStats.atk()),
                            (int) Math.min(Integer.MAX_VALUE, rStats.def()),
                            rStats.spd(), rStats.critRate(), rKit.normalAttackName(),
                            rKit.activeSkill1(), rKit.ultimateSkill(),
                            rKit.passiveName(), rKit.passiveDesc(),
                            0.0, 0.0, 0.0, 0, 0.0,
                            rKit.combatPassiveType(), rKit.passive2Name(), rKit.passive2Desc(), rKit.passive2Value(),
                            "sanim_" + rModelId, rFaction.getColorHex(), "#facc15");
                    int rTier = Math.max(1, rProfile.breakthrough() + 1);
                    reinforcementUnit = new CombatUnit("P_RELIEF", true, -1, rShell,
                            rProfile.level(), rTier, 1, false, rStats,
                            rSkillMap, true, rKit.magicDamage());
                    reinforcementUnit.setReinforcement(true);
                    if (originalSupportVehicleService != null) {
                        reinforcementUnit.setReliefTeamAtkPct(originalSupportVehicleService.reliefTeamAtkPct(rInst.getStars()));
                    }
                    // Viện Quân là tướng thứ 6 được tính vào tổng lực chiến đội hình.
                    totalPower += rStats.combatPower();
                    reinforcementUnit.setPassiveCounterChance(rKit.passiveCounterChance());
                    if (originalSkillAdapter != null) {
                        reinforcementUnit.setGojoKit(originalSkillAdapter.buildGojoKit(rProfile));
                        if (originalHeroExpansionService != null) {
                            reinforcementUnit.setExpansionSkills(originalHeroExpansionService.computeCombatExtras(reliefId));
                        }
                        reinforcementUnit.setCurseKit(originalSkillAdapter.buildCurseKit(rProfile)); reinforcementUnit.setSkillExtras(originalSkillAdapter.buildSkillExtras(rProfile));
                        reinforcementUnit.setThorAssistSpec(originalSkillAdapter.buildThorAssistSpec(rProfile));
                        reinforcementUnit.setPassiveKit(originalSkillAdapter.buildPassiveKit(rProfile));
                        if (originalStatCalc != null) reinforcementUnit.setTreasureSuitKit(originalStatCalc.buildTreasureSuitKit(rRelics));
                        reinforcementUnit.setSoulBarrierExpireHealPct(originalSkillAdapter.buildSoulBarrierExpireHealPct(rProfile));
                        reinforcementUnit.setTransformKit(originalSkillAdapter.buildTransformKit(rProfile, "sanim_" + rModelId));
                    }
                }
            }
        }
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower, supportSpec, vehicleSpec, reinforcementUnit);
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

    /** C1 — Dựng đội thủ Đấu Trường gốc (phe địch playerSide=false) từ danh sách ô tướng gốc hoặc đội hình chính. */
    public TeamBuild buildOriginalDefenseEnemyTeam(PlayerProfile defender, FormationPattern patternOverride, List<Long> customSlotIds) {
        return buildOriginalDefenseEnemyTeam(defender, patternOverride, customSlotIds, null, false);
    }

    /**
     * @param reliefInstanceId Viện Quân đã lưu riêng cho đội thủ (null = đội thủ không xếp Viện Quân)
     * @param ownRelief        false = chưa lưu đội thủ riêng, dùng Viện Quân của đội chính
     */
    public TeamBuild buildOriginalDefenseEnemyTeam(PlayerProfile defender, FormationPattern patternOverride,
                                                   List<Long> customSlotIds, Long reliefInstanceId, boolean ownRelief) {
        return PersistenceFlushScope.readMostly(flushScope, () -> buildOriginalDefenseEnemyTeamInternal(
                defender, patternOverride, customSlotIds, reliefInstanceId, ownRelief));
    }

    private TeamBuild buildOriginalDefenseEnemyTeamInternal(PlayerProfile defender, FormationPattern patternOverride,
                                                            List<Long> customSlotIds, Long reliefInstanceId, boolean ownRelief) {
        if (originalHeroRepo == null || originalHeroCatalog == null || originalCombatProfiles == null) {
            return null;
        }
        List<FormationSlot> defSlots = new ArrayList<>();
        if (customSlotIds != null && !customSlotIds.isEmpty()) {
            Map<Long, OriginalHeroInstance> owned = originalHeroRepo.findByPlayerIdOrderByIdAsc(defender.getId())
                    .stream().collect(Collectors.toMap(OriginalHeroInstance::getId, h -> h));
            for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, customSlotIds.size()); i++) {
                Long hid = customSlotIds.get(i);
                if (hid != null && owned.containsKey(hid)) {
                    FormationSlot fs = new FormationSlot();
                    fs.setPlayerId(defender.getId());
                    fs.setSlotIndex(i);
                    fs.setOriginalHeroInstanceId(hid);
                    defSlots.add(fs);
                }
            }
        }
        TeamBuild baseBuild;
        if (!defSlots.isEmpty()) {
            baseBuild = buildOriginalHeroFormationTeamInternal(defender, defSlots, patternOverride, reliefInstanceId, ownRelief);
        } else {
            baseBuild = buildActiveFormationTeam(defender);
        }
        if (baseBuild == null || baseBuild.units().isEmpty()) {
            return null;
        }
        List<CombatUnit> enemyUnits = new ArrayList<>(baseBuild.units().size());
        for (CombatUnit u : baseBuild.units()) {
            enemyUnits.add(u.asEnemyCopy());
        }
        return new TeamBuild(enemyUnits, baseBuild.aura(), baseBuild.artifactSpec(), baseBuild.duelDiskSpec(),
                baseBuild.totalPower(), baseBuild.supportSpec(), baseBuild.vehicleSpec(),
                baseBuild.reinforcementUnit() == null ? null : baseBuild.reinforcementUnit().asEnemyCopy());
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
                    statCalc.getSkillLevelForStars(d.hero().getStars()), false,
                    StatCalculatorService.applyInBattleTalents(effective, toSkillMap(heroTalents, heroSigils), false),
                    toSkillMap(heroTalents, heroSigils), true));
        }
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = playerSide ? duelDiskService.buildCombatSpec(profile, units) : null;
        CombatEngineService.SupportCombatSpec supportSpec = (playerSide && originalSupportService != null)
                ? originalSupportService.buildCombatSpec(profile.getId()) : null;
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower, supportSpec);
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
                    statCalc.getSkillLevelForStars(h.getStars()), false,
                    StatCalculatorService.applyInBattleTalents(effective, toSkillMap(heroTalents, heroSigils), false),
                    toSkillMap(heroTalents, heroSigils), true));
        }
        CombatEngineService.DuelDiskCombatSpec duelDiskSpec = duelDiskService.buildCombatSpec(profile, units);
        CombatEngineService.SupportCombatSpec supportSpec = originalSupportService != null
                ? originalSupportService.buildCombatSpec(profile.getId()) : null;
        return new TeamBuild(units, aura, artifactSpec, duelDiskSpec, totalPower, supportSpec);
    }
}
