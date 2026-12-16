package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.catalog.StageDefinition;
import com.academy.arena.domain.entity.EquipmentInstance;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.RelicInstance;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.domain.enums.EquipmentGrade;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.domain.enums.RelicGrade;
import com.academy.arena.domain.enums.SigilGrade;
import com.academy.arena.dto.AfkStatusDto;
import com.academy.arena.dto.ArtifactDto;
import com.academy.arena.dto.DuelDiskDto;
import com.academy.arena.dto.EquipmentDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.FormationSlotDto;
import com.academy.arena.dto.GameStateDto;
import com.academy.arena.dto.HeroCodexEntryDto;
import com.academy.arena.dto.HeroDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.PlayerProfileDto;
import com.academy.arena.dto.RelicDto;
import com.academy.arena.dto.SigilDto;
import com.academy.arena.dto.StageSummaryDto;
import com.academy.arena.dto.TalentCatalogEntryDto;
import com.academy.arena.dto.TalentItemDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class GameStateService {

    private final PlayerBootstrapService bootstrapService;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;
    private final EquipmentInstanceRepository equipmentRepo;
    private final EquipmentService equipmentService;
    private final ArtifactService artifactService;
    private final GameCatalog catalog;
    private final HeroService heroService;
    private final AfkService afkService;
    private final StatCalculatorService statCalc;
    private final CampaignService campaignService;
    private final CombatTeamBuilderService teamBuilder;
    private final WelfareService welfareService;
    private final CodexService codexService;
    private final TalentItemRepository talentItemRepo;
    private final TalentService talentService;
    private final SigilRepository sigilRepo;
    private final RelicRepository relicRepo;
    private final DuelDiskService duelDiskService;

    public GameStateService(PlayerBootstrapService bootstrapService,
                            HeroInstanceRepository heroRepo,
                            FormationSlotRepository slotRepo,
                            EquipmentInstanceRepository equipmentRepo,
                            EquipmentService equipmentService,
                            ArtifactService artifactService,
                            GameCatalog catalog,
                            HeroService heroService,
                            AfkService afkService,
                            StatCalculatorService statCalc,
                            CampaignService campaignService,
                            CombatTeamBuilderService teamBuilder,
                            WelfareService welfareService,
                            CodexService codexService,
                            TalentItemRepository talentItemRepo,
                            TalentService talentService,
                            SigilRepository sigilRepo,
                            RelicRepository relicRepo,
                            DuelDiskService duelDiskService) {
        this.bootstrapService = bootstrapService;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
        this.equipmentRepo = equipmentRepo;
        this.equipmentService = equipmentService;
        this.artifactService = artifactService;
        this.catalog = catalog;
        this.heroService = heroService;
        this.afkService = afkService;
        this.statCalc = statCalc;
        this.campaignService = campaignService;
        this.teamBuilder = teamBuilder;
        this.welfareService = welfareService;
        this.codexService = codexService;
        this.talentItemRepo = talentItemRepo;
        this.talentService = talentService;
        this.sigilRepo = sigilRepo;
        this.relicRepo = relicRepo;
        this.duelDiskService = duelDiskService;
    }

    @Transactional
    public GameStateDto getFullState() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        int quickUsed = GameTime.today().equals(profile.getQuickBattleResetDate())
                ? profile.getQuickBattleUsedToday() : 0;
        WelfareService.VipPerks vip = welfareService.getVipPerks(profile.getId());

        PlayerProfileDto profileDto = new PlayerProfileDto(
                profile.getId(),
                profile.getUsername(),
                profile.getPlayerLevel(),
                profile.getGold(),
                profile.getHeroExp(),
                profile.getBreakthroughStones(),
                profile.getGems(),
                profile.getSummonTickets(),
                profile.getHighestClearedStage(),
                profile.getFormationPattern(),
                profile.getPityCounter(),
                quickUsed,
                AfkService.MAX_DAILY_QUICK_BATTLES + vip.extraQuickBattles(),
                profile.getSoulCoins(),
                profile.getTalentEssence(),
                profile.getSigilShards(),
                profile.getEquippedArtifactCode(),
                vip.vipLevel(),
                vip.vipExp(),
                SummonService.MAX_HERO_SLOTS
        );

        AfkStatusDto afkStatus = afkService.getAfkStatus(profile);

        List<EquipmentInstance> allEquipmentEntities = equipmentRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<EquipmentGrade, Long> unequippedCounts = equipmentService.countUnequippedByGrade(allEquipmentEntities);
        Map<Long, List<EquipmentInstance>> eqByHero = new HashMap<>();
        for (EquipmentInstance eq : allEquipmentEntities) {
            if (eq.getEquippedHeroId() != null) {
                eqByHero.computeIfAbsent(eq.getEquippedHeroId(), k -> new ArrayList<>()).add(eq);
            }
        }
        List<EquipmentDto> equipmentDtos = allEquipmentEntities.stream()
                .map(eq -> equipmentService.toDto(eq, unequippedCounts))
                .toList();

        List<ArtifactDto> artifactDtos = artifactService.getArtifactDtos(profile);
        CombatEngineService.ArtifactCombatSpec artifactSpec = artifactService.getEquippedCombatSpec(profile);
        Map<HeroRole, Integer> techLevels = teamBuilder.loadGuildTechLevels(profile.getId());

        List<FormationSlot> slots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        Set<Long> deployedIds = new HashSet<>();
        for (FormationSlot s : slots) {
            if (s.getHeroInstanceId() != null) {
                deployedIds.add(s.getHeroInstanceId());
            }
        }

        List<HeroInstance> heroEntities = heroRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<Long, HeroInstance> heroMap = new HashMap<>();
        heroEntities.forEach(h -> heroMap.put(h.getId(), h));

        List<TalentItemInstance> allTalentEntities = talentItemRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<TalentService.TalentKey, Integer> unequippedTalentCounts = TalentService.countUnequippedByCodeAndGrade(allTalentEntities);
        Map<Long, List<TalentItemInstance>> talentsByHero = new HashMap<>();
        for (TalentItemInstance ht : allTalentEntities) {
            if (ht.getEquippedHeroId() != null) {
                talentsByHero.computeIfAbsent(ht.getEquippedHeroId(), k -> new ArrayList<>()).add(ht);
            }
        }
        List<TalentItemDto> talentItemDtos = allTalentEntities.stream()
                .map(ti -> TalentService.toItemDto(ti, profile.getGold(), unequippedTalentCounts))
                .toList();

        List<SigilInstance> allSigilEntities = sigilRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<SigilService.SigilKey, Integer> unequippedSigilCounts = SigilService.countUnequippedByTypeAndGrade(allSigilEntities);
        Map<Long, List<SigilInstance>> sigilsByHero = new HashMap<>();
        for (SigilInstance s : allSigilEntities) {
            if (s.getEquippedHeroId() != null) {
                sigilsByHero.computeIfAbsent(s.getEquippedHeroId(), k -> new ArrayList<>()).add(s);
            }
        }
        List<SigilDto> sigilDtos = allSigilEntities.stream()
                .map(s -> SigilService.toDto(s, profile.getGold(), unequippedSigilCounts))
                .toList();

        List<RelicInstance> allRelicEntities = relicRepo.findByPlayerIdOrderByIdAsc(profile.getId());
        Map<RelicService.RelicKey, Integer> unequippedRelicCounts = RelicService.countUnequippedByKey(allRelicEntities);
        Map<Long, List<RelicInstance>> relicsByHero = new HashMap<>();
        for (RelicInstance r : allRelicEntities) {
            if (r.getEquippedHeroId() != null) {
                relicsByHero.computeIfAbsent(r.getEquippedHeroId(), k -> new ArrayList<>()).add(r);
            }
        }
        List<RelicDto> relicDtos = allRelicEntities.stream()
                .map(r -> RelicService.toDto(r, profile.getGold(), unequippedRelicCounts))
                .toList();

        List<HeroDto> heroDtos = heroEntities.stream()
                .map(h -> heroService.toDto(
                        h,
                        profile,
                        eqByHero.getOrDefault(h.getId(), List.of()),
                        deployedIds.contains(h.getId()),
                        unequippedCounts,
                        techLevels,
                        talentsByHero.getOrDefault(h.getId(), List.of()),
                        unequippedTalentCounts,
                        sigilsByHero.getOrDefault(h.getId(), List.of()),
                        unequippedSigilCounts,
                        relicsByHero.getOrDefault(h.getId(), List.of()),
                        unequippedRelicCounts,
                        heroEntities,
                        deployedIds
                ))
                .sorted(Comparator.comparingLong((HeroDto h) -> h.stats().combatPower()).reversed())
                .toList();

        List<FormationSlotDto> slotDtos = new ArrayList<>();
        List<Faction> teamFactions = new ArrayList<>();
        FormationPattern activePattern = profile.getFormationPattern();
        for (FormationSlot s : slots) {
            if (s.getSlotIndex() < 0 || s.getSlotIndex() >= FormationPattern.MAX_TEAM_SIZE) {
                continue;
            }
            int gridCell = activePattern.getGridCellForSlot(s.getSlotIndex());
            slotDtos.add(new FormationSlotDto(s.getSlotIndex(), gridCell <= 2, gridCell, s.getHeroInstanceId()));
            if (s.getHeroInstanceId() != null) {
                HeroInstance h = heroMap.get(s.getHeroInstanceId());
                if (h != null) {
                    teamFactions.add(catalog.getHero(h.getTemplateCode()).faction());
                }
            }
        }

        FactionAuraDto aura = statCalc.computeFactionAura(teamFactions);
        long totalPower = 0L;
        long deployedSumHp = 0L;
        long deployedSumAtk = 0L;
        long deployedSumDef = 0L;
        int deployedSumSpd = 0;
        int deployedCount = 0;
        boolean hasOriginalDeployed = slots.stream().anyMatch(s -> s.getOriginalHeroInstanceId() != null);
        if (hasOriginalDeployed) {
            try {
                var built = teamBuilder.buildActiveFormationTeam(profile);
                totalPower = built.totalPower();
                for (CombatUnit u : built.units()) {
                    deployedSumHp += u.getMaxHp();
                    deployedSumAtk += u.getEffectiveAtk();
                    deployedSumDef += u.getEffectiveDef();
                    deployedSumSpd += u.getEffectiveSpd();
                    deployedCount++;
                }
            } catch (RuntimeException ignored) {
                // Giữ tổng = 0 nếu chưa có đơn vị hợp lệ
            }
        } else {
            for (FormationSlot s : slots) {
                if (s.getSlotIndex() < 0 || s.getSlotIndex() >= FormationPattern.MAX_TEAM_SIZE) {
                    continue;
                }
                if (s.getHeroInstanceId() != null) {
                    HeroInstance h = heroMap.get(s.getHeroInstanceId());
                    if (h != null) {
                        HeroTemplate t = catalog.getHero(h.getTemplateCode());
                        List<EquipmentInstance> gear = eqByHero.getOrDefault(h.getId(), List.of());
                        List<TalentItemInstance> heroTalents = talentsByHero.getOrDefault(h.getId(), List.of());
                        List<SigilInstance> heroSigils = sigilsByHero.getOrDefault(h.getId(), List.of());
                        List<RelicInstance> heroRelics = relicsByHero.getOrDefault(h.getId(), List.of());
                        int gridCell = activePattern.getGridCellForSlot(s.getSlotIndex());
                        HeroStatsDto effective = teamBuilder.computeFullUnitStats(
                                t, h, gear, heroTalents, heroSigils, heroRelics, techLevels, artifactSpec, gridCell, activePattern, aura
                        );
                        totalPower += effective.combatPower();
                        deployedSumHp += effective.hp();
                        deployedSumAtk += effective.atk();
                        deployedSumDef += effective.def();
                        deployedSumSpd += effective.spd();
                        deployedCount++;
                    }
                }
            }
        }
        DuelDiskDto duelDiskDto = duelDiskService.buildDto(
                profile, deployedSumHp, deployedSumAtk, deployedSumDef, deployedSumSpd, deployedCount
        );

        List<StageSummaryDto> stageDtos = new ArrayList<>();
        for (StageDefinition st : catalog.getAllStages()) {
            stageDtos.add(new StageSummaryDto(
                    st.stageNumber(),
                    st.chapter(),
                    st.stageCode(),
                    st.title(),
                    st.backgroundKey(),
                    st.bossStage(),
                    st.stageNumber() <= profile.getHighestClearedStage(),
                    st.stageNumber() <= profile.getHighestClearedStage() + 1,
                    st.enemies().size(),
                    campaignService.estimateStagePower(st),
                    st.firstClearGems(),
                    st.firstClearTickets(),
                    st.firstClearGold()
            ));
        }

        List<GameStateDto.FormationPatternInfo> patternInfos = Arrays.stream(FormationPattern.values())
                .filter(p -> !p.isOriginalApkArrangement())
                .map(p -> new GameStateDto.FormationPatternInfo(
                        p, p.getDisplayName(), p.getShapeCode(), p.getDescription(), p.getActiveCells()
                ))
                .toList();

        List<GameStateDto.FactionInfo> factionInfos = Arrays.stream(Faction.values())
                .map(f -> new GameStateDto.FactionInfo(f, f.getDisplayName(), f.getColorHex(), f.getCounterDesc()))
                .toList();

        List<HeroCodexEntryDto> codexEntries = codexService.buildCodexList(profile, heroEntities);
        List<TalentCatalogEntryDto> talentCatalog = talentService.getTalentCatalog();

        return new GameStateDto(
                profileDto,
                afkStatus,
                heroDtos,
                slotDtos,
                aura,
                totalPower,
                stageDtos,
                patternInfos,
                factionInfos,
                equipmentDtos,
                artifactDtos,
                codexEntries,
                talentCatalog,
                talentItemDtos,
                sigilDtos,
                relicDtos,
                duelDiskDto
        );
    }
}
