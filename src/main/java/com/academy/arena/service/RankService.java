package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalRaceTowerCatalog;
import com.academy.arena.domain.catalog.OriginalRankRewardCatalog;
import com.academy.arena.domain.catalog.OriginalRankRewardCatalog.RankRewardDef;
import com.academy.arena.domain.entity.Guild;
import com.academy.arena.domain.entity.GuildMember;
import com.academy.arena.domain.entity.OriginalBossState;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.OriginalRaceTowerState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.PveProgress;
import com.academy.arena.dto.ArenaOverviewDto;
import com.academy.arena.dto.OriginalArenaDtos;
import com.academy.arena.dto.RankDtos.RankBoardDetailDto;
import com.academy.arena.dto.RankDtos.RankBoardRewardsDto;
import com.academy.arena.dto.RankDtos.RankBoardSummaryDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.dto.RankDtos.RankOverviewDto;
import com.academy.arena.dto.RankDtos.RankRewardClaimResultDto;
import com.academy.arena.dto.RankDtos.RankRewardMilestoneDto;
import com.academy.arena.dto.SocialDtos.PlayerBriefDto;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.GuildRepository;
import com.academy.arena.repository.OriginalBossStateRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.OriginalRaceTowerStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Bảng Xếp Hạng chung (UIRank / UIRankShow):
 * 5 bảng chuẩn bản gốc: Lực chiến (POWER), Vượt ải (CAMPAIGN), Tháp Vô Tận (TOWER), Đấu Trường (ARENA), Bang Hội (GUILD).
 */
@Service
public class RankService {

    private static final int MAX_ENTRIES = 50;
    private static final int MAX_FULL_BRIEF_PLAYERS = 60;
    private static final long BRIEF_CACHE_TTL_MS = 120_000L;

    private record CachedBrief(PlayerBriefDto dto, long expiresAtMs) { }
    private final Map<Long, CachedBrief> briefCache = new ConcurrentHashMap<>();

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final PveProgressRepository pveRepo;
    private final GuildRepository guildRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final ArenaService arenaService;
    private final SocialService socialService;
    private OriginalCampaignStateRepository originalCampaignRepo;
    private OriginalPveStateRepository originalPveRepo;
    private OriginalHeroInstanceRepository originalHeroRepo;
    private OriginalArenaService originalArenaService;
    private OriginalRaceTowerStateRepository originalRaceTowerRepo;
    private OriginalRaceTowerCatalog originalRaceTowerCatalog;
    private OriginalBossStateRepository originalBossRepo;
    private ObjectMapper objectMapper;
    private PersistenceFlushScope flushScope;
    private OriginalRankRewardCatalog rankRewardCatalog;
    private OriginalRewardService rewardService;

    @Autowired(required = false)
    public void setRankRewardDeps(OriginalRankRewardCatalog rankRewardCatalog, OriginalRewardService rewardService) {
        this.rankRewardCatalog = rankRewardCatalog;
        this.rewardService = rewardService;
    }

    @Autowired(required = false)
    public void setOriginalRaceTowerDeps(OriginalRaceTowerStateRepository repo,
                                         OriginalRaceTowerCatalog catalog,
                                         ObjectMapper objectMapper) {
        this.originalRaceTowerRepo = repo;
        this.originalRaceTowerCatalog = catalog;
        this.objectMapper = objectMapper;
    }

    @Autowired(required = false)
    public void setFlushScope(PersistenceFlushScope flushScope) {
        this.flushScope = flushScope;
    }

    public RankService(PlayerBootstrapService bootstrapService,
                       PlayerProfileRepository playerRepo,
                       PveProgressRepository pveRepo,
                       GuildRepository guildRepo,
                       GuildMemberRepository guildMemberRepo,
                       ArenaService arenaService,
                       SocialService socialService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.pveRepo = pveRepo;
        this.guildRepo = guildRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.arenaService = arenaService;
        this.socialService = socialService;
    }

