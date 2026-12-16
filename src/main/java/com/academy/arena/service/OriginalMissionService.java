package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalDropCatalog;
import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.Achievement;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.DailyActiveChest;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.DailyMission;
import com.academy.arena.domain.catalog.OriginalMissionCatalog.MainTask;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalMissionState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalMissionDtos.DailyActiveChestDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionClaimResultDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionItemDto;
import com.academy.arena.dto.OriginalMissionDtos.MissionOverviewDto;
import com.academy.arena.dto.OriginalMissionDtos.RewardPreviewDto;
import com.academy.arena.repository.ArenaProfileRepository;
import com.academy.arena.repository.GuildMemberRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalEquipmentInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.PveProgressRepository;
import com.academy.arena.repository.ShopDailyStateRepository;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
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

    @Transactional
    public MissionOverviewDto getOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalMissionState st = getOrResetState(player.getId());
        return buildOverview(player, st);
    }

    @Transactional
    public void recordDailyProgress(long playerId, int missionType, int delta) {
        if (delta <= 0) return;
        OriginalMissionState st = getOrResetState(playerId);
        Map<Integer, Integer> counters = parseCounters(st.getDailyCountersJson());
        counters.merge(missionType, delta, Integer::sum);
        st.setDailyCountersJson(writeCounters(counters));
        stateRepo.save(st);
    }

    @Transactional
    public MissionClaimResultDto claimDaily(int missionId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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

        return new MissionClaimResultDto("dailyActive", chestId, st.getDailyEnliven(), granted.items(),
                "Đã mở rương sôi nổi mốc " + chest.enliven() + "!");
    }

    @Transactional
    public MissionClaimResultDto claimAchievement(int achievementId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        playerRepo.save(player);
        stateRepo.save(st);

        return new MissionClaimResultDto("achievement", achievementId, st.getDailyEnliven(), granted.items(),
                "Đã nhận thưởng thành tựu: " + ach.name());
    }

    @Transactional
    public MissionClaimResultDto claimMainTask(int taskId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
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
        LocalDate today = LocalDate.now();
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

    private LiveSnapshot snapshot(PlayerProfile p, OriginalMissionState st) {
        Map<Integer, Integer> dailyCounters = parseCounters(st.getDailyCountersJson());
        int campaignLevel = campaignRepo.findByPlayerId(p.getId()).map(OriginalCampaignState::getLevelId).orElse(0);
        int fastToday = campaignRepo.findByPlayerId(p.getId())
                .map(c -> c.getFastFreeUsed() + c.getFastBuyUsed()).orElse(0);
        fastToday = Math.max(fastToday, p.getQuickBattleUsedToday());
        int highestStage = Math.max(campaignLevel, p.getHighestClearedStage());

        List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
        List<OriginalEquipmentInstance> equips = equipRepo.findByPlayerIdOrderByIdAsc(p.getId());
        var pveOpt = pveRepo.findByPlayerId(p.getId());
        int towerFloor = pveOpt.map(pv -> pv.getHighestTowerFloor()).orElse(0);
        int dailyDungeons = pveOpt.map(pv -> pv.getGoldDungeonUsed() + pv.getExpDungeonUsed()
                + pv.getStoneDungeonUsed() + pv.getShardDungeonUsed()).orElse(0);
        int arenaRating = arenaRepo.findByPlayerId(p.getId()).map(a -> a.getRating()).orElse(1000);
        int arenaBattles = arenaRepo.findByPlayerId(p.getId()).map(a -> a.getSeasonBattles()).orElse(0);
        boolean inGuild = guildMemberRepo.findByPlayerId(p.getId()).isPresent();
        int shopRefreshes = shopDailyRepo.findByPlayerId(p.getId()).map(s -> s.getRefreshesUsedToday()).orElse(0);

        return new LiveSnapshot(
                p, dailyCounters, highestStage, fastToday,
                heroes, equips, towerFloor, dailyDungeons, arenaRating, arenaBattles, inGuild, shopRefreshes
        );
    }

    private int evaluateDailyProgress(DailyMission dm, LiveSnapshot s) {
        int recorded = s.dailyCounters.getOrDefault(dm.type(), 0);
        return switch (dm.type()) {
            case 1 -> 1; // Đăng nhập hằng ngày luôn hoàn thành
            case 2 -> Math.max(recorded, s.player.getOriginalNormalPulls() + s.player.getOriginalPremiumPulls());
            case 3 -> Math.max(recorded, s.arenaBattles);
            case 4 -> Math.max(recorded, s.fastToday);
            case 5 -> Math.max(recorded, s.towerFloor);
            case 7 -> Math.max(recorded, s.inGuild ? 1 : 0);
            case 10 -> Math.max(recorded, s.dailyDungeons);
            case 12 -> Math.max(recorded, s.player.getFriendGiftClaims());
            case 21 -> Math.max(recorded, s.equips.size());
            case 58 -> Math.max(recorded, s.shopRefreshes);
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
            case 19 -> new int[]{s.arenaRating, a.progress()}; // Điểm đấu trường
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
            case 12 -> new int[]{s.player.getFriendGiftClaims(), a.progress()};
            case 2 -> new int[]{s.player.getOriginalNormalPulls() + s.player.getOriginalPremiumPulls(), a.progress()};
            default -> new int[]{s.dailyCounters.getOrDefault(a.type(), 0), a.progress()};
        };
    }

    private int[] evaluateMainTaskProgress(MainTask mt, LiveSnapshot s) {
        int p0 = mt.params().isEmpty() ? 0 : mt.params().get(0);
        return switch (mt.type()) {
            case 68 -> new int[]{s.highestStage, Math.max(1, p0 > 0 ? p0 : mt.progress())};
            case 13 -> new int[]{s.player.getPlayerLevel(), Math.max(1, p0 > 0 ? p0 : mt.progress())};
            case 14 -> {
                int maxLv = s.heroes.stream().mapToInt(OriginalHeroInstance::getLevel).max().orElse(0);
                yield new int[]{maxLv, Math.max(1, p0 > 0 ? p0 : mt.progress())};
            }
            case 2 -> new int[]{s.player.getOriginalNormalPulls() + s.player.getOriginalPremiumPulls(), mt.progress()};
            case 4 -> new int[]{s.fastToday, mt.progress()};
            case 18 -> new int[]{s.heroes.size(), mt.progress()};
            case 46 -> new int[]{s.towerFloor, mt.progress()};
            case 59 -> new int[]{s.inGuild ? 1 : 0, 1};
            case 93 -> new int[]{s.highestStage >= 1 ? 1 : 0, 1};
            default -> new int[]{s.dailyCounters.getOrDefault(mt.type(), 0), mt.progress()};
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
            int highestStage,
            int fastToday,
            List<OriginalHeroInstance> heroes,
            List<OriginalEquipmentInstance> equips,
            int towerFloor,
            int dailyDungeons,
            int arenaRating,
            int arenaBattles,
            boolean inGuild,
            int shopRefreshes
    ) { }
}
