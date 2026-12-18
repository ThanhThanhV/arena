package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalArenaCatalog;
import com.academy.arena.domain.catalog.OriginalArenaCatalog.DropWeight;
import com.academy.arena.domain.catalog.OriginalArenaCatalog.RankRewardDef;
import com.academy.arena.domain.catalog.OriginalArenaCatalog.TimeChestDef;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalArenaDtos.ArenaActionResultDto;
import com.academy.arena.dto.OriginalArenaDtos.ArenaChallengeResultDto;
import com.academy.arena.dto.OriginalArenaDtos.ArenaOverviewDto;
import com.academy.arena.dto.OriginalArenaDtos.BattleLogDto;
import com.academy.arena.dto.OriginalArenaDtos.DefenseLineupDto;
import com.academy.arena.dto.OriginalArenaDtos.DefenseUpdateRequest;
import com.academy.arena.dto.OriginalArenaDtos.HeroPreviewDto;
import com.academy.arena.dto.OriginalArenaDtos.LeaderboardRowDto;
import com.academy.arena.dto.OriginalArenaDtos.RankTierRewardDto;
import com.academy.arena.dto.OriginalArenaDtos.RewardItemDto;
import com.academy.arena.dto.OriginalArenaDtos.RivalDto;
import com.academy.arena.dto.OriginalArenaDtos.SeasonChestDto;
import com.academy.arena.repository.OriginalArenaStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalArenaOpponentFactory.BotSeed;
import com.academy.arena.service.OriginalArenaOpponentFactory.BuiltOpponent;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.LocalDate;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * C1 — Đấu Trường gốc (arena_pb: TAB_QualifyingReward, TAB_Thumbsup, TAB_SimpleShop[1007], TAB_Vip[10041]).
 */
@Service
public class OriginalArenaService {

    public static final int INITIAL_SCORE = 1000;
    public static final int MIN_SCORE = 800;
    private static final int STARTER_TICKETS = 5;
    private static final int DEV_TICKETS_FLOOR = 20;
    private static final int MAX_LOGS = 15;
    private static final DateTimeFormatter LOG_FMT = DateTimeFormatter.ofPattern("dd/MM HH:mm");