    @Autowired(required = false)
    public void setOriginalCampaignRepo(OriginalCampaignStateRepository originalCampaignRepo) {
        this.originalCampaignRepo = originalCampaignRepo;
    }

    @Autowired(required = false)
    public void setOriginalPveRepo(OriginalPveStateRepository originalPveRepo) {
        this.originalPveRepo = originalPveRepo;
    }

    @Autowired(required = false)
    public void setOriginalHeroRepo(OriginalHeroInstanceRepository originalHeroRepo) {
        this.originalHeroRepo = originalHeroRepo;
    }

    @Autowired(required = false)
    public void setOriginalArenaService(OriginalArenaService originalArenaService) {
        this.originalArenaService = originalArenaService;
    }

    @Autowired(required = false)
    public void setOriginalBossRepo(OriginalBossStateRepository originalBossRepo) {
        this.originalBossRepo = originalBossRepo;
    }

    @Transactional
    public RankOverviewDto getOverview() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        // Nạp danh sách người chơi & tính lực chiến ĐÚNG 1 LẦN dùng chung cho cả 3 bảng (tránh lặp 3× gây treo >15s)
        List<PlayerProfile> players = playerRepo.findAll();
        Map<Long, PlayerBriefDto> briefs = computeBriefs(players, me.getId());
        List<RankBoardDetailDto> details = List.of(
                buildPowerBoard(me, players, briefs),
                buildCampaignBoard(me, players, briefs),
                buildTowerBoard(me, players, briefs),
                buildArenaBoard(),
                buildGuildBoard(me)
        );
        Set<Integer> claimedRewardIds = parseClaimedRankRewardIds(me.getClaimedRankRewardsJson());
        int totalClaimable = 0;
        List<RankBoardSummaryDto> summaries = new ArrayList<>(details.size());
        for (RankBoardDetailDto d : details) {
            RankEntryDto top1 = d.entries().isEmpty() ? null : d.entries().get(0);
            long bestScore = top1 == null ? 0L : top1.score();
            int claimable = countClaimableRankRewards(d.type(), bestScore, claimedRewardIds);
            totalClaimable += claimable;
            summaries.add(new RankBoardSummaryDto(
                    d.type(),
                    d.title(),
                    top1,
                    d.myRank(),
                    d.myScoreLabel(),
                    d.entries().size(),
                    claimable
            ));
        }
        return new RankOverviewDto(summaries, totalClaimable);
    }

    @Transactional
    public RankBoardDetailDto getBoard(String rawType) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        String type = rawType == null ? "" : rawType.trim().toUpperCase(Locale.ROOT);
        return switch (type) {
            case "POWER" -> {
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildPowerBoard(me, players, computeBriefs(players, me.getId()));
            }
            case "CAMPAIGN" -> {
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildCampaignBoard(me, players, computeBriefs(players, me.getId()));
            }
            case "TOWER" -> {
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildTowerBoard(me, players, computeBriefs(players, me.getId()));
            }
            case "PURGATORY" -> {
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildPurgatoryBoard(me, players, computeBriefs(players, me.getId()));
            }
            case "RACE_TOWER_2", "RACE_TOWER_3", "RACE_TOWER_4", "RACE_TOWER_5", "RACE_TOWER_6" -> {
                int raceType = Integer.parseInt(type.substring("RACE_TOWER_".length()));
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildRaceTowerBoard(me, raceType, players, computeBriefs(players, me.getId()));
            }
            case "ARENA" -> buildArenaBoard();
            case "BOSS" -> {
                List<PlayerProfile> players = playerRepo.findAll();
                yield buildBossBoard(me, players, computeBriefs(players, me.getId()));
            }
            case "GUILD" -> buildGuildBoard(me);
            default -> throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Bảng xếp hạng không tồn tại: " + rawType);
        };
    }

    /** F26 — Danh sách mốc thưởng Bảng Xếp Hạng chuẩn APK (TAB_RankReward: POWER / CAMPAIGN / TOWER). */
    @Transactional
    public RankBoardRewardsDto getBoardRewards(String rawType) {
        String type = rawType == null ? "" : rawType.trim().toUpperCase(Locale.ROOT);
        if (!List.of("POWER", "CAMPAIGN", "TOWER").contains(type)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Bảng xếp hạng này không có thưởng mốc: " + rawType);
        }
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        RankBoardDetailDto detail = getBoard(type);
        return buildRewardsDto(me, detail);
    }

    /** F26 — Nhận thưởng mốc Bảng Xếp Hạng (TAB_RankReward / TAB_Drop[501] = 50 KC qua OriginalRewardService I1). */
    @Transactional
    public RankRewardClaimResultDto claimBoardReward(String rawType, int rewardId) {
        String type = rawType == null ? "" : rawType.trim().toUpperCase(Locale.ROOT);
        if (rankRewardCatalog == null) {
            throw new IllegalStateException("Danh mục thưởng xếp hạng chưa sẵn sàng.");
        }
        RankRewardDef def = rankRewardCatalog.byId(rewardId);
        if (def == null || !def.boardType().equals(type)) {
            throw new IllegalArgumentException("Không tìm thấy mốc thưởng xếp hạng #" + rewardId + " cho bảng " + type);
        }
        PlayerProfile me = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        RankBoardDetailDto detail = getBoard(type);
        long best = detail.entries().isEmpty() ? 0L : detail.entries().get(0).score();
        if (best < def.targetValue()) {
            throw new IllegalStateException("Chưa có người chơi nào đạt mốc " + String.format("%,d", def.targetValue()) + ".");
        }
        Set<Integer> claimed = parseClaimedRankRewardIds(me.getClaimedRankRewardsJson());
        if (claimed.contains(rewardId)) {
            throw new IllegalStateException("Bạn đã nhận thưởng mốc xếp hạng này rồi.");
        }
        claimed.add(rewardId);
        me.setClaimedRankRewardsJson(writeIntSet(claimed));
        int itemId = rankRewardCatalog.rewardItemId();
        long count = rankRewardCatalog.rewardCount();
        if (rewardService != null) {
            rewardService.grant(me, List.of(new OriginalDropService.ItemStack(itemId, count)));
        } else {
            me.setGems(me.getGems() + count);
        }
        playerRepo.save(me);
        RankBoardRewardsDto updated = buildRewardsDto(me, detail);
        return new RankRewardClaimResultDto(
                "Đã nhận thưởng mốc xếp hạng: +" + count + " Kim Cương!",
                itemId,
                count,
                updated
        );
    }

    private RankBoardRewardsDto buildRewardsDto(PlayerProfile me, RankBoardDetailDto detail) {
        RankEntryDto top1 = detail.entries().isEmpty() ? null : detail.entries().get(0);
        long best = top1 == null ? 0L : top1.score();
        String topName = top1 == null ? "" : top1.name();
        Set<Integer> claimed = parseClaimedRankRewardIds(me.getClaimedRankRewardsJson());
        List<RankRewardDef> defs = rankRewardCatalog == null ? List.of() : rankRewardCatalog.forBoard(detail.type());
        int itemId = rankRewardCatalog == null ? 8002 : rankRewardCatalog.rewardItemId();
        long count = rankRewardCatalog == null ? 50L : rankRewardCatalog.rewardCount();
        int claimable = 0;
        List<RankRewardMilestoneDto> list = new ArrayList<>(defs.size());
        for (RankRewardDef d : defs) {
            boolean unlocked = best >= d.targetValue();
            boolean isClaimed = claimed.contains(d.id());
            if (unlocked && !isClaimed) claimable++;
            list.add(new RankRewardMilestoneDto(
                    d.id(), d.order(), d.targetValue(), d.description(), itemId, count, unlocked, isClaimed
            ));
        }
        return new RankBoardRewardsDto(detail.type(), detail.title(), best, topName, claimable, list);
    }

    private int countClaimableRankRewards(String boardType, long bestScore, Set<Integer> claimedIds) {
        if (rankRewardCatalog == null || bestScore <= 0L) return 0;
        int n = 0;
        for (RankRewardDef d : rankRewardCatalog.forBoard(boardType)) {
            if (bestScore >= d.targetValue() && !claimedIds.contains(d.id())) n++;
        }
        return n;
    }

    private Set<Integer> parseClaimedRankRewardIds(String json) {
        if (json == null || json.isBlank() || objectMapper == null) return new HashSet<>();
        try {
            return new HashSet<>(objectMapper.readValue(json, new TypeReference<List<Integer>>() { }));
        } catch (Exception ignored) {
            return new HashSet<>();
        }
    }

    private String writeIntSet(Set<Integer> set) {
        if (objectMapper == null) return "[]";
        try {
            return objectMapper.writeValueAsString(set.stream().sorted().toList());
        } catch (Exception ignored) {
            return "[]";
        }
    }

    private RankBoardDetailDto buildPowerBoard(PlayerProfile me, List<PlayerProfile> players, Map<Long, PlayerBriefDto> briefs) {
        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed()
                        .thenComparing(Comparator.comparingInt(PlayerProfile::getPlayerLevel).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = String.format("%,d", brief.power());
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        brief.power(), label, brief.titleName(), brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("POWER", "Bảng Lực Chiến", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildCampaignBoard(PlayerProfile me, List<PlayerProfile> players, Map<Long, PlayerBriefDto> briefs) {
        Map<Long, Integer> origStageByPlayer = originalCampaignRepo == null ? Map.of()
                : originalCampaignRepo.findAll().stream()
                .collect(Collectors.toMap(OriginalCampaignState::getPlayerId, OriginalCampaignState::getLevelId, Math::max));
        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt((PlayerProfile p) -> campaignStage(origStageByPlayer, p)).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Ải 0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int stage = campaignStage(origStageByPlayer, p);
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Ải " + stage;
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        stage, label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("CAMPAIGN", "Bảng Vượt Ải", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildTowerBoard(PlayerProfile me, List<PlayerProfile> players, Map<Long, PlayerBriefDto> briefs) {
        Map<Long, PveProgress> pveByPlayer = pveRepo.findAll().stream()
                .collect(Collectors.toMap(PveProgress::getPlayerId, Function.identity(), (a, b) -> a));
        Map<Long, Integer> origTowerByPlayer = originalPveRepo == null ? Map.of()
                : originalPveRepo.findAll().stream()
                .collect(Collectors.toMap(OriginalPveState::getPlayerId, OriginalPveState::getTowerFloor, Math::max));

        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt((PlayerProfile p) -> towerFloor(origTowerByPlayer, pveByPlayer, p.getId())).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Tầng 0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int floor = towerFloor(origTowerByPlayer, pveByPlayer, p.getId());
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Tầng " + floor;
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        floor, label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("TOWER", "Tháp Vô Tận", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildPurgatoryBoard(PlayerProfile me, List<PlayerProfile> players, Map<Long, PlayerBriefDto> briefs) {
        Map<Long, OriginalPveState> stateByPlayer = originalPveRepo == null ? Map.of()
                : originalPveRepo.findAll().stream()
                .collect(Collectors.toMap(OriginalPveState::getPlayerId, Function.identity(), (a, b) -> a));
        Map<Long, Integer> starsByPlayer = new HashMap<>();
        stateByPlayer.forEach((pid, st) -> starsByPlayer.put(pid, sumIntMapValues(st.getPurStars())));

        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt((PlayerProfile p) -> {
                            OriginalPveState st = stateByPlayer.get(p.getId());
                            return st == null ? 0 : st.getPurLayer();
                        }).reversed()
                        .thenComparing(Comparator.comparingInt((PlayerProfile p) -> starsByPlayer.getOrDefault(p.getId(), 0)).reversed())
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Tầng 0 (0★)";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            OriginalPveState st = stateByPlayer.get(p.getId());
            int layer = st == null ? 0 : st.getPurLayer();
            int stars = starsByPlayer.getOrDefault(p.getId(), 0);
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Tầng " + layer + " (" + stars + "★)";
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        layer, label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("PURGATORY", "BXH Cung Hades", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildRaceTowerBoard(PlayerProfile me, int raceType, List<PlayerProfile> players,
                                                   Map<Long, PlayerBriefDto> briefs) {
        Map<Long, Integer> floorByPlayer = new HashMap<>();
        if (originalRaceTowerRepo != null) {
            for (OriginalRaceTowerState st : originalRaceTowerRepo.findAll()) {
                Map<Integer, Integer> floors = parseIntMap(st.getFloorsJson());
                floorByPlayer.put(st.getPlayerId(), floors.getOrDefault(raceType, 0));
            }
        }
        String towerName = "BXH Tháp Hệ";
        if (originalRaceTowerCatalog != null) {
            var spec = originalRaceTowerCatalog.tower(raceType);
            if (spec != null && spec.name() != null && !spec.name().isBlank()) {
                towerName = "BXH " + spec.name();
            }
        }

        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingInt((PlayerProfile p) -> floorByPlayer.getOrDefault(p.getId(), 0)).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Tầng 0";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            int floor = floorByPlayer.getOrDefault(p.getId(), 0);
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = "Tầng " + floor;
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        floor, label,
                        "Lực chiến " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("RACE_TOWER_" + raceType, towerName, myRank, myLabel, entries);
    }

    private Map<Integer, Integer> parseIntMap(String json) {
        if (json == null || json.isBlank() || objectMapper == null) return Map.of();
        try {
            return objectMapper.readValue(json, new TypeReference<Map<Integer, Integer>>() { });
        } catch (Exception ignored) {
            return Map.of();
        }
    }

    private int sumIntMapValues(String json) {
        return parseIntMap(json).values().stream().mapToInt(Integer::intValue).sum();
    }

    private RankBoardDetailDto buildArenaBoard() {
        if (originalArenaService != null) {
            OriginalArenaDtos.ArenaOverviewDto orig = originalArenaService.getOverview();
            List<RankEntryDto> entries = new ArrayList<>();
            for (OriginalArenaDtos.LeaderboardRowDto e : orig.leaderboard()) {
                if (entries.size() >= MAX_ENTRIES) break;
                Long pid = null;
                if (e.realPlayer() && e.targetKey() != null && e.targetKey().startsWith("PLAYER_")) {
                    try {
                        pid = Long.parseLong(e.targetKey().substring("PLAYER_".length()));
                    } catch (NumberFormatException ignored) { }
                }
                String avatarKey = (e.headModelId() != null && !e.headModelId().isBlank())
                        ? (e.headModelId().startsWith("herohead_") ? e.headModelId() : "herohead_" + e.headModelId())
                        : null;
                entries.add(new RankEntryDto(
                        e.rank(),
                        pid,
                        e.name(),
                        e.level(),
                        e.score(),
                        e.score() + " điểm",
                        (e.title() == null || e.title().isBlank() ? "" : e.title() + " • ")
                                + "LC " + String.format("%,d", e.power()),
                        avatarKey,
                        e.isSelf()
                ));
            }
            return new RankBoardDetailDto(
                    "ARENA",
                    "Đấu Trường",
                    orig.rank(),
                    orig.score() + " điểm",
                    entries
            );
        }
        ArenaOverviewDto arena = arenaService.getOverview();
        List<RankEntryDto> entries = new ArrayList<>();
        for (ArenaOverviewDto.LeaderboardEntryDto e : arena.leaderboard()) {
            if (entries.size() >= MAX_ENTRIES) break;
            entries.add(new RankEntryDto(
                    e.rank(),
                    null,
                    e.name(),
                    0,
                    e.rating(),
                    e.rating() + " điểm",
                    (e.title() == null || e.title().isBlank() ? "" : e.title() + " • ")
                            + "LC " + String.format("%,d", e.combatPower()),
                    null,
                    e.isPlayer()
            ));
        }
        return new RankBoardDetailDto(
                "ARENA",
                "Đấu Trường",
                arena.playerRank(),
                arena.rating() + " điểm",
                entries
        );
    }

    private RankBoardDetailDto buildBossBoard(PlayerProfile me, List<PlayerProfile> players, Map<Long, PlayerBriefDto> briefs) {
        java.time.LocalDate today = GameTime.today();
        Map<Long, OriginalBossState> stateByPlayer = originalBossRepo == null ? Map.of()
                : originalBossRepo.findAll().stream()
                .collect(Collectors.toMap(OriginalBossState::getPlayerId, Function.identity(), (a, b) -> a));

        List<PlayerProfile> sorted = players.stream()
                .sorted(Comparator.comparingLong((PlayerProfile p) -> {
                            OriginalBossState st = stateByPlayer.get(p.getId());
                            return (st != null && today.equals(st.getResetDate())) ? st.getDailyDamage() : 0L;
                        }).reversed()
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> {
                            OriginalBossState st = stateByPlayer.get(p.getId());
                            return st == null ? 0L : st.getBestDamage();
                        }).reversed())
                        .thenComparing(Comparator.comparingLong((PlayerProfile p) -> briefs.get(p.getId()).power()).reversed())
                        .thenComparingLong(PlayerProfile::getId))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "0 ST";
        for (int i = 0; i < sorted.size(); i++) {
            PlayerProfile p = sorted.get(i);
            PlayerBriefDto brief = briefs.get(p.getId());
            OriginalBossState st = stateByPlayer.get(p.getId());
            long dailyDmg = (st != null && today.equals(st.getResetDate())) ? st.getDailyDamage() : 0L;
            long bestDmg = st == null ? 0L : st.getBestDamage();
            int rank = i + 1;
            boolean mine = p.getId().equals(me.getId());
            String label = String.format("%,d ST", dailyDmg);
            if (mine) {
                myRank = rank;
                myLabel = label;
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank, p.getId(), p.getUsername(), p.getPlayerLevel(),
                        dailyDmg, label,
                        "Kỷ lục " + String.format("%,d", bestDmg) + " • LC " + String.format("%,d", brief.power()),
                        brief.avatarKey(), mine
                ));
            }
        }
        return new RankBoardDetailDto("BOSS", "BXH Tấn Công Thứ Nguyên", myRank, myLabel, entries);
    }

    private RankBoardDetailDto buildGuildBoard(PlayerProfile me) {
        List<GuildMember> allMembers = guildMemberRepo.findAll();
        Map<Long, Integer> memberCounts = new HashMap<>();
        Long myGuildId = null;
        for (GuildMember gm : allMembers) {
            memberCounts.merge(gm.getGuildId(), 1, Integer::sum);
            if (me.getId().equals(gm.getPlayerId())) {
                myGuildId = gm.getGuildId();
            }
        }
        final Long finalMyGuildId = myGuildId;
        List<Guild> guilds = guildRepo.findAllByOrderByLevelDescExpDescIdAsc().stream()
                .filter(g -> (finalMyGuildId != null && finalMyGuildId.equals(g.getId()))
                        || (g.getName() != null && !g.getName().startsWith("E2E_")))
                .toList();

        List<RankEntryDto> entries = new ArrayList<>();
        int myRank = 0;
        String myLabel = "Chưa vào Bang";
        for (int i = 0; i < guilds.size(); i++) {
            Guild g = guilds.get(i);
            int rank = i + 1;
            boolean mine = myGuildId != null && myGuildId.equals(g.getId());
            int memberCount = Math.max(g.getMemberCount(), memberCounts.getOrDefault(g.getId(), 0));
            String label = "Lv." + g.getLevel() + " (" + String.format("%,d", g.getExp()) + " EXP)";
            if (mine) {
                myRank = rank;
                myLabel = g.getName() + " • Lv." + g.getLevel();
            }
            if (entries.size() < MAX_ENTRIES) {
                entries.add(new RankEntryDto(
                        rank,
                        g.getId(),
                        g.getName(),
                        g.getLevel(),
                        g.getLevel() * 1_000_000L + g.getExp(),
                        label,
                        "Thành viên " + memberCount + "/" + GuildService.MAX_GUILD_MEMBERS + " • Boss " + g.getBossStage(),
                        g.getBannerIcon(),
                        mine
                ));
            }
        }
        return new RankBoardDetailDto("GUILD", "Bảng Bang Hội", myRank, myLabel, entries);
    }

    private Map<Long, PlayerBriefDto> computeBriefs(List<PlayerProfile> players, Long selfPlayerId) {
        long now = Instant.now().toEpochMilli();
        Set<Long> playersWithOrigHeroes = null;
        if (originalHeroRepo != null) {
            // PERF-2: chỉ lấy playerId (trước đây findAll() nạp ~2.000 entity vào persistence context)
            playersWithOrigHeroes = new HashSet<>(originalHeroRepo.findDistinctOwnerPlayerIds());
        }
        final Set<Long> heroOwners = playersWithOrigHeroes;
        Map<Long, PlayerBriefDto> map = new HashMap<>(players.size() * 2);
        // Chỉ tính full combat power (nhiều truy vấn JPA) cho bản thân + top 60 người chơi hoạt động/cấp cao nhất,
        // tránh hàng trăm tài khoản guest/test khiến GET /api/ranks bị treo >30 giây.
        Set<Long> fullBriefIds = new HashSet<>();
        if (selfPlayerId != null) fullBriefIds.add(selfPlayerId);
        players.stream()
                .filter(p -> heroOwners == null || heroOwners.contains(p.getId()))
                .sorted(Comparator.comparingInt(PlayerProfile::getPlayerLevel).reversed()
                        .thenComparingInt(PlayerProfile::getHighestClearedStage).reversed()
                        .thenComparing(PlayerProfile::getLastActiveAt, Comparator.nullsLast(Comparator.reverseOrder()))
                        .thenComparingLong(PlayerProfile::getId))
                .limit(MAX_FULL_BRIEF_PLAYERS)
                .forEach(p -> fullBriefIds.add(p.getId()));

        // PERF-2: dựng lực chiến cho tới ~60 người chơi trong 1 khối FlushMode.MANUAL (1 lần flush thay vì mỗi truy vấn)
        return PersistenceFlushScope.readMostly(flushScope, () -> {
            computeBriefsInto(map, players, selfPlayerId, fullBriefIds, now);
            return map;
        });
    }

    private void computeBriefsInto(Map<Long, PlayerBriefDto> map, List<PlayerProfile> players, Long selfPlayerId,
                                   Set<Long> fullBriefIds, long now) {
        for (PlayerProfile p : players) {
            Long pid = p.getId();
            boolean isSelf = selfPlayerId != null && selfPlayerId.equals(pid);
            if (!isSelf) {
                CachedBrief cached = briefCache.get(pid);
                if (cached != null && cached.expiresAtMs() > now) {
                    map.put(pid, cached.dto());
                    continue;
                }
            }
            PlayerBriefDto dto = !fullBriefIds.contains(pid)
                    ? socialService.briefEmpty(p)
                    : socialService.brief(p, "NONE", false, false);
            map.put(pid, dto);
            briefCache.put(pid, new CachedBrief(dto, now + BRIEF_CACHE_TTL_MS));
        }
    }

    private static int campaignStage(Map<Long, Integer> origStageByPlayer, PlayerProfile p) {
        return Math.max(origStageByPlayer.getOrDefault(p.getId(), 0), p.getHighestClearedStage());
    }

    private static int towerFloor(Map<Long, Integer> origTowerByPlayer, Map<Long, PveProgress> pveByPlayer, Long playerId) {
        PveProgress p = pveByPlayer.get(playerId);
        int legacy = p == null ? 0 : p.getHighestTowerFloor();
        return Math.max(origTowerByPlayer.getOrDefault(playerId, 0), legacy);
    }
}
