package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalVideoStrongerCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.GuildTech;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.SigilInstance;
import com.academy.arena.domain.entity.TalentItemInstance;
import com.academy.arena.dto.OriginalHallowsDtos.HallowDetailDto;
import com.academy.arena.dto.OriginalHallowsDtos.HallowsOverviewDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.HeroCategoryScoreDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.HeroStrongerScoreDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.RecommendLineupDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerFaqDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerHeroUnitDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerOverviewDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerResourceDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.StrongerTeamDto;
import com.academy.arena.dto.OriginalVideoStrongerDtos.WorldLevelDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * G8 — Hệ thống Mạnh Hơn (UIStronger / UIStrongerRefer — TAB_Stronger*, TAB_RecommendLineup)
 * và Cấp Thế Giới (UIWorldLv — TAB_RoleWorldLv).
 */
@Service
public class OriginalStrongerService {

    // QUY ƯỚC Q26: Server local tính Cấp Thế Giới = max(TAB_RoleWorldLv[1]=21, cấp cao nhất top người chơi)
    // và cộng tối đa +200% EXP (+5% mỗi cấp chênh lệch) khi cấp người chơi thấp hơn Cấp Thế Giới.
    private static final int EXP_BONUS_PER_LEVEL_PCT = 5;
    private static final int MAX_EXP_BONUS_PCT = 200;

    private final OriginalVideoStrongerCatalog catalog;
    private final OriginalHeroSourceCatalog heroCatalog;
    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository formationRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;
    private final SigilRepository sigilRepo;
    private final TalentItemRepository talentRepo;
    private final GuildTechRepository guildTechRepo;

    private OriginalHallowsService hallowsService;
    private OriginalHeroInstanceProgressionService progressionService;
    private OriginalItemCatalog itemCatalog;

    @Autowired(required = false)
    public void setItemCatalog(OriginalItemCatalog itemCatalog) {
        this.itemCatalog = itemCatalog;
    }

    public OriginalStrongerService(OriginalVideoStrongerCatalog catalog,
                                   OriginalHeroSourceCatalog heroCatalog,
                                   PlayerBootstrapService bootstrapService,
                                   PlayerProfileRepository playerRepo,
                                   OriginalHeroInstanceRepository heroRepo,
                                   FormationSlotRepository formationRepo,
                                   OriginalEquipmentInstanceRepository equipRepo,
                                   SigilRepository sigilRepo,
                                   TalentItemRepository talentRepo,
                                   GuildTechRepository guildTechRepo) {
        this.catalog = catalog;
        this.heroCatalog = heroCatalog;
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.formationRepo = formationRepo;
        this.equipRepo = equipRepo;
        this.sigilRepo = sigilRepo;
        this.talentRepo = talentRepo;
        this.guildTechRepo = guildTechRepo;
    }

    @Autowired(required = false)
    public void setHallowsService(OriginalHallowsService hallowsService) {
        this.hallowsService = hallowsService;
    }

    @Autowired(required = false)
    public void setProgressionService(OriginalHeroInstanceProgressionService progressionService) {
        this.progressionService = progressionService;
    }

