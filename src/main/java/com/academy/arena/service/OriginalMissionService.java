package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalDropCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.Achievement;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.DailyActiveChest;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.DailyMission;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.MainTask;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalMissionState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.WelfareState;
import com.academy.arena.dto.OriginalMissionDtos.DailyActiveChestDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionClaimResultDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionItemDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionOverviewDto;
import com.academy.arena.dto.OriginalMissionDtos.RewardPreviewDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.ArtifactInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.repository.ShopDailyStateRepository;
import com.academy.arena.repository.WelfareStateRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * GĐ 6.0c — Hệ thống Nhiệm Vụ gốc (mission_pb: TAB_DailyMission, TAB_DailyActive,
 * TAB_Achievement, TAB_MainTask) đọc 100% số liệu từ original-missions.json và trao thưởng
 * qua TAB_Drop (OriginalDropService + OriginalRewardService).
 */
@Service
public class OriginalMissionService {

    /** Mã loại nhiệm vụ theo TAB_DailyMission / TAB_Achievement / TAB_MainTask (original-missions.json). */
    public static final int TYPE_LOGIN = 1;
    public static final int TYPE_SUMMON = 2;
    public static final int TYPE_ARENA_BATTLE = 3;
    public static final int TYPE_FAST_FIGHT = 4;
    public static final int TYPE_TOWER = 5;
    public static final int TYPE_GUILD_BOSS = 6;
    public static final int TYPE_GUILD_BUILD = 7;
    public static final int TYPE_RISKS = 9;
    public static final int TYPE_DAILY_INSTANCE = 10;
    public static final int TYPE_FRIEND_GIFT = 12;
    public static final int TYPE_ARENA_BEST_RANK = 20;
    public static final int TYPE_CRAFT_EQUIP = 21;
    public static final int TYPE_CRAFT_SIGIL = 22;
    public static final int TYPE_FACTION_SUMMON = 23;
    public static final int TYPE_RISKS_ORANGE = 24;
    public static final int TYPE_DISMANTLE_HERO = 25;
    public static final int TYPE_GUILD_BOSS_KILL = 26;
    public static final int TYPE_PVP_HIGHER_POWER_WIN = 29;
    public static final int TYPE_SHOP_REFRESH = 58;
    public static final int TYPE_PVP_100K_KILL = 62;
    public static final int TYPE_PVP_SINGLE_DMG = 65;
    public static final int TYPE_PVP_SINGLE_HEAL = 66;
    public static final int TYPE_PREMIUM_SUMMON = 67;
    public static final int TYPE_BREAKTHROUGH = 75;
    public static final int TYPE_ARTIFACT_UNLOCK = 76;
    public static final int TYPE_ARTIFACT_EQUIP = 77;
    public static final int TYPE_CLAIM_ACHIEVEMENT = 78;
    public static final int TYPE_TREASURE_SPIN = 79;
    public static final int TYPE_ADD_FRIEND = 80;
    public static final int TYPE_GOLD_INSTANCE = 82;
    /** TAB_MainQuestAdv loại 107; TAB_MainTask loại 82 tham số 2 cũng là PB EXP. */
    public static final int TYPE_EXP_INSTANCE = 107;
    public static final int TYPE_WAR_PASS_CLAIM = 93;
    public static final int TYPE_SHOP_BUY_COUNT = 57;
    public static final int TYPE_WORLD_CHAT = 104;
    public static final int TYPE_SHOP_DIAMOND_SPEND = 106;
    public static final int TYPE_GOLD_EXCHANGE = 114;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalMissionStateRepository stateRepo;
    private final OriginalMissionCatalog missionCatalog;
    private final OriginalDropCatalog dropCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final OriginalCampaignStateRepository campaignRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalEquipmentInstanceRepository equipRepo;
    private final OriginalEquipmentCatalog equipmentCatalog;
    private final PveProgressRepository pveRepo;
    private final ArenaProfileRepository arenaRepo;
    private final GuildMemberRepository guildMemberRepo;
    private final ShopDailyStateRepository shopDailyRepo;
    private final ObjectMapper mapper;
    private OriginalPveStateRepository originalPveRepo;
    private FormationSlotRepository formationSlotRepo;
    private FriendshipRepository friendshipRepo;
    private ArtifactInstanceRepository artifactRepo;
    private WelfareStateRepository welfareRepo;
    private ObjectProvider<CombatTeamBuilderService> teamBuilderProvider;
    private OriginalActivityService originalActivityService;
    private com.academy.arena.repository.OriginalArenaStateRepository originalArenaRepo;
    private com.academy.arena.repository.OriginalArtifactStateRepository originalArtifactRepo;
    private com.academy.arena.repository.OriginalActivityStateRepository originalActivityRepo;
    private com.academy.arena.repository.OriginalRisksStateRepository originalRisksRepo;

