package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.TalentCode;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.springframework.stereotype.Service;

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
        List<Long> slotHeroIds = slots.stream().map(FormationSlot::getHeroInstanceId).toList();
        return buildTeamFromSlotHeroIds(
                profile,
                slotHeroIds,
                "Chưa có tướng nào trong đội hình! Hãy vào tab Đội Hình để xếp tướng."
        );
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
