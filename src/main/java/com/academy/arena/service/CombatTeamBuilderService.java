package com.academy.arena.service;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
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
            long totalPower
    ) {
    }

    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final GuildTechRepository guildTechRepo;
    private final ArtifactService artifactService;
    private final GameCatalog catalog;
    private final StatCalculatorService statCalc;

    public CombatTeamBuilderService(HeroInstanceRepository heroRepo,
                                    FormationSlotRepository slotRepo,
                                    EquipmentInstanceRepository equipmentRepo,
                                    GuildTechRepository guildTechRepo,
                                    ArtifactService artifactService,
                                    GameCatalog catalog,
                                    StatCalculatorService statCalc) {
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.guildTechRepo = guildTechRepo;
        this.artifactService = artifactService;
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

    public HeroStatsDto computeFullUnitStats(HeroTemplate template,
                                             HeroInstance hero,
                                             List<EquipmentInstance> gear,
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
        Map<Long, HeroInstance> heroMap = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .collect(Collectors.toMap(HeroInstance::getId, h -> h));
        Map<Long, List<EquipmentInstance>> eqByHero = loadEquipmentByHero(profile.getId());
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
            HeroStatsDto effective = computeFullUnitStats(
                    d.tpl(), d.hero(), gear, techLevels, artifactSpec,
                    gridCell, profile.getFormationPattern(), aura
            );
            totalPower += effective.combatPower();
            units.add(new CombatUnit("P_" + gridCell, true, gridCell, d.tpl(), d.hero().getLevel(), d.hero().getTier(), false, effective));
        }
        return new TeamBuild(units, aura, artifactSpec, totalPower);
    }

    public TeamBuild buildMonoFactionTeam(PlayerProfile profile, Faction faction) {
        Map<Long, List<EquipmentInstance>> eqByHero = loadEquipmentByHero(profile.getId());
        Map<HeroRole, Integer> techLevels = loadGuildTechLevels(profile.getId());
        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);

        List<HeroInstance> matching = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId()).stream()
                .filter(h -> catalog.getHero(h.getTemplateCode()).faction() == faction)
                .sorted(Comparator
                        .comparing((HeroInstance h) -> catalog.getHero(h.getTemplateCode()).role() == HeroRole.TANK ? 0 : 1)
                        .thenComparing(Comparator.comparingLong((HeroInstance h) -> {
                            HeroTemplate t = catalog.getHero(h.getTemplateCode());
                            HeroStatsDto base = statCalc.computeHeroStatsWithEquipment(t, h, eqByHero.getOrDefault(h.getId(), List.of()));
                            return statCalc.applyGuildTech(base, t.role(), techLevels.getOrDefault(t.role(), 0)).combatPower();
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
            HeroStatsDto effective = computeFullUnitStats(
                    t, h, gear, techLevels, artifactSpec, gridCell, profile.getFormationPattern(), aura
            );
            totalPower += effective.combatPower();
            units.add(new CombatUnit("P_" + gridCell, true, gridCell, t, h.getLevel(), h.getTier(), false, effective));
        }
        return new TeamBuild(units, aura, artifactSpec, totalPower);
    }
}