    @Autowired(required = false)
    public void setOriginalRisksRepo(com.academy.arena.repository.OriginalRisksStateRepository originalRisksRepo) {
        this.originalRisksRepo = originalRisksRepo;
    }

    @Autowired(required = false)
    public void setOriginalActivityService(@org.springframework.context.annotation.Lazy OriginalActivityService originalActivityService) {
        this.originalActivityService = originalActivityService;
    }

    @Autowired(required = false)
    public void setOriginalExtraStateRepos(
            com.academy.arena.repository.OriginalArenaStateRepository originalArenaRepo,
            com.academy.arena.repository.OriginalArtifactStateRepository originalArtifactRepo,
            com.academy.arena.repository.OriginalActivityStateRepository originalActivityRepo) {
        this.originalArenaRepo = originalArenaRepo;
        this.originalArtifactRepo = originalArtifactRepo;
        this.originalActivityRepo = originalActivityRepo;
    }

    public OriginalMissionService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalMissionStateRepository stateRepo,
            OriginalMissionCatalog missionCatalog,
            OriginalDropCatalog dropCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            OriginalCampaignStateRepository campaignRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalEquipmentInstanceRepository equipRepo,
            OriginalEquipmentCatalog equipmentCatalog,
            PveProgressRepository pveRepo,
            ArenaProfileRepository arenaRepo,
            GuildMemberRepository guildMemberRepo,
            ShopDailyStateRepository shopDailyRepo,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.missionCatalog = missionCatalog;
        this.dropCatalog = dropCatalog;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.campaignRepo = campaignRepo;
        this.heroRepo = heroRepo;
        this.equipRepo = equipRepo;
        this.equipmentCatalog = equipmentCatalog;
        this.pveRepo = pveRepo;
        this.arenaRepo = arenaRepo;
        this.guildMemberRepo = guildMemberRepo;
        this.shopDailyRepo = shopDailyRepo;
        this.mapper = mapper;
    }

    @Autowired(required = false)
    public void setOriginalPveRepo(OriginalPveStateRepository originalPveRepo) {
        this.originalPveRepo = originalPveRepo;
    }

    @Autowired(required = false)
    public void setFormationSlotRepo(FormationSlotRepository formationSlotRepo) {
        this.formationSlotRepo = formationSlotRepo;
    }

    @Autowired(required = false)
    public void setFriendshipRepo(FriendshipRepository friendshipRepo) {
        this.friendshipRepo = friendshipRepo;
    }

    @Autowired(required = false)
    public void setArtifactRepo(ArtifactInstanceRepository artifactRepo) {
        this.artifactRepo = artifactRepo;
    }

    @Autowired(required = false)
    public void setWelfareRepo(WelfareStateRepository welfareRepo) {
        this.welfareRepo = welfareRepo;
    }

    @Autowired(required = false)
    public void setTeamBuilderProvider(ObjectProvider<CombatTeamBuilderService> teamBuilderProvider) {
        this.teamBuilderProvider = teamBuilderProvider;
    }

    @Transactional
    public MissionOverviewDto getOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalMissionState st = getOrResetState(player.getId());
        return buildOverview(player, st);
    }

    /** Ghi nhận tiến độ cho cả nhiệm vụ ngày (reset 0h) lẫn thành tựu/chính tuyến tích lũy. */
    @Transactional
    public void recordProgress(long playerId, int missionType, int delta) {
        if (delta <= 0) return;
        OriginalMissionState st = getOrResetState(playerId);
        Map<Integer, Integer> daily = parseCounters(st.getDailyCountersJson());
        daily.merge(missionType, delta, Integer::sum);
        st.setDailyCountersJson(writeCounters(daily));
        Map<Integer, Integer> lifetime = parseCounters(st.getLifetimeCountersJson());
        lifetime.merge(missionType, delta, Integer::sum);
        st.setLifetimeCountersJson(writeCounters(lifetime));
        stateRepo.save(st);
    }

    /** Bộ đếm tích lũy theo loại nhiệm vụ, chỉ đọc. */
    public Map<Integer, Integer> lifetimeCounters(long playerId) {
        return stateRepo.findByPlayerId(playerId).map(s -> parseCounters(s.getLifetimeCountersJson())).orElseGet(HashMap::new);
    }

    @Transactional
    public void recordDailyProgress(long playerId, int missionType, int delta) {
        recordProgress(playerId, missionType, delta);
    }

    /** Ghi nhận mốc đỉnh cao nhất từng đạt (vd: sát thương/trị liệu đơn 1 tướng trong PvP — Type 65/66). */
    @Transactional
    public void recordMaxProgress(long playerId, int missionType, int value) {
        if (value <= 0) return;
        OriginalMissionState st = getOrResetState(playerId);
        Map<Integer, Integer> lifetime = parseCounters(st.getLifetimeCountersJson());
        int cur = lifetime.getOrDefault(missionType, 0);
        if (value > cur) {
            lifetime.put(missionType, value);
            st.setLifetimeCountersJson(writeCounters(lifetime));
            stateRepo.save(st);
        }
    }

    /** Ghi nhận thứ hạng cao nhất (số nhỏ nhất > 0, vd: Xếp hạng Đấu Trường Top 10/3/2/1 — Type 20). */
    @Transactional
    public void recordBestRank(long playerId, int missionType, int rank) {
        if (rank <= 0) return;
        OriginalMissionState st = getOrResetState(playerId);
        Map<Integer, Integer> lifetime = parseCounters(st.getLifetimeCountersJson());
        int cur = lifetime.getOrDefault(missionType, 0);
        if (cur == 0 || rank < cur) {
            lifetime.put(missionType, rank);
            st.setLifetimeCountersJson(writeCounters(lifetime));
            stateRepo.save(st);
        }
    }

    @Transactional
    public MissionClaimResultDto claimDaily(int missionId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        DailyMission dm = missionCatalog.dailyById(missionId);
        if (dm == null) {
            throw new IllegalArgumentException("Không tìm thấy nhiệm vụ ngày #" + missionId);
        }
        OriginalMissionState st = getOrResetState(player.getId());
        Set<Integer> claimed = parseCsvInts(st.getDailyClaimedIds());
        if (claimed.contains(missionId)) {
            throw new IllegalStateException("Nhiệm vụ ngày này đã nhận thưởng hôm nay.");
        }
        LiveSnapshot snap = snapshot(player, st);
        int prog = evaluateDailyProgress(dm, snap);
        if (prog < dm.progress()) {
            throw new IllegalStateException("Chưa hoàn thành nhiệm vụ (" + prog + "/" + dm.progress() + ").");
        }

        var rolled = dropService.roll(dm.dropId(), new Random());
        var granted = rewardService.grant(player, rolled);
        claimed.add(missionId);
        st.setDailyClaimedIds(joinCsvInts(claimed));
        st.setDailyEnliven(st.getDailyEnliven() + dm.enliven());
        playerRepo.save(player);
        stateRepo.save(st);

        return new MissionClaimResultDto("daily", missionId, st.getDailyEnliven(), granted.items(),
                "Đã nhận thưởng nhiệm vụ ngày: " + dm.name() + " (+" + dm.enliven() + " sôi nổi)");
    }

    @Transactional
    public MissionClaimResultDto claimDailyActive(int chestId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        DailyActiveChest chest = missionCatalog.dailyActiveById(chestId);
        if (chest == null) {
            throw new IllegalArgumentException("Không tìm thấy rương sôi nổi #" + chestId);
        }
        OriginalMissionState st = getOrResetState(player.getId());
        Set<Integer> claimed = parseCsvInts(st.getDailyActiveClaimedIds());
        if (claimed.contains(chestId)) {
            throw new IllegalStateException("Rương sôi nổi mốc " + chest.enliven() + " đã nhận hôm nay.");
        }
        if (st.getDailyEnliven() < chest.enliven()) {
            throw new IllegalStateException("Chưa đủ điểm sôi nổi (" + st.getDailyEnliven() + "/" + chest.enliven() + ").");
        }

        var rolled = dropService.roll(chest.dropId(), new Random());
        var granted = rewardService.grant(player, rolled);
        claimed.add(chestId);
        st.setDailyActiveClaimedIds(joinCsvInts(claimed));
        playerRepo.save(player);
        stateRepo.save(st);
        if (originalActivityService != null) {
            originalActivityService.addWarPassExp(player.getId(), 50);
        }

        // QUY ƯỚC Q9: Rương năng động mốc 100 điểm tặng thêm 30 EXP VIP để người chơi bản offline có thể thăng cấp VIP
        String vipBonus = "";
        if (chest.enliven() >= 100 && welfareRepo != null) {
            WelfareState ws = welfareRepo.findByPlayerId(player.getId()).orElseGet(() -> {
                WelfareState created = new WelfareState();
                created.setPlayerId(player.getId());
                return created;
            });
            ws.setVipExp(ws.getVipExp() + 30L);
            welfareRepo.save(ws);
            vipBonus = " (+30 EXP VIP)";
        }

        return new MissionClaimResultDto("dailyActive", chestId, st.getDailyEnliven(), granted.items(),
                "Đã mở rương sôi nổi mốc " + chest.enliven() + "!" + vipBonus);
    }

    @Transactional
    public MissionClaimResultDto claimAchievement(int achievementId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        Achievement ach = missionCatalog.achievementById(achievementId);
        if (ach == null) {
            throw new IllegalArgumentException("Không tìm thấy thành tựu #" + achievementId);
        }
        OriginalMissionState st = getOrResetState(player.getId());
        Set<Integer> claimed = parseCsvInts(st.getClaimedAchievementIds());
        if (claimed.contains(achievementId)) {
            throw new IllegalStateException("Thành tựu này đã nhận thưởng.");
        }
        LiveSnapshot snap = snapshot(player, st);
        int[] progTarget = evaluateAchievementProgress(ach, snap);
        if (progTarget[0] < progTarget[1]) {
            throw new IllegalStateException("Chưa đạt điều kiện thành tựu (" + progTarget[0] + "/" + progTarget[1] + ").");
        }

        var rolled = dropService.roll(ach.dropId(), new Random());
        var granted = rewardService.grant(player, rolled);
        claimed.add(achievementId);
        st.setClaimedAchievementIds(joinCsvInts(claimed));
        Map<Integer, Integer> lifetime = parseCounters(st.getLifetimeCountersJson());
        lifetime.merge(TYPE_CLAIM_ACHIEVEMENT, 1, Integer::sum);
        st.setLifetimeCountersJson(writeCounters(lifetime));
        playerRepo.save(player);
        stateRepo.save(st);

        return new MissionClaimResultDto("achievement", achievementId, st.getDailyEnliven(), granted.items(),
                "Đã nhận thưởng thành tựu: " + ach.name());
    }

    @Transactional
    public MissionClaimResultDto claimMainTask(int taskId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        MainTask task = missionCatalog.mainTaskById(taskId);
        if (task == null) {
            throw new IllegalArgumentException("Không tìm thấy nhiệm vụ chính tuyến #" + taskId);
        }
        OriginalMissionState st = getOrResetState(player.getId());
        Set<Integer> claimed = parseCsvInts(st.getClaimedMainTaskIds());
        if (claimed.contains(taskId)) {
            throw new IllegalStateException("Nhiệm vụ chính tuyến này đã nhận thưởng.");
        }
        LiveSnapshot snap = snapshot(player, st);
        int[] progTarget = evaluateMainTaskProgress(task, snap);
        if (progTarget[0] < progTarget[1]) {
            throw new IllegalStateException("Chưa hoàn thành nhiệm vụ chính tuyến (" + progTarget[0] + "/" + progTarget[1] + ").");
        }

        var rolled = dropService.roll(task.dropId(), new Random());
        var granted = rewardService.grant(player, rolled);
        claimed.add(taskId);
        st.setClaimedMainTaskIds(joinCsvInts(claimed));
        playerRepo.save(player);
        stateRepo.save(st);

        return new MissionClaimResultDto("mainTask", taskId, st.getDailyEnliven(), granted.items(),
                "Đã nhận thưởng nhiệm vụ chính tuyến: " + task.description());
    }

    private MissionOverviewDto buildOverview(PlayerProfile player, OriginalMissionState st) {
        LiveSnapshot snap = snapshot(player, st);
        Set<Integer> dailyClaimed = parseCsvInts(st.getDailyClaimedIds());
        Set<Integer> activeClaimed = parseCsvInts(st.getDailyActiveClaimedIds());
        Set<Integer> achClaimed = parseCsvInts(st.getClaimedAchievementIds());
        Set<Integer> mainClaimed = parseCsvInts(st.getClaimedMainTaskIds());

        int readyDaily = 0;
        List<MissionItemDto> dailyDtos = new ArrayList<>();
        for (DailyMission dm : missionCatalog.daily()) {
            int prog = evaluateDailyProgress(dm, snap);
            boolean completed = prog >= dm.progress();
            boolean claimed = dailyClaimed.contains(dm.id());
            boolean claimable = completed && !claimed;
            if (claimable) readyDaily++;
            List<RewardPreviewDto> pre = previewDrop(dm.dropId());
            dailyDtos.add(new MissionItemDto(
                    dm.id(), "daily", dm.type(), 0, dm.name(),
                    Math.min(prog, dm.progress()), dm.progress(), dm.enliven(),
                    completed, claimed, claimable, formatRewardSummary(pre), pre
            ));
        }

        List<DailyActiveChestDto> activeDtos = new ArrayList<>();
        int maxEnliven = 100;
        for (DailyActiveChest c : missionCatalog.dailyActive()) {
            maxEnliven = Math.max(maxEnliven, c.enliven());
            boolean unlocked = st.getDailyEnliven() >= c.enliven();
            boolean claimed = activeClaimed.contains(c.id());
            boolean claimable = unlocked && !claimed;
            if (claimable) readyDaily++;
            List<RewardPreviewDto> pre = previewDrop(c.dropId());
            activeDtos.add(new DailyActiveChestDto(
                    c.id(), c.enliven(), unlocked, claimed, claimable, formatRewardSummary(pre), pre
            ));
        }

        // Thành tựu: mỗi group hiển thị mốc đầu tiên chưa nhận (hoặc mốc cuối nếu đã nhận trọn chuỗi)
        int readyAch = 0;
        List<MissionItemDto> achDtos = new ArrayList<>();
        for (List<Achievement> chain : missionCatalog.achievementsByGroup().values()) {
            Achievement pick = null;
            for (Achievement a : chain) {
                if (!achClaimed.contains(a.id())) {
                    pick = a;
                    break;
                }
            }
            if (pick == null) pick = chain.get(chain.size() - 1);
            int[] pt = evaluateAchievementProgress(pick, snap);
            boolean completed = pt[0] >= pt[1];
            boolean claimed = achClaimed.contains(pick.id());
            boolean claimable = completed && !claimed;
            if (claimable) readyAch++;
            List<RewardPreviewDto> pre = previewDrop(pick.dropId());
            achDtos.add(new MissionItemDto(
                    pick.id(), "achievement", pick.type(), pick.group(), pick.name(),
                    Math.min(pt[0], pt[1]), pt[1], 0,
                    completed, claimed, claimable, formatRewardSummary(pre), pre
            ));
        }

        // Nhiệm vụ chính tuyến: hiển thị tối đa 20 nhiệm vụ quanh tiến độ hiện tại
        int readyMain = 0;
        List<MissionItemDto> mainDtos = new ArrayList<>();
        for (MainTask mt : missionCatalog.mainTasks()) {
            int[] pt = evaluateMainTaskProgress(mt, snap);
            boolean completed = pt[0] >= pt[1];
            boolean claimed = mainClaimed.contains(mt.id());
            boolean claimable = completed && !claimed;
            if (claimable) readyMain++;
            if (claimed && mainDtos.size() >= 20) continue;
            List<RewardPreviewDto> pre = previewDrop(mt.dropId());
            mainDtos.add(new MissionItemDto(
                    mt.id(), "mainTask", mt.type(), 0, mt.description(),
                    Math.min(pt[0], pt[1]), pt[1], 0,
                    completed, claimed, claimable, formatRewardSummary(pre), pre
            ));
        }

        return new MissionOverviewDto(
                st.getDailyEnliven(), maxEnliven,
                readyDaily, readyAch, readyMain,
                List.copyOf(dailyDtos), List.copyOf(activeDtos),
                List.copyOf(achDtos), List.copyOf(mainDtos)
        );
    }

    private OriginalMissionState getOrResetState(long playerId) {
        LocalDate today = GameTime.today();
        OriginalMissionState st = stateRepo.findByPlayerId(playerId)
                .orElseGet(() -> stateRepo.save(new OriginalMissionState(playerId)));
        if (!today.equals(st.getDailyResetDate())) {
            st.setDailyResetDate(today);
            st.setDailyEnliven(0);
            st.setDailyCountersJson("{}");
            st.setDailyClaimedIds("");
            st.setDailyActiveClaimedIds("");
            st = stateRepo.save(st);
        }
        return st;
    }

    /** Tiến độ hiện tại {đang có, cần} của các nhiệm vụ dạng TAB_ArtifactOpen, tính như nhiệm vụ chính tuyến. */
    @Transactional
    public List<int[]> taskProgress(PlayerProfile player, List<MainTask> tasks) {
        LiveSnapshot snap = snapshot(player, getOrResetState(player.getId()));
        return tasks.stream().map(t -> evaluateMainTaskProgress(t, snap)).toList();
    }

    private LiveSnapshot snapshot(PlayerProfile p, OriginalMissionState st) {
        Map<Integer, Integer> dailyCounters = parseCounters(st.getDailyCountersJson());
        Map<Integer, Integer> lifetimeCounters = parseCounters(st.getLifetimeCountersJson());
        var campaignOpt = campaignRepo.findByPlayerId(p.getId());
        int campaignLevel = campaignOpt.map(OriginalCampaignState::getLevelId).orElse(0);
        int fastToday = campaignOpt.map(c -> c.getFastFreeUsed() + c.getFastBuyUsed()).orElse(0);
        fastToday = Math.max(fastToday, p.getQuickBattleUsedToday());
        int highestStage = Math.max(campaignLevel, p.getHighestClearedStage());

        List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        List<OriginalEquipmentInstance> equips = equipRepo.findByPlayerIdOrderByIdAsc(p.getId());
        int equippedGearCount = (int) equips.stream()
                .filter(e -> e.getEquippedOriginalHeroInstanceId() != null)
                .count();
        var pveOpt = pveRepo.findByPlayerId(p.getId());
        int legacyTowerFloor = pveOpt.map(pv -> pv.getHighestTowerFloor()).orElse(0);
        int origTowerFloor = originalPveRepo != null
                ? originalPveRepo.findByPlayerId(p.getId()).map(OriginalPveState::getTowerFloor).orElse(0)
                : 0;
        int towerFloor = Math.max(origTowerFloor, legacyTowerFloor);
        int dailyDungeons = pveOpt.map(pv -> pv.getGoldDungeonUsed() + pv.getExpDungeonUsed()
                + pv.getStoneDungeonUsed() + pv.getShardDungeonUsed()).orElse(0);
        int legacyArenaRating = arenaRepo.findByPlayerId(p.getId()).map(a -> a.getRating()).orElse(1000);
        int legacyArenaBattles = arenaRepo.findByPlayerId(p.getId()).map(a -> a.getSeasonBattles()).orElse(0);
        var origArenaOpt = originalArenaRepo != null ? originalArenaRepo.findByPlayerId(p.getId()) : java.util.Optional.<com.academy.arena.domain.entity.OriginalArenaState>empty();
        int origArenaRating = origArenaOpt.map(a -> Math.max(a.getScore(), a.getPeakScore())).orElse(1000);
        int origArenaBattles = origArenaOpt.map(com.academy.arena.domain.entity.OriginalArenaState::getSeasonBattleCount).orElse(0);
        int arenaRating = Math.max(legacyArenaRating, origArenaRating);
        int arenaBattles = Math.max(legacyArenaBattles, origArenaBattles);
        boolean inGuild = guildMemberRepo.findByPlayerId(p.getId()).isPresent();
        int shopRefreshes = shopDailyRepo.findByPlayerId(p.getId()).map(s -> s.getRefreshesUsedToday()).orElse(0);
        int deployedHeroes = formationSlotRepo != null
                ? (int) formationSlotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId()).stream()
                        .filter(sl -> sl.getOriginalHeroInstanceId() != null || sl.getHeroInstanceId() != null)
                        .count()
                : 0;
        int friendCount = friendshipRepo != null
                ? (int) friendshipRepo.countByPlayerIdAndStatus(p.getId(), "ACCEPTED")
                : 0;
        int legacyArtifacts = artifactRepo != null
                ? (int) artifactRepo.countByPlayerId(p.getId())
                : 0;
        int origUnlockedArtifacts = 0;
        boolean hasEquippedArtifact = false;
        if (originalArtifactRepo != null) {
            var artOpt = originalArtifactRepo.findByPlayerId(p.getId());
            if (artOpt.isPresent()) {
                var artSt = artOpt.get();
                hasEquippedArtifact = artSt.getEquippedArtifactId() > 0;
                if (artSt.getArtifactsJson() != null && !artSt.getArtifactsJson().isBlank()) {
                    try {
                        var tree = mapper.readTree(artSt.getArtifactsJson());
                        if (tree.isObject()) {
                            var it = tree.elements();
                            while (it.hasNext()) {
                                if (it.next().path("unlocked").asBoolean(false)) origUnlockedArtifacts++;
                            }
                        }
                    } catch (Exception ignored) { /* giữ mặc định */ }
                }
            }
        }
        int unlockedArtifacts = Math.max(legacyArtifacts, origUnlockedArtifacts);
        int welfareLoginDays = welfareRepo != null
                ? Math.max(1, welfareRepo.findByPlayerId(p.getId()).map(WelfareState::getLoginDaysClaimed).orElse(1))
                : 1;
        int actLoginDays = originalActivityRepo != null
                ? originalActivityRepo.findByPlayerId(p.getId())
                        .map(com.academy.arena.domain.entity.OriginalActivityState::getEightDaysStartDate)
                        .map(d -> (int) Math.max(1L, java.time.temporal.ChronoUnit.DAYS.between(d, GameTime.today()) + 1L))
                        .orElse(1)
                : 1;
        int loginDays = Math.max(welfareLoginDays, actLoginDays);
        long teamPower = 0L;
        CombatTeamBuilderService tb = teamBuilderProvider != null ? teamBuilderProvider.getIfAvailable() : null;
        if (tb != null) {
            try {
                teamPower = tb.buildActiveFormationTeam(p).totalPower();
            } catch (Exception ignored) {
                teamPower = 0L;
            }
        }

        return new LiveSnapshot(
                p, dailyCounters, lifetimeCounters, highestStage, fastToday,
                heroes, equips, equippedGearCount, towerFloor, dailyDungeons,
                arenaRating, arenaBattles, inGuild, shopRefreshes,
                deployedHeroes, friendCount, unlockedArtifacts, hasEquippedArtifact, loginDays, teamPower
        );
    }

    private int lifetimeCount(LiveSnapshot s, int type) {
        return Math.max(s.lifetimeCounters.getOrDefault(type, 0), s.dailyCounters.getOrDefault(type, 0));
    }

    private int evaluateDailyProgress(DailyMission dm, LiveSnapshot s) {
        int recorded = s.dailyCounters.getOrDefault(dm.type(), 0);
        return switch (dm.type()) {
            case TYPE_LOGIN -> 1; // Đăng nhập hằng ngày luôn hoàn thành
            case TYPE_FAST_FIGHT -> Math.max(recorded, s.fastToday);
            case TYPE_DAILY_INSTANCE -> Math.max(recorded, s.dailyDungeons);
            case TYPE_SHOP_REFRESH -> Math.max(recorded, s.shopRefreshes);
            default -> recorded;
        };
    }

    private int[] evaluateAchievementProgress(Achievement a, LiveSnapshot s) {
        int p0 = a.params().isEmpty() ? 0 : a.params().get(0);
        return switch (a.type()) {
            case 13 -> new int[]{s.player.getPlayerLevel(), Math.max(1, p0)}; // Cấp người chơi
            case 14 -> { // Có N anh hùng đạt Lv p0
                int cnt = (int) s.heroes.stream().filter(h -> h.getLevel() >= p0).count();
                yield new int[]{cnt, a.progress()};
            }
            case 17 -> { // Sở hữu N trang bị phẩm >= p0
                int cnt = (int) s.equips.stream().filter(e -> {
                    var def = equipmentCatalog.get(e.getConfigId());
                    return def != null && def.quality() >= p0;
                }).count();
                yield new int[]{cnt, a.progress()};
            }
            case 18 -> { // Sở hữu N anh hùng >= p0 sao
                int cnt = (int) s.heroes.stream().filter(h -> h.getStars() >= p0).count();
                yield new int[]{cnt, a.progress()};
            }
            case 19 -> new int[]{s.arenaRating, a.progress()}; // Điểm đấu trường (gồm OriginalArenaState)
            case TYPE_ARENA_BEST_RANK -> { // Xếp hạng đấu trường đạt Top N (rank nhỏ nhất > 0 <= N)
                int bestRank = lifetimeCount(s, TYPE_ARENA_BEST_RANK);
                boolean reached = bestRank > 0 && bestRank <= a.progress();
                yield new int[]{reached ? a.progress() : 0, a.progress()};
            }
            case 27 -> new int[]{(int) Math.min(Integer.MAX_VALUE, Math.max(0L, s.teamPower)), Math.max(1, p0 > 0 ? p0 : a.progress())}; // Tổng lực chiến
            case 46 -> new int[]{s.towerFloor, a.progress()}; // Tầng tháp vô tận
            case 59 -> new int[]{s.inGuild ? 1 : 0, 1}; // Gia nhập Guild
            case 61 -> { // Cấp tháp Cộng Hưởng (min top 6 hero levels)
                int resLv = s.heroes.stream()
                        .mapToInt(h -> Math.max(1, h.getLevel()))
                        .boxed()
                        .sorted((x, y) -> Integer.compare(y, x))
                        .limit(6)
                        .mapToInt(Integer::intValue)
                        .min()
                        .orElse(0);
                yield new int[]{resLv, a.progress()};
            }
            case 68 -> new int[]{s.highestStage, Math.max(1, p0 > 0 ? p0 : a.progress())}; // Vượt ải chính tuyến
            case 74 -> { // Đạt anh hùng N sao cao nhất
                int maxStar = s.heroes.stream().mapToInt(OriginalHeroInstance::getStars).max().orElse(0);
                yield new int[]{maxStar, a.progress()};
            }
            case TYPE_FRIEND_GIFT -> new int[]{Math.max(lifetimeCount(s, TYPE_FRIEND_GIFT), s.player.getFriendGiftClaims()), a.progress()};
            case TYPE_SUMMON -> new int[]{Math.max(lifetimeCount(s, TYPE_SUMMON), s.player.getOriginalNormalPulls() + s.player.getOriginalPremiumPulls()), a.progress()};
            default -> new int[]{lifetimeCount(s, a.type()), a.progress()};
        };
    }

    private boolean hasDispatchedRisks(Long playerId) {
        return originalRisksRepo != null && originalRisksRepo.findByPlayerId(playerId)
                .map(st -> st.getMissionsJson())
                .filter(json -> json.contains(OriginalRisksService.STATUS_IN_PROGRESS)
                        || json.contains(OriginalRisksService.STATUS_COMPLETED))
                .isPresent();
    }

    private int[] evaluateMainTaskProgress(MainTask mt, LiveSnapshot s) {
        int p0 = mt.params().isEmpty() ? 0 : mt.params().get(0);
        return switch (mt.type()) {
            case 68 -> new int[]{s.highestStage, Math.max(1, p0 > 0 ? p0 : mt.progress())};
            case 13 -> new int[]{s.player.getPlayerLevel(), Math.max(1, p0 > 0 ? p0 : mt.progress())};
            case 14 -> {
                int cnt = (int) s.heroes.stream().filter(h -> h.getLevel() >= Math.max(1, p0)).count();
                yield new int[]{cnt, mt.progress()};
            }
            case TYPE_SUMMON -> new int[]{Math.max(lifetimeCount(s, TYPE_SUMMON), s.player.getOriginalNormalPulls() + s.player.getOriginalPremiumPulls()), mt.progress()};
            case TYPE_PREMIUM_SUMMON -> new int[]{Math.max(lifetimeCount(s, TYPE_PREMIUM_SUMMON), s.player.getOriginalPremiumPulls()), mt.progress()};
            case TYPE_ARENA_BATTLE -> new int[]{Math.max(lifetimeCount(s, TYPE_ARENA_BATTLE), s.arenaBattles), mt.progress()};
            case TYPE_FAST_FIGHT -> new int[]{Math.max(lifetimeCount(s, TYPE_FAST_FIGHT), s.fastToday), mt.progress()};
            case TYPE_TOWER -> new int[]{Math.max(lifetimeCount(s, TYPE_TOWER), s.towerFloor > 0 ? 1 : 0), mt.progress()};
            case 18 -> {
                int minStar = Math.max(1, p0);
                int cnt = (int) s.heroes.stream().filter(h -> h.getStars() >= minStar).count();
                yield new int[]{cnt, mt.progress()};
            }
            case 27 -> new int[]{(int) Math.min(Integer.MAX_VALUE, Math.max(0L, s.teamPower)), Math.max(1, p0 > 0 ? p0 : mt.progress())};
            case 46 -> new int[]{s.towerFloor, mt.progress()};
            case 59, 95 -> new int[]{s.inGuild ? 1 : 0, 1};
            case TYPE_ARTIFACT_UNLOCK -> new int[]{Math.max(lifetimeCount(s, TYPE_ARTIFACT_UNLOCK), s.unlockedArtifacts), mt.progress()};
            case TYPE_ARTIFACT_EQUIP -> new int[]{Math.max(lifetimeCount(s, TYPE_ARTIFACT_EQUIP), s.hasEquippedArtifact ? 1 : 0), mt.progress()};
            case TYPE_ADD_FRIEND -> new int[]{Math.max(lifetimeCount(s, TYPE_ADD_FRIEND), s.friendCount), mt.progress()};
            case 81 -> new int[]{s.loginDays, mt.progress()};
            // TAB_GuideTask 5110 → 5111: bấm Phái đi xong là đóng UIRisks về nhận thưởng, tức tính ngay lúc nhận nhiệm vụ
            case TYPE_RISKS -> new int[]{Math.max(lifetimeCount(s, TYPE_RISKS), hasDispatchedRisks(s.player.getId()) ? 1 : 0), mt.progress()};
            case TYPE_GOLD_INSTANCE -> new int[]{lifetimeCount(s, p0 == 2 ? TYPE_EXP_INSTANCE : TYPE_GOLD_INSTANCE), mt.progress()};
            case 83 -> new int[]{s.equippedGearCount, mt.progress()};
            case 89 -> new int[]{s.deployedHeroes, mt.progress()};
            case TYPE_WAR_PASS_CLAIM -> new int[]{Math.max(lifetimeCount(s, TYPE_WAR_PASS_CLAIM), s.highestStage >= 1 ? 1 : 0), mt.progress()};
            default -> new int[]{lifetimeCount(s, mt.type()), mt.progress()};
        };
    }

    private List<RewardPreviewDto> previewDrop(int dropId) {
        if (dropId <= 0) return List.of();
        List<OriginalDropCatalog.DropRow> rows = dropCatalog.get(dropId);
        if (rows.isEmpty()) return List.of();
        List<RewardPreviewDto> out = new ArrayList<>();
        for (OriginalDropCatalog.DropRow e : rows) {
            OriginalItemCatalog.Item it = itemCatalog.get(e.itemId());
            String name = it != null ? it.name() : ("#" + e.itemId());
            int q = it != null ? it.quality() : 1;
            long icon = it != null ? it.icon() : e.itemId();
            out.add(new RewardPreviewDto(e.itemId(), name, q, icon, Math.max(1, e.min())));
            if (out.size() >= 4) break;
        }
        return List.copyOf(out);
    }

    private static String formatRewardSummary(List<RewardPreviewDto> list) {
        if (list.isEmpty()) return "Quà nhiệm vụ";
        return list.stream()
                .map(r -> r.name() + " ×" + r.count())
                .collect(Collectors.joining(" • "));
    }

    private Map<Integer, Integer> parseCounters(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try {
            return mapper.readValue(json, new TypeReference<Map<Integer, Integer>>() { });
        } catch (Exception ex) {
            return new HashMap<>();
        }
    }

    private String writeCounters(Map<Integer, Integer> map) {
        try {
            return mapper.writeValueAsString(map);
        } catch (Exception ex) {
            return "{}";
        }
    }

    private static Set<Integer> parseCsvInts(String csv) {
        if (csv == null || csv.isBlank()) return new LinkedHashSet<>();
        return Arrays.stream(csv.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .map(Integer::parseInt)
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    private static String joinCsvInts(Set<Integer> ids) {
        return ids.stream().map(String::valueOf).collect(Collectors.joining(","));
    }

    private record LiveSnapshot(
            PlayerProfile player,
            Map<Integer, Integer> dailyCounters,
            Map<Integer, Integer> lifetimeCounters,
            int highestStage,
            int fastToday,
            List<OriginalHeroInstance> heroes,
            List<OriginalEquipmentInstance> equips,
            int equippedGearCount,
            int towerFloor,
            int dailyDungeons,
            int arenaRating,
            int arenaBattles,
            boolean inGuild,
            int shopRefreshes,
            int deployedHeroes,
            int friendCount,
            int unlockedArtifacts,
            boolean hasEquippedArtifact,
            int loginDays,
            long teamPower
    ) { }
}