    private static final TypeReference<List<String>> STR_LIST = new TypeReference<>() { };
    private static final TypeReference<List<Long>> LONG_LIST = new TypeReference<>() { };
    private static final TypeReference<List<BattleLogDto>> LOG_LIST = new TypeReference<>() { };

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalArenaStateRepository stateRepo;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalArenaCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final CombatTeamBuilderService teamBuilder;
    private final CombatEngineService combatEngine;
    private final OriginalArenaOpponentFactory opponentFactory;
    private final ObjectMapper mapper;
    private final boolean devKeepResources;
    private final boolean starterTestMode;
    private final Random rng = new SecureRandom();
    private OriginalMissionService missionService;
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }
    private OriginalVipService vipService;

    public OriginalArenaService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalArenaStateRepository stateRepo,
            OriginalItemStackRepository stackRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalArenaCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            CombatTeamBuilderService teamBuilder,
            CombatEngineService combatEngine,
            OriginalArenaOpponentFactory opponentFactory,
            ObjectMapper mapper,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources,
            @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.stackRepo = stackRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.teamBuilder = teamBuilder;
        this.combatEngine = combatEngine;
        this.opponentFactory = opponentFactory;
        this.mapper = mapper;
        this.devKeepResources = devKeepResources;
        this.starterTestMode = starterTestMode;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setVipService(OriginalVipService vipService) {
        this.vipService = vipService;
    }

    @Transactional
    public ArenaOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        return buildOverview(me, st);
    }

    @Transactional
    public ArenaOverviewDto refreshRivals() {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, true);
        return buildOverview(me, st);
    }

    @Transactional
    public RivalDto inspectRival(String rivalKey) {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        Map<String, BuiltOpponent> pool = buildCandidatePool(me);
        BuiltOpponent opp = pool.get(rivalKey);
        if (opp == null) {
            throw new IllegalArgumentException("Không tìm thấy đối thủ Đấu Trường: " + rivalKey);
        }
        return opp.summary();
    }

    @Transactional
    public ArenaActionResultDto buyTickets(int count) {
        if (count < 1 || count > 99) {
            throw new IllegalArgumentException("Số lượng mua vé phải từ 1 đến 99.");
        }
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        long cost = (long) count * catalog.ticketBuyCostAmount();
        if (me.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + " KC để mua " + count + " Vé Khiêu Chiến).");
        }
        me.setGems(me.getGems() - cost);
        GrantResult grant = rewardService.grant(me, List.of(new ItemStack(catalog.ticketItemId(), count)));
        playerRepo.save(me);
        stateRepo.save(st);
        return new ArenaActionResultDto(
                "Đã mua " + count + " Vé Khiêu Chiến (-" + cost + " KC).",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    @Transactional
    public ArenaChallengeResultDto challenge(String rivalKey, boolean skip) {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);

        CombatTeamBuilderService.TeamBuild myTeam = teamBuilder.buildActiveFormationTeam(me);
        if (myTeam == null || myTeam.units().isEmpty()) {
            throw new IllegalArgumentException("Chưa bày trận");
        }

        int freeLimit = freeDailyLimit(me);
        int freeLeft = Math.max(0, freeLimit - st.getFreeAttacksUsedToday());
        boolean usedFree = freeLeft > 0;
        if (!usedFree) {
            consumeStack(me.getId(), catalog.ticketItemId(), 1L);
        } else {
            st.setFreeAttacksUsedToday(st.getFreeAttacksUsedToday() + 1);
        }

        Map<String, BuiltOpponent> pool = buildCandidatePool(me);
        BuiltOpponent opp = pool.get(rivalKey);
        if (opp == null) {
            throw new IllegalArgumentException("Đối thủ không còn hợp lệ, vui lòng làm mới danh sách.");
        }

        int rankBefore = computeMyRank(me.getId(), st.getScore(), pool);
        int scoreBefore = st.getScore();

        long seed = rng.nextLong();
        BattleReportDto report = combatEngine.simulate(
                0,
                "ARENA_" + rivalKey,
                "Đấu Trường vs " + opp.summary().name(),
                "fightground_" + catalog.fightGround(),
                myTeam.units(),
                opp.enemyUnits(),
                myTeam.aura(),
                opp.enemyAura(),
                seed,
                myTeam.artifactSpec(),
                myTeam.duelDiskSpec(),
                myTeam.supportSpec()
        );
        final Long recordedVideoId = videoService != null
                ? videoService.recordBattle(me, "ARENA", "Đấu Trường vs " + opp.summary().name(), opp.summary().name(), report)
                : null;

        boolean win = report.victory();
        int diff = opp.summary().score() - scoreBefore;
        int delta = win
                ? Math.max(12, Math.min(30, 20 + diff / 25))
                : -Math.max(8, Math.min(18, 12 - diff / 40));
        int scoreAfter = Math.max(MIN_SCORE, scoreBefore + delta);
        st.setScore(scoreAfter);
        if (scoreAfter > st.getPeakScore()) st.setPeakScore(scoreAfter);
        if (win) st.setWins(st.getWins() + 1);
        else st.setLosses(st.getLosses() + 1);
        st.setSeasonBattleCount(st.getSeasonBattleCount() + 1);

        // Roll authentic TAB_QualifyingReward[1] u_WinReward / u_LoseReward
        List<DropWeight> rewardDrops = win ? catalog.winRewards() : catalog.loseRewards();
        List<ItemStack> rolled = new ArrayList<>();
        for (DropWeight dw : rewardDrops) {
            rolled.addAll(dropService.roll(dw.dropId(), rng));
        }
        GrantResult grant = rewardService.grant(me, rolled);

        // Update real opponent score & log if PvP
        if (opp.realPlayerId() != null && !opp.realPlayerId().equals(me.getId())) {
            stateRepo.findByPlayerId(opp.realPlayerId()).ifPresent(defSt -> {
                int defDelta = win ? -8 : 6;
                defSt.setScore(Math.max(MIN_SCORE, defSt.getScore() + defDelta));
                List<BattleLogDto> defLogs = parseLogs(defSt.getBattleLogsJson());
                defLogs.add(0, new BattleLogDto(
                        String.valueOf(System.nanoTime()),
                        GameTime.nowDateTime().format(LOG_FMT),
                        false,
                        displayName(me),
                        resolveHeadModel(myTeam),
                        !win,
                        defDelta,
                        defSt.getScore(),
                        0,
                        recordedVideoId
                ));
                if (defLogs.size() > MAX_LOGS) defLogs = new ArrayList<>(defLogs.subList(0, MAX_LOGS));
                defSt.setBattleLogsJson(writeJson(defLogs));
                stateRepo.save(defSt);
            });
        }

        int rankAfter = computeMyRank(me.getId(), scoreAfter, buildCandidatePool(me));
        List<BattleLogDto> logs = parseLogs(st.getBattleLogsJson());
        logs.add(0, new BattleLogDto(
                String.valueOf(System.nanoTime()),
                GameTime.nowDateTime().format(LOG_FMT),
                true,
                opp.summary().name(),
                opp.summary().headModelId(),
                win,
                scoreAfter - scoreBefore,
                scoreAfter,
                rankAfter,
                recordedVideoId
        ));
        if (logs.size() > MAX_LOGS) logs = new ArrayList<>(logs.subList(0, MAX_LOGS));
        st.setBattleLogsJson(writeJson(logs));

        // Refresh rivals after battle
        Map<String, BuiltOpponent> freshPool = buildCandidatePool(me);
        List<RivalDto> cands = freshPool.values().stream().map(BuiltOpponent::summary).toList();
        st.setRivalsJson(writeJson(opponentFactory.pickFourRivalKeys(scoreAfter, cands, rng)));

        playerRepo.save(me);
        stateRepo.save(st);

        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_ARENA_BATTLE, 1);
        }

        boolean skipApplied = skip && isSkipUnlocked(me, st);
        String msg = win
                ? ("Chiến thắng " + opp.summary().name() + "! +" + (scoreAfter - scoreBefore) + " điểm")
                : ("Thất bại trước " + opp.summary().name() + " (" + (scoreAfter - scoreBefore) + " điểm)");

        return new ArenaChallengeResultDto(
                win, scoreBefore, scoreAfter, scoreAfter - scoreBefore,
                rankBefore, rankAfter, skipApplied,
                toRewardDtos(grant.items()), report,
                buildOverview(me, st), msg
        );
    }

    @Transactional
    public ArenaActionResultDto claimSeasonChest(int index) {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        TimeChestDef chest = catalog.timeRewards().stream()
                .filter(c -> c.index() == index)
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy rương mùa #" + index));
        if (st.getSeasonBattleCount() < chest.battles()) {
            throw new IllegalStateException("Cần đấu đủ " + chest.battles() + " trận trong mùa (hiện " + st.getSeasonBattleCount() + ").");
        }
        int bit = 1 << index;
        if ((st.getSeasonChestMask() & bit) != 0) {
            throw new IllegalStateException("Bạn đã nhận rương mốc " + chest.battles() + " trận rồi.");
        }
        st.setSeasonChestMask(st.getSeasonChestMask() | bit);
        List<ItemStack> rolled = dropService.roll(chest.dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(chest.dropId());
        GrantResult grant = rewardService.grant(me, rolled);
        playerRepo.save(me);
        stateRepo.save(st);
        return new ArenaActionResultDto(
                "Đã nhận Rương Mùa mốc " + chest.battles() + " trận!",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    @Transactional
    public ArenaActionResultDto claimDailyReward() {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        LocalDate today = GameTime.today();
        if (today.equals(st.getDailyRewardClaimedDate())) {
            throw new IllegalStateException("Bạn đã nhận thưởng xếp hạng hằng ngày hôm nay rồi.");
        }
        int myRank = computeMyRank(me.getId(), st.getScore(), buildCandidatePool(me));
        RankRewardDef tier = catalog.everydayRewardForRank(myRank);
        if (tier == null) throw new IllegalStateException("Không tìm thấy mốc thưởng hạng ngày.");
        st.setDailyRewardClaimedDate(today);
        List<ItemStack> rolled = dropService.roll(tier.dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(tier.dropId());
        GrantResult grant = rewardService.grant(me, rolled);
        playerRepo.save(me);
        stateRepo.save(st);
        return new ArenaActionResultDto(
                "Đã nhận Thưởng Hằng Ngày (" + tier.rankLabel() + ")!",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    @Transactional
    public ArenaActionResultDto claimSeasonReward() {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        String seasonKey = currentSeasonKey();
        if (seasonKey.equals(st.getSeasonRewardClaimedKey())) {
            throw new IllegalStateException("Bạn đã nhận thưởng mùa này rồi.");
        }
        int myRank = computeMyRank(me.getId(), st.getScore(), buildCandidatePool(me));
        RankRewardDef tier = catalog.endRewardForRank(myRank);
        if (tier == null) throw new IllegalStateException("Không tìm thấy mốc thưởng kết mùa.");
        st.setSeasonRewardClaimedKey(seasonKey);
        List<ItemStack> rolled = dropService.roll(tier.dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(tier.dropId());
        GrantResult grant = rewardService.grant(me, rolled);
        playerRepo.save(me);
        stateRepo.save(st);
        return new ArenaActionResultDto(
                "Đã nhận Thưởng Kết Mùa (" + tier.rankLabel() + ")!",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    @Transactional
    public ArenaActionResultDto praise(String targetKey) {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        int limit = catalog.thumbsup().limit();
        if (st.getPraiseCountToday() >= limit) {
            throw new IllegalStateException("Đã hết lượt Tán Dương hôm nay (" + limit + "/" + limit + ").");
        }
        List<String> praised = parseStrList(st.getPraisedTargetsJson());
        if (praised.contains(targetKey)) {
            throw new IllegalStateException("Bạn đã Tán Dương người chơi này hôm nay rồi.");
        }
        praised.add(targetKey);
        st.setPraiseCountToday(st.getPraiseCountToday() + 1);
        st.setPraisedTargetsJson(writeJson(praised));

        List<ItemStack> rolled = dropService.roll(catalog.thumbsup().dropId(), rng);
        if (rolled.isEmpty()) rolled = dropService.preview(catalog.thumbsup().dropId());
        GrantResult grant = rewardService.grant(me, rolled);
        playerRepo.save(me);
        stateRepo.save(st);
        return new ArenaActionResultDto(
                "Tán Dương thành công!",
                toRewardDtos(grant.items()),
                buildOverview(me, st)
        );
    }

    @Transactional
    public ArenaOverviewDto updateDefense(DefenseUpdateRequest req) {
        PlayerProfile me = lockMe();
        OriginalArenaState st = loadAndRefreshState(me, false);
        FormationPattern pattern = FormationPattern.APK_RING_WIND;
        if (req != null && req.formationPattern() != null && !req.formationPattern().isBlank()) {
            try { pattern = FormationPattern.valueOf(req.formationPattern()); } catch (IllegalArgumentException ignored) { }
        }
        List<Long> cleanIds = new ArrayList<>();
        Set<Long> owned = new HashSet<>();
        for (OriginalHeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(me.getId())) {
            owned.add(h.getId());
        }
        Set<Long> seen = new HashSet<>();
        if (req != null && req.slotHeroIds() != null) {
            for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, req.slotHeroIds().size()); i++) {
                Long id = req.slotHeroIds().get(i);
                if (id != null && owned.contains(id) && seen.add(id)) {
                    cleanIds.add(id);
                } else {
                    cleanIds.add(null);
                }
            }
        }
        st.setDefensePattern(pattern.name());
        st.setDefenseSlotsJson(writeJson(cleanIds));
        stateRepo.save(st);
        return buildOverview(me, st);
    }

    // ------------------------------------------------------------------ Helpers

    private PlayerProfile lockMe() {
        Long id = bootstrapService.getOrCreateDefaultPlayer().getId();
        return playerRepo.findByIdForUpdate(id)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private OriginalArenaState loadAndRefreshState(PlayerProfile me, boolean forceRefreshRivals) {
        LocalDate today = GameTime.today();
        String season = currentSeasonKey();
        OriginalArenaState st = stateRepo.findByPlayerId(me.getId()).orElseGet(() -> {
            OriginalArenaState created = new OriginalArenaState();
            created.setPlayerId(me.getId());
            created.setScore(INITIAL_SCORE);
            created.setPeakScore(INITIAL_SCORE);
            created.setSeasonKey(season);
            created.setDailyDate(today);
            created.setDefensePattern(me.getFormationPattern() != null ? me.getFormationPattern().name() : "APK_RING_WIND");
            return stateRepo.save(created);
        });

        boolean dirty = false;
        if (!today.equals(st.getDailyDate())) {
            st.setDailyDate(today);
            st.setFreeAttacksUsedToday(0);
            st.setPraiseCountToday(0);
            st.setPraisedTargetsJson("[]");
            dirty = true;
        }
        if (!season.equals(st.getSeasonKey())) {
            st.setSeasonKey(season);
            st.setSeasonBattleCount(0);
            st.setSeasonChestMask(0);
            dirty = true;
        }
        if (!st.isStarterTicketsGranted()) {
            rewardService.grant(me, List.of(new ItemStack(catalog.ticketItemId(), STARTER_TICKETS)));
            st.setStarterTicketsGranted(true);
            dirty = true;
        }
        if (devKeepResources || starterTestMode) {
            long have = getStackCount(me.getId(), catalog.ticketItemId());
            if (have < DEV_TICKETS_FLOOR) {
                rewardService.grant(me, List.of(new ItemStack(catalog.ticketItemId(), DEV_TICKETS_FLOOR - have)));
            }
        }

        List<String> rivalKeys = parseStrList(st.getRivalsJson());
        if (forceRefreshRivals || rivalKeys.isEmpty()) {
            Map<String, BuiltOpponent> pool = buildCandidatePool(me);
            List<RivalDto> cands = pool.values().stream().map(BuiltOpponent::summary).toList();
            st.setRivalsJson(writeJson(opponentFactory.pickFourRivalKeys(st.getScore(), cands, rng)));
            dirty = true;
        }
        if (dirty) {
            playerRepo.save(me);
            stateRepo.save(st);
        }
        return st;
    }

    private ArenaOverviewDto buildOverview(PlayerProfile me, OriginalArenaState st) {
        Map<String, BuiltOpponent> pool = buildCandidatePool(me);
        CombatTeamBuilderService.TeamBuild myTeam = teamBuilder.buildActiveFormationTeam(me);
        long myPower = myTeam != null ? myTeam.totalPower() : 0L;
        String myHead = resolveHeadModel(myTeam);

        // Merge leaderboard (self + bots + real players), sorted by score DESC, power DESC
        record Entry(String key, boolean isSelf, boolean realPlayer, String name, String title,
                     int level, int score, long power, String head) { }
        List<Entry> entries = new ArrayList<>();
        entries.add(new Entry(
                "PLAYER_" + me.getId(), true, true, displayName(me), "Bạn",
                me.getPlayerLevel(), st.getScore(), myPower, myHead));
        for (BuiltOpponent opp : pool.values()) {
            RivalDto r = opp.summary();
            entries.add(new Entry(
                    r.rivalKey(), false, r.realPlayer(), r.name(), r.title(),
                    r.level(), r.score(), r.power(), r.headModelId()));
        }
        entries.sort(Comparator.comparingInt(Entry::score).reversed()
                .thenComparing(Comparator.comparingLong(Entry::power).reversed()));

        int myRank = 1;
        Map<String, Integer> rankByKey = new HashMap<>();
        Set<String> praisedSet = new HashSet<>(parseStrList(st.getPraisedTargetsJson()));
        int praiseLimit = catalog.thumbsup().limit();
        int praiseTop = catalog.thumbsup().topNum();
        int praiseLeft = Math.max(0, praiseLimit - st.getPraiseCountToday());

        List<LeaderboardRowDto> lb = new ArrayList<>();
        for (int i = 0; i < entries.size(); i++) {
            Entry e = entries.get(i);
            int rank = i + 1;
            rankByKey.put(e.key(), rank);
            if (e.isSelf()) myRank = rank;
            if (rank <= praiseTop) {
                boolean already = praisedSet.contains(e.key());
                boolean canPraise = !e.isSelf() && !already && praiseLeft > 0;
                lb.add(new LeaderboardRowDto(
                        rank, e.key(), e.isSelf(), e.realPlayer(),
                        e.name(), e.title(), e.level(), e.score(), e.power(), e.head(),
                        canPraise, already));
            }
        }

        // Resolve 4 matched rivals with live ranks
        List<String> rivalKeys = parseStrList(st.getRivalsJson());
        List<RivalDto> rivals = new ArrayList<>();
        for (String key : rivalKeys) {
            BuiltOpponent opp = pool.get(key);
            if (opp != null) {
                RivalDto s = opp.summary();
                int r = rankByKey.getOrDefault(key, s.rank());
                rivals.add(new RivalDto(
                        s.rivalKey(), s.realPlayer(), s.targetPlayerId(),
                        s.name(), s.title(), s.level(), s.score(), r,
                        s.power(), s.headModelId(), s.heroes()));
            }
        }
        if (rivals.isEmpty()) {
            List<RivalDto> cands = pool.values().stream().map(BuiltOpponent::summary).toList();
            for (String key : opponentFactory.pickFourRivalKeys(st.getScore(), cands, rng)) {
                BuiltOpponent opp = pool.get(key);
                if (opp != null) {
                    RivalDto s = opp.summary();
                    rivals.add(new RivalDto(
                            s.rivalKey(), s.realPlayer(), s.targetPlayerId(),
                            s.name(), s.title(), s.level(), s.score(),
                            rankByKey.getOrDefault(key, s.rank()),
                            s.power(), s.headModelId(), s.heroes()));
                }
            }
        }
        rivals.sort(Comparator.comparingInt(RivalDto::score).thenComparingLong(RivalDto::power));

        // 7 season chests
        List<SeasonChestDto> chests = new ArrayList<>();
        for (TimeChestDef c : catalog.timeRewards()) {
            boolean unlocked = st.getSeasonBattleCount() >= c.battles();
            boolean claimed = (st.getSeasonChestMask() & (1 << c.index())) != 0;
            chests.add(new SeasonChestDto(c.index(), c.battles(), unlocked, claimed, previewDrop(c.dropId())));
        }

        // 12 daily & 12 season-end tiers
        List<RankTierRewardDto> everyday = new ArrayList<>();
        for (RankRewardDef r : catalog.everydayRewards()) {
            everyday.add(new RankTierRewardDto(
                    r.index(), r.rankMin(), r.rankMax(), r.rankLabel(),
                    r.matches(myRank), previewDrop(r.dropId())));
        }
        List<RankTierRewardDto> endRewards = new ArrayList<>();
        for (RankRewardDef r : catalog.endRewards()) {
            endRewards.add(new RankTierRewardDto(
                    r.index(), r.rankMin(), r.rankMax(), r.rankLabel(),
                    r.matches(myRank), previewDrop(r.dropId())));
        }

        int freeLimit = freeDailyLimit(me);
        int freeLeft = Math.max(0, freeLimit - st.getFreeAttacksUsedToday());

        return new ArenaOverviewDto(
                myRank,
                st.getScore(),
                st.getPeakScore(),
                st.getWins(),
                st.getLosses(),
                myPower,
                me.getPlayerLevel(),
                displayName(me),
                myHead,
                freeLeft,
                freeLimit,
                catalog.ticketItemId(),
                getStackCount(me.getId(), catalog.ticketItemId()),
                catalog.ticketBuyCostAmount(),
                catalog.reputationItemId(),
                getStackCount(me.getId(), catalog.reputationItemId()),
                catalog.arenaShopId(),
                secondsUntilSeasonEnd(),
                st.getSeasonBattleCount(),
                isSkipUnlocked(me, st),
                catalog.skipUnlockBattles(),
                praiseLeft,
                praiseLimit,
                praiseTop,
                GameTime.today().equals(st.getDailyRewardClaimedDate()),
                currentSeasonKey().equals(st.getSeasonRewardClaimedKey()),
                chests,
                rivals,
                lb,
                everyday,
                endRewards,
                parseLogs(st.getBattleLogsJson()),
                buildDefenseDto(me, st, myTeam)
        );
    }

    private Map<String, BuiltOpponent> buildCandidatePool(PlayerProfile me) {
        Map<String, BuiltOpponent> pool = new LinkedHashMap<>();
        int idx = 1;
        for (BotSeed bot : opponentFactory.botRoster()) {
            pool.put(bot.key(), opponentFactory.buildBotOpponent(bot, idx++));
        }
        // Include up to 20 real players with canonical defense lineups
        List<OriginalArenaState> others = stateRepo.findAllByOrderByScoreDescIdAsc();
        int realAdded = 0;
        for (OriginalArenaState otherSt : others) {
            if (otherSt.getPlayerId().equals(me.getId())) continue;
            if (realAdded >= 20) break;
            PlayerProfile otherProf = playerRepo.findById(otherSt.getPlayerId()).orElse(null);
            if (otherProf == null) continue;
            FormationPattern pat = parsePattern(otherSt.getDefensePattern());
            List<Long> defSlots = parseLongList(otherSt.getDefenseSlotsJson());
            CombatTeamBuilderService.TeamBuild defBuild = teamBuilder.buildOriginalDefenseEnemyTeam(otherProf, pat, defSlots);
            if (defBuild == null || defBuild.units().isEmpty()) continue;
            BuiltOpponent built = opponentFactory.buildRealOpponent(otherProf, otherSt, idx++, defBuild);
            pool.put(built.summary().rivalKey(), built);
            realAdded++;
        }
        return pool;
    }

    private int computeMyRank(Long myId, int myScore, Map<String, BuiltOpponent> pool) {
        int rank = 1;
        for (BuiltOpponent opp : pool.values()) {
            if (opp.summary().score() > myScore) rank++;
        }
        return rank;
    }

    private DefenseLineupDto buildDefenseDto(PlayerProfile me, OriginalArenaState st, CombatTeamBuilderService.TeamBuild fallbackTeam) {
        FormationPattern pat = parsePattern(st.getDefensePattern());
        List<Long> slotIds = parseLongList(st.getDefenseSlotsJson());
        CombatTeamBuilderService.TeamBuild defTeam = teamBuilder.buildOriginalDefenseEnemyTeam(me, pat, slotIds);
        if (defTeam == null) defTeam = fallbackTeam;
        List<HeroPreviewDto> heroes = new ArrayList<>();
        long power = 0L;
        if (defTeam != null) {
            power = defTeam.totalPower();
            for (CombatUnit u : defTeam.units()) {
                String raw = u.getTemplate().assetKey();
                String modelId = raw != null && raw.startsWith("sanim_") ? raw.substring(6) : "";
                heroes.add(new HeroPreviewDto(0L, u.getTemplate().name(), modelId, 1, u.getLevel(), 5, u.getCombatPower()));
            }
        }
        return new DefenseLineupDto(pat.name(), slotIds, heroes, power);
    }

    private boolean isSkipUnlocked(PlayerProfile me, OriginalArenaState st) {
        return st.getWins() + st.getLosses() >= catalog.skipUnlockBattles()
                || me.getPlayerLevel() >= catalog.skipUnlockLevel();
    }

    private int freeDailyLimit(PlayerProfile me) {
        int vip = 0;
        if (vipService != null) {
            try {
                vip = vipService.getOverview().vipLevel();
            } catch (RuntimeException ignored) { }
        }
        return catalog.freeDailyForVip(vip);
    }

    private List<RewardItemDto> previewDrop(int dropId) {
        List<ItemStack> stacks = dropService.preview(dropId);
        List<RewardItemDto> out = new ArrayList<>(stacks.size());
        for (ItemStack s : stacks) {
            OriginalItemCatalog.Item it = itemCatalog.get(s.itemId());
            String name = it != null ? it.name() : ("#" + s.itemId());
            int q = it != null ? it.quality() : 1;
            long icon = it != null ? it.icon() : s.itemId();
            out.add(new RewardItemDto(s.itemId(), name, q, icon, s.count()));
        }
        return out;
    }

    private List<RewardItemDto> toRewardDtos(List<GrantedItem> items) {
        List<RewardItemDto> out = new ArrayList<>(items.size());
        for (GrantedItem g : items) {
            out.add(new RewardItemDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()));
        }
        return out;
    }

    private long getStackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .map(OriginalItemStack::getCount)
                .orElse(0L);
    }

    private void consumeStack(Long playerId, int itemId, long amount) {
        OriginalItemStack stack = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        long have = stack == null ? 0L : stack.getCount();
        if (have < amount) {
            String itemName = itemCatalog.name(itemId);
            throw new IllegalStateException("Không đủ " + itemName + " (cần " + amount + ", đang có " + have + "). Hãy mua thêm vé!");
        }
        stack.setCount(have - amount);
        stackRepo.save(stack);
    }

    private String resolveHeadModel(CombatTeamBuilderService.TeamBuild team) {
        if (team != null && !team.units().isEmpty()) {
            String k = team.units().get(0).getTemplate().assetKey();
            if (k != null && k.startsWith("sanim_")) return k.substring(6);
        }
        return "125161";
    }

    private String displayName(PlayerProfile p) {
        return p.getUsername() != null && !p.getUsername().isBlank() ? p.getUsername() : ("Học Viên #" + p.getId());
    }

    private FormationPattern parsePattern(String name) {
        if (name != null && !name.isBlank()) {
            try { return FormationPattern.valueOf(name); } catch (IllegalArgumentException ignored) { }
        }
        return FormationPattern.APK_RING_WIND;
    }

    private String currentSeasonKey() {
        LocalDate monday = GameTime.today().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        return monday.toString();
    }

    private long secondsUntilSeasonEnd() {
        ZonedDateTime now = ZonedDateTime.now(GameTime.zone());
        ZonedDateTime nextMonday = now.toLocalDate()
                .with(TemporalAdjusters.next(DayOfWeek.MONDAY))
                .atStartOfDay(now.getZone());
        return Math.max(60L, Duration.between(now, nextMonday).getSeconds());
    }

    private List<String> parseStrList(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, STR_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private List<Long> parseLongList(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, LONG_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private List<BattleLogDto> parseLogs(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try { return new ArrayList<>(mapper.readValue(json, LOG_LIST)); } catch (Exception e) { return new ArrayList<>(); }
    }

    private String writeJson(Object obj) {
        try { return mapper.writeValueAsString(obj); } catch (Exception e) { return "[]"; }
    }
}