    @Transactional
    public WorldLevelDto getWorldLevel() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        return computeWorldLevel(me);
    }

    @Transactional
    public StrongerOverviewDto getOverview() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        List<OriginalHeroInstance> allOwned = heroRepo.findByPlayerIdOrderByIdAsc(me.getId());
        Set<Integer> ownedHeroIds = new HashSet<>();
        Map<Long, OriginalHeroInstance> byInstId = new HashMap<>();
        for (OriginalHeroInstance h : allOwned) {
            if (h.getOriginalHeroId() != null) ownedHeroIds.add(h.getOriginalHeroId().intValue());
            if (h.getId() != null) byInstId.put(h.getId(), h);
        }

        // Xác định đội hình ra trận (nếu chưa xếp thì lấy top 5 tướng mạnh nhất đang có)
        List<OriginalHeroInstance> activeHeroes = new ArrayList<>();
        for (FormationSlot slot : formationRepo.findByPlayerIdOrderBySlotIndexAsc(me.getId())) {
            Long instId = slot.getOriginalHeroInstanceId();
            if (instId != null && byInstId.containsKey(instId)) {
                activeHeroes.add(byInstId.get(instId));
            }
        }
        if (activeHeroes.isEmpty()) {
            allOwned.stream()
                    .sorted(Comparator.comparingInt(OriginalHeroInstance::getStars).reversed()
                            .thenComparingInt(OriginalHeroInstance::getLevel).reversed())
                    .limit(5)
                    .forEach(activeHeroes::add);
        }

        // Dữ liệu dùng chung cho chấm điểm 8 hạng mục TAB_Stronger
        Map<Integer, HallowDetailDto> hallowByRace = new HashMap<>();
        if (hallowsService != null) {
            try {
                HallowsOverviewDto hov = hallowsService.getOverview();
                if (hov != null && hov.hallows() != null) {
                    for (HallowDetailDto hr : hov.hallows()) hallowByRace.put(hr.race(), hr);
                }
            } catch (RuntimeException ignored) { }
        }
        int maxGuildTechLv = guildTechRepo.findByPlayerId(me.getId()).stream()
                .mapToInt(GuildTech::getLevel).max().orElse(0);

        List<HeroStrongerScoreDto> heroScores = new ArrayList<>();
        int pLv = Math.max(1, me.getPlayerLevel());
        for (OriginalHeroInstance h : activeHeroes) {
            heroScores.add(scoreHero(me, h, pLv, hallowByRace, maxGuildTechLv));
        }

        List<StrongerTeamDto> recTeams = catalog.getStrongerHeroes().stream()
                .map(t -> new StrongerTeamDto(
                        t.id(),
                        t.name(),
                        t.coreDesc(),
                        t.strategyDesc(),
                        t.team().stream().map(m -> toUnitDto(m.heroId(), m.star(), "", ownedHeroIds)).toList()
                ))
                .toList();

        List<RecommendLineupDto> recLineups = catalog.getRecommendLineups().stream()
                .map(l -> {
                    List<StrongerHeroUnitDto> members = new ArrayList<>();
                    for (int i = 0; i < l.heroIds().size(); i++) {
                        int hid = l.heroIds().get(i);
                        String roleTag = i < l.heroRoles().size() ? l.heroRoles().get(i) : "";
                        members.add(toUnitDto(hid, 5, roleTag, ownedHeroIds));
                    }
                    return new RecommendLineupDto(l.id(), l.name(), l.analysis(), members);
                })
                .toList();

        List<StrongerResourceDto> resources = catalog.getStrongerItems().stream()
                .map(it -> new StrongerResourceDto(
                        it.id(),
                        it.name(),
                        it.icon(),
                        it.desc(),
                        it.sourceIds().stream().map(OriginalStrongerService::sourceLabel).distinct().toList(),
                        it.sourceIds().isEmpty() ? "city" : sourceAction(it.sourceIds().get(0))
                ))
                .toList();

        List<StrongerFaqDto> faqs = catalog.getStrongerFaqs().stream()
                .map(f -> new StrongerFaqDto(f.id(), f.title(), f.lines()))
                .toList();

        return new StrongerOverviewDto(
                heroScores,
                recTeams,
                recLineups,
                resources,
                faqs,
                computeWorldLevel(me)
        );
    }

    private HeroStrongerScoreDto scoreHero(PlayerProfile me,
                                           OriginalHeroInstance h,
                                           int playerLv,
                                           Map<Integer, HallowDetailDto> hallowByRace,
                                           int maxGuildTechLv) {
        int hid = h.getOriginalHeroId() != null ? h.getOriginalHeroId().intValue() : 0;
        JsonNode meta = safeHeroMeta(hid);
        JsonNode src = meta != null ? meta.path("source") : null;
        String name = (src != null && src.path("s_Name").isTextual() && !src.path("s_Name").asText().isBlank())
                ? src.path("s_Name").asText()
                : "Anh Hùng #" + hid;
        String modelId = (h.getSelectedModelId() != null && !h.getSelectedModelId().isBlank())
                ? h.getSelectedModelId()
                : (hid + "1");
        int race = (src != null && src.path("HeroRace").isInt()) ? src.path("HeroRace").asInt(1) : 1;

        List<OriginalEquipmentInstance> eqs = equipRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(me.getId(), h.getId());
        List<SigilInstance> sigils = sigilRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(me.getId(), h.getId());
        List<TalentItemInstance> talents = talentRepo
                .findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(me.getId(), h.getId());
        HallowDetailDto hallow = hallowByRace.get(race);

        long power = 0L;
        if (progressionService != null) {
            try {
                var prog = progressionService.getProgression(h.getId());
                if (prog != null && prog.computedStats() != null) {
                    power = prog.computedStats().combatPower();
                }
            } catch (RuntimeException ignored) { }
        }

        int totalMy = 0;
        int totalTarget = 0;
        List<HeroCategoryScoreDto> catDtos = new ArrayList<>();

        for (OriginalVideoStrongerCatalog.StrongerCategoryDef cat : catalog.getCategories()) {
            int myParam = switch (cat.type()) {
                case 1 -> Math.max(1, h.getLevel());
                case 2 -> Math.max(1, h.getStars());
                case 3 -> eqs.stream().mapToInt(e -> {
                    var it = itemCatalog != null ? itemCatalog.get(e.getConfigId()) : null;
                    return Math.max(1, it != null ? it.quality() : 2);
                }).sum();
                case 4 -> sigils.stream().mapToInt(s -> s.getGrade() != null ? s.getGrade().ordinal() + 1 : 1).sum();
                case 5 -> talents.stream().mapToInt(t -> Math.max(1, t.getGrade())).sum();
                case 6 -> hallow != null ? hallow.lv() : 0;
                case 7 -> hallow != null ? hallow.advStage() : 0;
                case 8 -> maxGuildTechLv;
                default -> 0;
            };
            int targetParam = switch (cat.type()) {
                case 1 -> Math.min(250, Math.max(40, playerLv + 20));
                case 2 -> Math.min(13, Math.max(6, 5 + playerLv / 25));
                case 3 -> 16;
                case 4 -> 6;
                case 5 -> 6;
                case 6 -> Math.min(100, Math.max(10, playerLv / 2));
                case 7 -> Math.min(8, Math.max(1, playerLv / 30));
                case 8 -> Math.min(40, Math.max(5, playerLv / 5));
                default -> 1;
            };
            int myScore = cat.scoreFor(myParam);
            int targetScore = Math.max(100, cat.scoreFor(targetParam));
            int pct = Math.min(100, (int) Math.round((myScore * 100.0) / Math.max(1, targetScore)));
            totalMy += myScore;
            totalTarget += targetScore;

            catDtos.add(new HeroCategoryScoreDto(
                    cat.type(),
                    cat.name(),
                    cat.desc(),
                    cat.icon(),
                    cat.sourceId(),
                    myScore,
                    targetScore,
                    pct,
                    ratingFor(pct),
                    categoryAction(cat.type())
            ));
        }

        int totalPct = Math.min(100, (int) Math.round((totalMy * 100.0) / Math.max(1, totalTarget)));
        return new HeroStrongerScoreDto(
                h.getId(),
                hid,
                name,
                modelId,
                race,
                h.getLevel(),
                h.getStars(),
                power,
                totalMy,
                totalTarget,
                totalPct,
                catDtos
        );
    }

    private WorldLevelDto computeWorldLevel(PlayerProfile me) {
        int playerLv = Math.max(1, me.getPlayerLevel());
        int topLv = playerRepo.findAll().stream()
                .mapToInt(PlayerProfile::getPlayerLevel)
                .max()
                .orElse(playerLv);
        int baseWorldLv = catalog.getWorldLevelForDay(1);
        int worldLv = Math.max(baseWorldLv, topLv);
        int gap = Math.max(0, worldLv - playerLv);
        int expBonusPct = gap > 0 ? Math.min(MAX_EXP_BONUS_PCT, gap * EXP_BONUS_PER_LEVEL_PCT) : 0;

        String summary = gap > 0
                ? String.format("Cấp của bạn (%d) đang thấp hơn Cấp Thế Giới (%d) là %d cấp → nhận +%d%% EXP treo máy & vượt ải!",
                playerLv, worldLv, gap, expBonusPct)
                : String.format("Bạn đã đạt hoặc vượt Cấp Thế Giới hiện tại (Lv.%d) — thuộc nhóm dẫn đầu Học Viện!", worldLv);

        List<String> rules = List.of(
                "Cấp Thế Giới được xác định theo cấp dẫn đầu máy chủ & tiến trình mở máy chủ (TAB_RoleWorldLv).",
                "Người chơi có cấp thấp hơn Cấp Thế Giới được cộng +" + EXP_BONUS_PER_LEVEL_PCT + "% EXP mỗi cấp chênh lệch (tối đa +" + MAX_EXP_BONUS_PCT + "%).",
                "Mốc đội hình Liên SV gốc: Lv.0–135 (3 tướng), Lv.136–145 (4 tướng), Lv.146–159 (5 tướng), Lv.160+ (6 tướng)."
        );

        return new WorldLevelDto(worldLv, playerLv, gap, expBonusPct, 1, topLv, summary, rules);
    }

    private StrongerHeroUnitDto toUnitDto(int heroId, int star, String roleTag, Set<Integer> ownedHeroIds) {
        JsonNode meta = safeHeroMeta(heroId);
        JsonNode src = meta != null ? meta.path("source") : null;
        String name = (src != null && src.path("s_Name").isTextual() && !src.path("s_Name").asText().isBlank())
                ? src.path("s_Name").asText()
                : "Anh Hùng #" + heroId;
        String modelId = heroId + "1";
        int race = (src != null && src.path("HeroRace").isInt()) ? src.path("HeroRace").asInt(1) : 1;
        int quality = (src != null && src.path("Quality").isInt()) ? src.path("Quality").asInt(12) : 12;
        return new StrongerHeroUnitDto(heroId, name, modelId, race, star, quality, roleTag, ownedHeroIds.contains(heroId));
    }

    private JsonNode safeHeroMeta(int heroId) {
        try {
            return heroCatalog.getHero(heroId);
        } catch (RuntimeException ex) {
            return null;
        }
    }

    private static String ratingFor(int pct) {
        if (pct >= 90) return "Cực mạnh";
        if (pct >= 70) return "Rất tốt";
        if (pct >= 45) return "Đạt chuẩn";
        return "Cần nâng";
    }

    private static String categoryAction(int type) {
        return switch (type) {
            case 1, 2, 5 -> "heroes";
            case 3 -> "forge";
            case 4 -> "sigil";
            case 6, 7 -> "hallows";
            case 8 -> "guild";
            default -> "heroes";
        };
    }

    private static String sourceLabel(int sourceId) {
        return switch (sourceId) {
            case 1 -> "Chinh Chiến / Treo Máy";
            case 2 -> "Phó Bản Ngày";
            case 8 -> "Nhiệm Vụ Ngày";
            case 11 -> "Đấu Trường";
            case 15 -> "Tháp Vô Tận";
            case 16 -> "Túi Anh Hùng";
            case 17 -> "Lò Rèn / Đúc";
            case 18 -> "Mua Vàng";
            case 21 -> "Cửa Hàng";
            case 38 -> "Phúc Lợi / Quà Online";
            case 43 -> "Đúc Ấn Ký";
            case 46 -> "Tầm Bảo";
            case 52 -> "Bang Hội";
            case 56 -> "Thánh Đường";
            default -> "Hoạt Động Thành Chính";
        };
    }

    private static String sourceAction(int sourceId) {
        return switch (sourceId) {
            case 1 -> "hook";
            case 2 -> "adventure";
            case 8 -> "tasks";
            case 11 -> "arena";
            case 15 -> "tower";
            case 16 -> "heroes";
            case 17 -> "forge";
            case 18 -> "gold";
            case 21 -> "shop";
            case 38 -> "welfare";
            case 43 -> "sigil";
            case 46 -> "treasure";
            case 52 -> "guild";
            case 56 -> "hallows";
            default -> "city";
        };
    }
}
