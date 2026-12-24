package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalActivityCatalog;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.EightDayDef;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.HunterMissionDef;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.HunterTierDef;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.ItemEntry;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.WarPassConfig;
import com.academy.arena.domain.catalog.OriginalActivityCatalog.WarPassTierDef;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalActivityState;
import com.academy.arena.domain.entity.OriginalArtifactState;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalMissionState;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalActivityDtos.*;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.FriendshipRepository;
import com.academy.arena.repository.OriginalActivityStateRepository;
import com.academy.arena.repository.OriginalArtifactStateRepository;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalMissionStateRepository;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * Service Hoạt Động & Huy Hiệu Thợ Săn gốc (C13 + C11):
 * - Huy Hiệu Thợ Săn: TAB_MainQuest (32 cấp) + TAB_MainQuestAdv (125 nhiệm vụ) + Drop 29201..29209
 * - Quà Đăng Nhập 8 Ngày: TAB_ActivityEightdays (Ngày 2 Asuna 5★, Ngày 8 Rem 5★)
 * - Chiến Lệnh gốc: UIActivityFund (30 bậc Thường + Cao Cấp, mở bằng Kim Cương)
 */
@Service
public class OriginalActivityService {

    public static final int FUND_ELITE_GEM_COST = 980;

    private record FundMilestoneSpec(int index, int target, List<ItemEntry> freeRewards, List<ItemEntry> eliteRewards) { }

    private record FundTrackSpec(String code, String name, String metricLabel, int eliteUnlockGemCost,
                                 List<FundMilestoneSpec> milestones) { }

    public static class StoredFundTrack {
        public boolean eliteUnlocked = false;
        public List<Integer> freeClaimed = new ArrayList<>();
        public List<Integer> eliteClaimed = new ArrayList<>();
    }

    private static final List<FundTrackSpec> FUND_TRACKS = List.of(
            new FundTrackSpec("CAMPAIGN", "Chiến Lệnh Chính Tuyến", "Ải chính", FUND_ELITE_GEM_COST, List.of(
                    new FundMilestoneSpec(1, 10, List.of(new ItemEntry(8002, 100)), List.of(new ItemEntry(8002, 300), new ItemEntry(1003, 1))),
                    new FundMilestoneSpec(2, 25, List.of(new ItemEntry(8002, 120)), List.of(new ItemEntry(8002, 360), new ItemEntry(1001, 200))),
                    new FundMilestoneSpec(3, 50, List.of(new ItemEntry(8002, 150)), List.of(new ItemEntry(8002, 420), new ItemEntry(1003, 2))),
                    new FundMilestoneSpec(4, 80, List.of(new ItemEntry(8002, 180)), List.of(new ItemEntry(8002, 500), new ItemEntry(1600056, 15))),
                    new FundMilestoneSpec(5, 110, List.of(new ItemEntry(8002, 200)), List.of(new ItemEntry(8002, 580), new ItemEntry(1008, 1))),
                    new FundMilestoneSpec(6, 140, List.of(new ItemEntry(8002, 220)), List.of(new ItemEntry(8002, 650), new ItemEntry(1003, 3))),
                    new FundMilestoneSpec(7, 180, List.of(new ItemEntry(8002, 250)), List.of(new ItemEntry(8002, 750), new ItemEntry(1600056, 25))),
                    new FundMilestoneSpec(8, 220, List.of(new ItemEntry(8002, 280)), List.of(new ItemEntry(8002, 850), new ItemEntry(1008, 2))),
                    new FundMilestoneSpec(9, 260, List.of(new ItemEntry(8002, 320)), List.of(new ItemEntry(8002, 950), new ItemEntry(1003, 5))),
                    new FundMilestoneSpec(10, 300, List.of(new ItemEntry(8002, 400)), List.of(new ItemEntry(8002, 1200), new ItemEntry(1600056, 50)))
            )),
            new FundTrackSpec("TOWER", "Chiến Lệnh Leo Tháp", "Tầng Tháp", FUND_ELITE_GEM_COST, List.of(
                    new FundMilestoneSpec(1, 15, List.of(new ItemEntry(1001, 150)), List.of(new ItemEntry(8002, 280), new ItemEntry(1001, 400))),
                    new FundMilestoneSpec(2, 35, List.of(new ItemEntry(1001, 200)), List.of(new ItemEntry(8002, 350), new ItemEntry(1003, 1))),
                    new FundMilestoneSpec(3, 60, List.of(new ItemEntry(1001, 250)), List.of(new ItemEntry(8002, 420), new ItemEntry(1600056, 15))),
                    new FundMilestoneSpec(4, 90, List.of(new ItemEntry(1001, 300)), List.of(new ItemEntry(8002, 500), new ItemEntry(1003, 2))),
                    new FundMilestoneSpec(5, 120, List.of(new ItemEntry(1001, 350)), List.of(new ItemEntry(8002, 580), new ItemEntry(1008, 1))),
                    new FundMilestoneSpec(6, 150, List.of(new ItemEntry(1001, 400)), List.of(new ItemEntry(8002, 660), new ItemEntry(1600056, 25))),
                    new FundMilestoneSpec(7, 190, List.of(new ItemEntry(1001, 450)), List.of(new ItemEntry(8002, 760), new ItemEntry(1003, 3))),
                    new FundMilestoneSpec(8, 230, List.of(new ItemEntry(1001, 500)), List.of(new ItemEntry(8002, 860), new ItemEntry(1008, 2))),
                    new FundMilestoneSpec(9, 270, List.of(new ItemEntry(1001, 600)), List.of(new ItemEntry(8002, 980), new ItemEntry(1003, 5))),
                    new FundMilestoneSpec(10, 300, List.of(new ItemEntry(1001, 800)), List.of(new ItemEntry(8002, 1200), new ItemEntry(1600056, 50)))
            )),
            new FundTrackSpec("HADES", "Lệnh Bài Hades", "Tầng Hades", FUND_ELITE_GEM_COST, List.of(
                    new FundMilestoneSpec(1, 1, List.of(new ItemEntry(8002, 120)), List.of(new ItemEntry(8002, 320), new ItemEntry(8028, 80))),
                    new FundMilestoneSpec(2, 2, List.of(new ItemEntry(8002, 140)), List.of(new ItemEntry(8002, 380), new ItemEntry(1003, 1))),
                    new FundMilestoneSpec(3, 3, List.of(new ItemEntry(8002, 160)), List.of(new ItemEntry(8002, 450), new ItemEntry(8028, 120))),
                    new FundMilestoneSpec(4, 4, List.of(new ItemEntry(8002, 180)), List.of(new ItemEntry(8002, 520), new ItemEntry(1600056, 15))),
                    new FundMilestoneSpec(5, 5, List.of(new ItemEntry(8002, 200)), List.of(new ItemEntry(8002, 600), new ItemEntry(1008, 1))),
                    new FundMilestoneSpec(6, 6, List.of(new ItemEntry(8002, 240)), List.of(new ItemEntry(8002, 700), new ItemEntry(1003, 3))),
                    new FundMilestoneSpec(7, 7, List.of(new ItemEntry(8002, 280)), List.of(new ItemEntry(8002, 800), new ItemEntry(8028, 200))),
                    new FundMilestoneSpec(8, 8, List.of(new ItemEntry(8002, 320)), List.of(new ItemEntry(8002, 900), new ItemEntry(1600056, 25))),
                    new FundMilestoneSpec(9, 9, List.of(new ItemEntry(8002, 360)), List.of(new ItemEntry(8002, 1050), new ItemEntry(1008, 2))),
                    new FundMilestoneSpec(10, 10, List.of(new ItemEntry(8002, 500)), List.of(new ItemEntry(8002, 1500), new ItemEntry(1600056, 50)))
            ))
    );

    private final OriginalActivityCatalog catalog;
    private final OriginalActivityStateRepository stateRepo;
    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroInstanceRepository heroRepo;
    private final FormationSlotRepository formationRepo;
    private final OriginalCampaignStateRepository campaignRepo;
    private final OriginalPveStateRepository pveRepo;
    private final OriginalMissionStateRepository missionRepo;
    private final OriginalArtifactStateRepository artifactRepo;
    private final FriendshipRepository friendshipRepo;
    private final ObjectMapper mapper;
    private final Random rng = new SecureRandom();
    private OriginalMissionService missionService;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setMissionService(@org.springframework.context.annotation.Lazy OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    public OriginalActivityService(
            OriginalActivityCatalog catalog,
            OriginalActivityStateRepository stateRepo,
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            OriginalItemCatalog itemCatalog,
            OriginalHeroCatalog heroCatalog,
            OriginalHeroInstanceRepository heroRepo,
            FormationSlotRepository formationRepo,
            OriginalCampaignStateRepository campaignRepo,
            OriginalPveStateRepository pveRepo,
            OriginalMissionStateRepository missionRepo,
            OriginalArtifactStateRepository artifactRepo,
            FriendshipRepository friendshipRepo,
            ObjectMapper mapper
    ) {
        this.catalog = catalog;
        this.stateRepo = stateRepo;
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.itemCatalog = itemCatalog;
        this.heroCatalog = heroCatalog;
        this.heroRepo = heroRepo;
        this.formationRepo = formationRepo;
        this.campaignRepo = campaignRepo;
        this.pveRepo = pveRepo;
        this.missionRepo = missionRepo;
        this.artifactRepo = artifactRepo;
        this.friendshipRepo = friendshipRepo;
        this.mapper = mapper;
    }

    @Transactional
    public OriginalActivityOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        return buildOverview(me, st);
    }

    @Transactional
    public ActivityActionResultDto claimHunterMission(int missionId) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());

        HunterTierDef tier = catalog.hunterTier(st.getHunterLevel());
        if (tier == null || !tier.missionIds().contains(missionId)) {
            throw new IllegalArgumentException("Nhiệm vụ #" + missionId + " không thuộc bậc Huy Hiệu Thợ Săn hiện tại.");
        }
        HunterMissionDef mission = catalog.hunterMission(missionId);
        if (mission == null) {
            throw new IllegalArgumentException("Không tìm thấy nhiệm vụ Thợ Săn #" + missionId);
        }

        Set<Integer> claimed = parseIntSet(st.getClaimedHunterMissionsJson());
        if (claimed.contains(missionId)) {
            throw new IllegalStateException("Bạn đã nhận thưởng nhiệm vụ này rồi.");
        }

        ProgressSnapshot snap = captureProgress(me.getId());
        int progress = computeMissionProgress(mission, snap);
        if (progress < mission.target()) {
            throw new IllegalStateException("Chưa hoàn thành nhiệm vụ (" + progress + "/" + mission.target() + ").");
        }

        claimed.add(missionId);
        st.setClaimedHunterMissionsJson(writeIntSet(claimed));
        st.setWarPassExp(st.getWarPassExp() + 50);

        List<ItemStack> stacks = dropService.roll(mission.dropId(), rng);
        if (stacks.isEmpty()) stacks = dropService.preview(mission.dropId());
        GrantResult grant = rewardService.grant(me, stacks);

        playerRepo.save(me);
        stateRepo.save(st);

        return new ActivityActionResultDto(
                "Đã nhận thưởng nhiệm vụ Thợ Săn (+50 EXP Chiến Lệnh)!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto levelUpHunter() {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());

        int maxLv = catalog.maxHunterLevel();
        if (st.getHunterLevel() >= maxLv) {
            throw new IllegalStateException("Bạn đã tốt nghiệp Huy Hiệu Thợ Săn cấp tối đa.");
        }
        HunterTierDef tier = catalog.hunterTier(st.getHunterLevel());
        if (tier == null) {
            throw new IllegalStateException("Không tìm thấy dữ liệu bậc Huy Hiệu #" + st.getHunterLevel());
        }

        Set<Integer> claimed = parseIntSet(st.getClaimedHunterMissionsJson());
        for (int mid : tier.missionIds()) {
            if (!claimed.contains(mid)) {
                throw new IllegalStateException("Cần hoàn thành và nhận thưởng toàn bộ nhiệm vụ của bậc hiện tại trước khi tăng cấp.");
            }
        }

        List<ItemStack> lvRewards = new ArrayList<>();
        if (tier.rewardItemId() > 0 && tier.rewardCount() > 0) {
            lvRewards.add(new ItemStack(tier.rewardItemId(), tier.rewardCount()));
        }
        GrantResult grant = lvRewards.isEmpty()
                ? new GrantResult(List.of(), 0, 0)
                : rewardService.grant(me, lvRewards);

        st.setHunterLevel(Math.min(maxLv, st.getHunterLevel() + 1));
        st.setWarPassExp(st.getWarPassExp() + 100);

        playerRepo.save(me);
        stateRepo.save(st);

        HunterTierDef nextTier = catalog.hunterTier(st.getHunterLevel());
        String nextTitle = nextTier != null ? nextTier.title() : ("Cấp " + st.getHunterLevel());
        return new ActivityActionResultDto(
                "Thăng cấp Huy Hiệu Thợ Săn lên [" + nextTitle + "] (+100 EXP Chiến Lệnh)!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto claimEightDay(int day) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());

        EightDayDef def = catalog.eightDay(day);
        if (def == null) {
            throw new IllegalArgumentException("Mốc Quà 8 Ngày không hợp lệ: " + day);
        }
        int daysUnlocked = computeDaysUnlocked(st);
        if (day > daysUnlocked) {
            throw new IllegalStateException("Cần đăng nhập ngày " + day + " để mở khóa quà này (hiện ngày " + daysUnlocked + ").");
        }
        Set<Integer> claimed = parseIntSet(st.getClaimedEightDaysJson());
        if (claimed.contains(day)) {
            throw new IllegalStateException("Bạn đã nhận Quà Ngày " + day + " rồi.");
        }

        claimed.add(day);
        st.setClaimedEightDaysJson(writeIntSet(claimed));
        st.setWarPassExp(st.getWarPassExp() + 100);

        List<ItemStack> stacks = toItemStacks(def.rewards());
        GrantResult grant = stacks.isEmpty()
                ? new GrantResult(List.of(), 0, 0)
                : rewardService.grant(me, stacks);

        String grantedHeroName = null;
        if (def.heroId() > 0) {
            OriginalHeroInstance inst = new OriginalHeroInstance();
            inst.setPlayerId(me.getId());
            inst.setOriginalHeroId(def.heroId());
            inst.setLevel(1);
            inst.setStars(5);
            inst.setBreakthrough(0);
            heroRepo.save(inst);
            grantedHeroName = resolveHeroName(def.heroId());
        }

        playerRepo.save(me);
        stateRepo.save(st);

        String msg = grantedHeroName != null
                ? "Đã nhận Quà Ngày " + day + " — nhận tướng 5★ [" + grantedHeroName + "]!"
                : "Đã nhận Quà Ngày " + day + " thành công!";
        return new ActivityActionResultDto(msg, toGrantedRewardDtos(grant.items()), grantedHeroName, buildOverview(me, st));
    }

    @Transactional
    public ActivityActionResultDto unlockWarPassElite() {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        if (st.isWarPassEliteUnlocked()) {
            throw new IllegalStateException("Chiến Lệnh Cao Cấp đã được kích hoạt rồi.");
        }
        int cost = catalog.warPass().eliteUnlockGemCost();
        if (me.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương để mở Chiến Lệnh Cao Cấp (cần " + cost + " KC).");
        }
        me.setGems(me.getGems() - cost);
        st.setWarPassEliteUnlocked(true);
        // Kích hoạt Chiến Lệnh Cao Cấp tặng kèm +200 EXP (+2 bậc)
        st.setWarPassExp(st.getWarPassExp() + 200);

        playerRepo.save(me);
        stateRepo.save(st);

        return new ActivityActionResultDto(
                "Đã kích hoạt Chiến Lệnh Cao Cấp (+200 EXP Chiến Lệnh)!",
                List.of(),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto buyWarPassLevel() {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        WarPassConfig cfg = catalog.warPass();
        int maxExp = cfg.tiers().size() * cfg.expPerLevel();
        if (st.getWarPassExp() >= maxExp) {
            throw new IllegalStateException("Chiến Lệnh đã đạt bậc tối đa.");
        }
        int cost = cfg.buyLevelGemCost();
        if (me.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương để mua bậc Chiến Lệnh (cần " + cost + " KC).");
        }
        me.setGems(me.getGems() - cost);
        st.setWarPassExp(Math.min(maxExp, st.getWarPassExp() + cfg.expPerLevel()));

        playerRepo.save(me);
        stateRepo.save(st);

        return new ActivityActionResultDto(
                "Đã mua +1 bậc Chiến Lệnh!",
                List.of(),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto claimWarPassTier(int level, String track) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        WarPassConfig cfg = catalog.warPass();
        WarPassTierDef tier = cfg.tiers().stream().filter(t -> t.level() == level).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Bậc Chiến Lệnh không hợp lệ: " + level));

        int curLv = computeWarPassLevel(st, cfg);
        if (curLv < level) {
            throw new IllegalStateException("Chưa đạt bậc Chiến Lệnh " + level + " (hiện Lv." + curLv + ").");
        }

        boolean elite = "elite".equalsIgnoreCase(track);
        List<ItemStack> stacks;
        if (elite) {
            if (!st.isWarPassEliteUnlocked()) {
                throw new IllegalStateException("Cần mở khóa Chiến Lệnh Cao Cấp trước.");
            }
            Set<Integer> claimed = parseIntSet(st.getClaimedWarPassEliteJson());
            if (claimed.contains(level)) {
                throw new IllegalStateException("Đã nhận thưởng Chiến Lệnh Cao Cấp bậc " + level + " rồi.");
            }
            claimed.add(level);
            st.setClaimedWarPassEliteJson(writeIntSet(claimed));
            stacks = toItemStacks(tier.eliteRewards());
        } else {
            Set<Integer> claimed = parseIntSet(st.getClaimedWarPassFreeJson());
            if (claimed.contains(level)) {
                throw new IllegalStateException("Đã nhận thưởng Chiến Lệnh Thường bậc " + level + " rồi.");
            }
            claimed.add(level);
            st.setClaimedWarPassFreeJson(writeIntSet(claimed));
            stacks = toItemStacks(tier.freeRewards());
        }

        GrantResult grant = rewardService.grant(me, stacks);
        playerRepo.save(me);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_WAR_PASS_CLAIM, 1);
        }

        return new ActivityActionResultDto(
                "Đã nhận thưởng Chiến Lệnh " + (elite ? "Cao Cấp" : "Thường") + " bậc " + level + "!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto claimAllWarPass() {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        WarPassConfig cfg = catalog.warPass();
        int curLv = computeWarPassLevel(st, cfg);

        Set<Integer> freeClaimed = parseIntSet(st.getClaimedWarPassFreeJson());
        Set<Integer> eliteClaimed = parseIntSet(st.getClaimedWarPassEliteJson());
        List<ItemStack> allStacks = new ArrayList<>();
        int count = 0;

        for (WarPassTierDef t : cfg.tiers()) {
            if (t.level() > curLv) break;
            if (!freeClaimed.contains(t.level())) {
                freeClaimed.add(t.level());
                allStacks.addAll(toItemStacks(t.freeRewards()));
                count++;
            }
            if (st.isWarPassEliteUnlocked() && !eliteClaimed.contains(t.level())) {
                eliteClaimed.add(t.level());
                allStacks.addAll(toItemStacks(t.eliteRewards()));
                count++;
            }
        }
        if (count == 0) {
            throw new IllegalStateException("Hiện chưa có thưởng Chiến Lệnh nào có thể nhận.");
        }

        st.setClaimedWarPassFreeJson(writeIntSet(freeClaimed));
        st.setClaimedWarPassEliteJson(writeIntSet(eliteClaimed));
        GrantResult grant = rewardService.grant(me, allStacks);
        playerRepo.save(me);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_WAR_PASS_CLAIM, count);
        }

        return new ActivityActionResultDto(
                "Đã nhận nhanh " + count + " phần thưởng Chiến Lệnh!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto unlockFundElite(String code) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        FundTrackSpec spec = requireFundSpec(code);
        Map<String, StoredFundTrack> map = parseFundState(st.getFundStateJson());
        StoredFundTrack track = map.computeIfAbsent(spec.code(), k -> new StoredFundTrack());
        if (track.eliteUnlocked) {
            throw new IllegalStateException(spec.name() + " Cao Cấp đã được mở khóa rồi.");
        }
        int cost = spec.eliteUnlockGemCost();
        if (me.getGems() < cost) {
            throw new IllegalStateException("Không đủ Kim Cương để mở " + spec.name() + " Cao Cấp (cần " + cost + " KC).");
        }
        me.setGems(me.getGems() - cost);
        track.eliteUnlocked = true;
        st.setFundStateJson(writeFundState(map));
        playerRepo.save(me);
        stateRepo.save(st);

        return new ActivityActionResultDto(
                "Đã kích hoạt " + spec.name() + " Cao Cấp!",
                List.of(),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto claimFundMilestone(String code, int index, String trackName) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        FundTrackSpec spec = requireFundSpec(code);
        FundMilestoneSpec ms = spec.milestones().stream()
                .filter(m -> m.index() == index)
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy mốc #" + index + " trong " + spec.name() + "."));

        ProgressSnapshot snap = captureProgress(me.getId());
        int curProg = fundProgressFor(spec.code(), snap);
        if (curProg < ms.target()) {
            throw new IllegalStateException("Chưa đạt điều kiện " + spec.metricLabel() + " " + ms.target() + " (hiện " + curProg + ").");
        }

        Map<String, StoredFundTrack> map = parseFundState(st.getFundStateJson());
        StoredFundTrack stored = map.computeIfAbsent(spec.code(), k -> new StoredFundTrack());
        boolean elite = "elite".equalsIgnoreCase(trackName);
        List<ItemStack> stacks;
        if (elite) {
            if (!stored.eliteUnlocked) {
                throw new IllegalStateException("Cần mở khóa " + spec.name() + " Cao Cấp trước.");
            }
            if (stored.eliteClaimed.contains(index)) {
                throw new IllegalStateException("Đã nhận thưởng Cao Cấp mốc #" + index + " rồi.");
            }
            stored.eliteClaimed.add(index);
            stacks = toItemStacks(ms.eliteRewards());
        } else {
            if (stored.freeClaimed.contains(index)) {
                throw new IllegalStateException("Đã nhận thưởng Thường mốc #" + index + " rồi.");
            }
            stored.freeClaimed.add(index);
            stacks = toItemStacks(ms.freeRewards());
        }

        st.setFundStateJson(writeFundState(map));
        GrantResult grant = rewardService.grant(me, stacks);
        playerRepo.save(me);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_WAR_PASS_CLAIM, 1);
        }

        return new ActivityActionResultDto(
                "Đã nhận thưởng " + spec.name() + " (" + (elite ? "Cao Cấp" : "Thường") + ") mốc #" + index + "!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    @Transactional
    public ActivityActionResultDto claimAllFund(String code) {
        PlayerProfile me = lockMe();
        OriginalActivityState st = loadOrCreateState(me.getId());
        FundTrackSpec spec = requireFundSpec(code);
        ProgressSnapshot snap = captureProgress(me.getId());
        int curProg = fundProgressFor(spec.code(), snap);

        Map<String, StoredFundTrack> map = parseFundState(st.getFundStateJson());
        StoredFundTrack stored = map.computeIfAbsent(spec.code(), k -> new StoredFundTrack());
        List<ItemStack> allStacks = new ArrayList<>();
        int count = 0;

        for (FundMilestoneSpec ms : spec.milestones()) {
            if (curProg < ms.target()) continue;
            if (!stored.freeClaimed.contains(ms.index())) {
                stored.freeClaimed.add(ms.index());
                allStacks.addAll(toItemStacks(ms.freeRewards()));
                count++;
            }
            if (stored.eliteUnlocked && !stored.eliteClaimed.contains(ms.index())) {
                stored.eliteClaimed.add(ms.index());
                allStacks.addAll(toItemStacks(ms.eliteRewards()));
                count++;
            }
        }
        if (count == 0) {
            throw new IllegalStateException("Chưa có thưởng " + spec.name() + " nào có thể nhận.");
        }

        st.setFundStateJson(writeFundState(map));
        GrantResult grant = rewardService.grant(me, allStacks);
        playerRepo.save(me);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(me.getId(), OriginalMissionService.TYPE_WAR_PASS_CLAIM, count);
        }

        return new ActivityActionResultDto(
                "Đã nhận nhanh " + count + " phần thưởng " + spec.name() + "!",
                toGrantedRewardDtos(grant.items()),
                null,
                buildOverview(me, st)
        );
    }

    /** Hook cho OriginalMissionService cộng thêm EXP Chiến Lệnh khi người chơi nhận thưởng hằng ngày. */
    public void addWarPassExp(Long playerId, int exp) {
        if (playerId == null || exp <= 0) return;
        OriginalActivityState st = loadOrCreateState(playerId);
        int maxExp = catalog.warPass().tiers().size() * catalog.warPass().expPerLevel();
        st.setWarPassExp(Math.min(maxExp, st.getWarPassExp() + exp));
        stateRepo.save(st);
    }

    // ------------------------------------------------------------------ Overview Builder

    private OriginalActivityOverviewDto buildOverview(PlayerProfile me, OriginalActivityState st) {
        ProgressSnapshot snap = captureProgress(me.getId());

        // 1. Hunter License (TAB_MainQuest 1..32 + TAB_MainQuestAdv)
        int lv = Math.max(1, Math.min(catalog.maxHunterLevel(), st.getHunterLevel()));
        HunterTierDef curTier = catalog.hunterTier(lv);
        Set<Integer> claimedMissions = parseIntSet(st.getClaimedHunterMissionsJson());
        List<HunterMissionDto> curMissions = new ArrayList<>();
        int completedCount = 0;
        int claimableHunter = 0;
        boolean allClaimed = curTier != null && !curTier.missionIds().isEmpty();

        if (curTier != null) {
            for (int mid : curTier.missionIds()) {
                HunterMissionDef def = catalog.hunterMission(mid);
                if (def == null) continue;
                int prog = Math.min(def.target(), computeMissionProgress(def, snap));
                boolean comp = prog >= def.target();
                boolean cl = claimedMissions.contains(mid);
                if (cl) completedCount++;
                else allClaimed = false;
                if (comp && !cl) claimableHunter++;
                curMissions.add(new HunterMissionDto(
                        def.id(), def.type(), def.name(), prog, def.target(),
                        def.jumpId(), comp, cl, toRewardDtos(dropService.preview(def.dropId()))
                ));
            }
        }
        boolean graduated = lv >= catalog.maxHunterLevel();
        boolean canLevelUp = !graduated && allClaimed;
        if (canLevelUp) claimableHunter++;

        int badgeStage = lv < 11 ? 1 : (lv < 21 ? 2 : (lv <= 30 ? 3 : 4));
        List<RewardItemDto> curLvRewards = (curTier != null && curTier.rewardItemId() > 0 && curTier.rewardCount() > 0)
                ? toRewardDtos(List.of(new ItemStack(curTier.rewardItemId(), curTier.rewardCount())))
                : List.of();

        List<HunterTierPreviewDto> tierPreviews = new ArrayList<>();
        for (HunterTierDef t : catalog.hunterTiers()) {
            if (t.id() >= catalog.maxHunterLevel()) continue;
            List<RewardItemDto> trw = (t.rewardItemId() > 0 && t.rewardCount() > 0)
                    ? toRewardDtos(List.of(new ItemStack(t.rewardItemId(), t.rewardCount())))
                    : List.of();
            tierPreviews.add(new HunterTierPreviewDto(
                    t.id(), t.title(), t.desc(), t.id() < lv, t.id() == lv, trw
            ));
        }

        HunterOverviewDto hunterDto = new HunterOverviewDto(
                lv, catalog.maxHunterLevel(),
                curTier != null ? curTier.title() : "Tốt nghiệp",
                curTier != null ? curTier.desc() : "Chúc mừng tốt nghiệp",
                badgeStage, graduated, completedCount, curMissions.size(),
                canLevelUp, curLvRewards, curMissions, tierPreviews
        );

        // 2. 8-Day Login (TAB_ActivityEightdays)
        int daysUnlocked = computeDaysUnlocked(st);
        Set<Integer> claimedDays = parseIntSet(st.getClaimedEightDaysJson());
        List<EightDayEntryDto> dayDtos = new ArrayList<>();
        int eightClaimable = 0;
        for (EightDayDef d : catalog.eightDays()) {
            boolean unlocked = d.day() <= daysUnlocked;
            boolean cl = claimedDays.contains(d.day());
            boolean can = unlocked && !cl;
            if (can) eightClaimable++;
            dayDtos.add(new EightDayEntryDto(
                    d.day(), d.title(), d.highlight(),
                    d.heroId(), d.heroId() > 0 ? resolveHeroName(d.heroId()) : "",
                    d.heroHead(), unlocked, cl, can,
                    toRewardDtos(toItemStacks(d.rewards()))
            ));
        }
        EightDaysOverviewDto eightDto = new EightDaysOverviewDto(
                daysUnlocked, claimedDays.size(), eightClaimable, dayDtos
        );

        // 3. War Pass (UIActivityFund — 30 tiers)
        WarPassConfig cfg = catalog.warPass();
        int wpLv = computeWarPassLevel(st, cfg);
        Set<Integer> freeClaimed = parseIntSet(st.getClaimedWarPassFreeJson());
        Set<Integer> eliteClaimed = parseIntSet(st.getClaimedWarPassEliteJson());
        List<WarPassTierDto> wpDtos = new ArrayList<>();
        int wpClaimable = 0;
        for (WarPassTierDef t : cfg.tiers()) {
            boolean reached = wpLv >= t.level();
            boolean fCl = freeClaimed.contains(t.level());
            boolean eCl = eliteClaimed.contains(t.level());
            boolean canF = reached && !fCl;
            boolean canE = reached && st.isWarPassEliteUnlocked() && !eCl;
            if (canF) wpClaimable++;
            if (canE) wpClaimable++;
            wpDtos.add(new WarPassTierDto(
                    t.level(), t.needExp(), reached, fCl, eCl, canF, canE,
                    toRewardDtos(toItemStacks(t.freeRewards())),
                    toRewardDtos(toItemStacks(t.eliteRewards()))
            ));
        }
        WarPassOverviewDto wpDto = new WarPassOverviewDto(
                wpLv, cfg.tiers().size(), st.getWarPassExp(), cfg.expPerLevel(),
                st.isWarPassEliteUnlocked(), cfg.eliteUnlockGemCost(), cfg.buyLevelGemCost(),
                wpClaimable, wpDtos
        );

        // 4. Chiến Lệnh đa tuyến: Chính Tuyến / Leo Tháp / Lệnh Bài Hades (UIActivityFund, Luật 55)
        Map<String, StoredFundTrack> fundState = parseFundState(st.getFundStateJson());
        List<FundTrackDto> fundDtos = new ArrayList<>(FUND_TRACKS.size());
        int fundClaimableTotal = 0;
        for (FundTrackSpec spec : FUND_TRACKS) {
            StoredFundTrack stored = fundState.getOrDefault(spec.code(), new StoredFundTrack());
            int curProg = fundProgressFor(spec.code(), snap);
            Set<Integer> fSet = new HashSet<>(stored.freeClaimed);
            Set<Integer> eSet = new HashSet<>(stored.eliteClaimed);
            List<FundMilestoneDto> msDtos = new ArrayList<>(spec.milestones().size());
            int trackClaimable = 0;
            for (FundMilestoneSpec ms : spec.milestones()) {
                boolean reached = curProg >= ms.target();
                boolean fCl = fSet.contains(ms.index());
                boolean eCl = eSet.contains(ms.index());
                boolean canF = reached && !fCl;
                boolean canE = reached && stored.eliteUnlocked && !eCl;
                if (canF) trackClaimable++;
                if (canE) trackClaimable++;
                msDtos.add(new FundMilestoneDto(
                        ms.index(), ms.target(), reached, fCl, eCl, canF, canE,
                        toRewardDtos(toItemStacks(ms.freeRewards())),
                        toRewardDtos(toItemStacks(ms.eliteRewards()))
                ));
            }
            fundClaimableTotal += trackClaimable;
            fundDtos.add(new FundTrackDto(
                    spec.code(), spec.name(), spec.metricLabel(), curProg,
                    stored.eliteUnlocked, spec.eliteUnlockGemCost(), trackClaimable, msDtos
            ));
        }

        // TAB_RoleHead[104, 105, 106]: mở Avatar Gon Freess (1★ Lv.11+), Kurapika (2★ Lv.21+), Hisoka (3★ Lv.31+)
        List<Integer> unlockedHunterHeads = new ArrayList<>();
        if (lv >= 11) unlockedHunterHeads.add(104);
        if (lv >= 21) unlockedHunterHeads.add(105);
        if (lv >= 31) unlockedHunterHeads.add(106);

        return new OriginalActivityOverviewDto(
                hunterDto, eightDto, wpDto,
                claimableHunter + eightClaimable + wpClaimable + fundClaimableTotal,
                claimableHunter,
                fundClaimableTotal,
                List.copyOf(unlockedHunterHeads),
                List.copyOf(fundDtos)
        );
    }

    // ------------------------------------------------------------------ Live Progress Evaluation

    private record ProgressSnapshot(
            int campaignLevel,
            int towerFloor,
            int purLayer,
            int dailyEnliven,
            long friendCount,
            int maxArtifactSkillLv,
            int mazeLayer,
            int trialLevel,
            int hunterFloor,
            List<OriginalHeroInstance> heroes,
            List<OriginalHeroInstance> deployedHeroes,
            Map<Integer, Long> lifetimeCounters
    ) { }

    private com.academy.arena.repository.OriginalModeRunRepository modeRunRepo;
    private com.academy.arena.repository.OriginalTrialStateRepository trialRepo;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setModeRepos(com.academy.arena.repository.OriginalModeRunRepository modeRunRepo, com.academy.arena.repository.OriginalTrialStateRepository trialRepo) {
        this.modeRunRepo = modeRunRepo;
        this.trialRepo = trialRepo;
    }

    private long modeScore(Long playerId, String mode) {
        return modeRunRepo == null ? 0 : modeRunRepo.findByPlayerIdAndMode(playerId, mode).map(com.academy.arena.domain.entity.OriginalModeRun::getScore).orElse(0L);
    }

    private ProgressSnapshot captureProgress(Long playerId) {
        int campaignLv = campaignRepo.findByPlayerId(playerId).map(OriginalCampaignState::getLevelId).orElse(0);
        OriginalPveState pve = pveRepo.findByPlayerId(playerId).orElse(null);
        int towerFloor = pve != null ? pve.getTowerFloor() : 0;
        int purLayer = pve != null ? pve.getPurLayer() : 0;

        OriginalMissionState ms = missionRepo.findByPlayerId(playerId).orElse(null);
        int dailyEnliven = ms != null ? ms.getDailyEnliven() : 0;
        Map<Integer, Long> life = parseLongMap(ms != null ? ms.getLifetimeCountersJson() : null);

        long friendCount = friendshipRepo.countByPlayerIdAndStatus(playerId, "ACCEPTED")
                + friendshipRepo.findByFriendIdAndStatus(playerId, "ACCEPTED").size();
        int maxArtSkill = parseMaxArtifactSkill(artifactRepo.findByPlayerId(playerId).orElse(null));

        List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(playerId);
        Map<Long, OriginalHeroInstance> heroById = new HashMap<>();
        for (OriginalHeroInstance h : heroes) heroById.put(h.getId(), h);
        List<OriginalHeroInstance> deployed = new ArrayList<>();
        for (FormationSlot s : formationRepo.findByPlayerIdOrderBySlotIndexAsc(playerId)) {
            if (s.getOriginalHeroInstanceId() != null) {
                OriginalHeroInstance h = heroById.get(s.getOriginalHeroInstanceId());
                if (h != null) deployed.add(h);
            }
        }

        return new ProgressSnapshot(campaignLv, towerFloor, purLayer, dailyEnliven, friendCount, maxArtSkill,
                (int) (modeScore(playerId, OriginalMazeService.MODE) / OriginalMazeService.LAYER_SCORE),
                trialRepo == null ? 0 : trialRepo.findByPlayerId(playerId).map(com.academy.arena.domain.entity.OriginalTrialState::getMaxLevel).orElse(0),
                (int) modeScore(playerId, OriginalHunterService.HUNTER), heroes, deployed, life);
    }

    private int computeMissionProgress(HunterMissionDef m, ProgressSnapshot s) {
        return switch (m.type()) {
            case 68 -> s.campaignLevel(); // Vượt ải chính N
            case 46 -> s.towerFloor(); // Vượt Tháp Vô Tận tầng N
            case 14 -> (int) s.heroes().stream().filter(h -> h.getLevel() >= m.param()).count(); // Có N anh hùng cấp param
            case 18 -> (int) s.heroes().stream().filter(h -> h.getStars() >= m.param()).count(); // Có N anh hùng param★
            case 89 -> (int) s.deployedHeroes().stream().filter(h -> h.getStars() >= m.param()).count(); // Ra trận N anh hùng param★
            case 80 -> (int) Math.max(s.friendCount(), s.lifetimeCounters().getOrDefault(OriginalMissionService.TYPE_ADD_FRIEND, 0L)); // Thêm bạn
            case 108 -> s.dailyEnliven(); // Sôi nổi ngày đạt 100
            case 115 -> s.maxArtifactSkillLv(); // Kỹ năng Thần Khí đạt cấp N
            case 4 -> (int) Math.min(Integer.MAX_VALUE, s.lifetimeCounters().getOrDefault(OriginalMissionService.TYPE_FAST_FIGHT, 0L));
            case 9 -> (int) Math.min(Integer.MAX_VALUE, s.lifetimeCounters().getOrDefault(OriginalMissionService.TYPE_RISKS, 0L));
            case 57 -> (int) Math.min(Integer.MAX_VALUE, s.lifetimeCounters().getOrDefault(OriginalMissionService.TYPE_SHOP_BUY_COUNT, 0L));
            case 104 -> (int) Math.min(Integer.MAX_VALUE, s.lifetimeCounters().getOrDefault(OriginalMissionService.TYPE_WORLD_CHAT, 0L));
            // 28, 106, 107, 111, 114: bộ đếm tích lũy cùng mã loại, xem default
            // Mê Cung Ảo Cảnh: việc đầu là "vượt 1 tầng", các việc sau là "đạt tầng N"
            case 39 -> m.target() == 1 ? Math.min(1, Math.max(0, s.mazeLayer() - 1)) : s.mazeLayer();
            // Khiêu Chiến Giới Hạn: việc đầu chỉ cần tham gia, các việc sau tính ải cao nhất
            case 60 -> m.target() == 1 ? (int) Math.max(s.trialLevel(), Math.min(1L, s.lifetimeCounters().getOrDefault(8, 0L))) : s.trialLevel();
            case 105 -> s.hunterFloor();
            default -> (int) Math.min(Integer.MAX_VALUE, s.lifetimeCounters().getOrDefault(m.type(), 0L));
        };
    }

    // ------------------------------------------------------------------ Helpers

    private PlayerProfile lockMe() {
        return bootstrapService.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalActivityState loadOrCreateState(Long playerId) {
        return stateRepo.findByPlayerId(playerId).orElseGet(() -> stateRepo.save(new OriginalActivityState(playerId)));
    }

    private int computeDaysUnlocked(OriginalActivityState st) {
        LocalDate start = st.getEightDaysStartDate();
        if (start == null) {
            start = GameTime.today();
            st.setEightDaysStartDate(start);
        }
        long diff = ChronoUnit.DAYS.between(start, GameTime.today());
        return (int) Math.max(1L, Math.min(8L, diff + 1L));
    }

    private int computeWarPassLevel(OriginalActivityState st, WarPassConfig cfg) {
        int per = Math.max(1, cfg.expPerLevel());
        int lv = st.getWarPassExp() / per;
        // Bậc 1 mở sẵn ngay khi người chơi có >= 100 EXP hoặc khởi đầu ở Lv.1 khi có hoạt động
        return Math.min(cfg.tiers().size(), lv);
    }

    private String resolveHeroName(long originalHeroId) {
        JsonNode node = heroCatalog.getHero(originalHeroId);
        if (node == null) return "Anh Hùng #" + originalHeroId;
        String name = node.path("originalName").asText("");
        if (name.isBlank()) name = node.path("name").asText("");
        return name.isBlank() ? ("Anh Hùng #" + originalHeroId) : name;
    }

    private List<ItemStack> toItemStacks(List<ItemEntry> entries) {
        List<ItemStack> out = new ArrayList<>();
        for (ItemEntry e : entries) out.add(new ItemStack(e.itemId(), e.count()));
        return out;
    }

    private List<RewardItemDto> toGrantedRewardDtos(List<GrantedItem> items) {
        List<RewardItemDto> out = new ArrayList<>();
        if (items == null) return out;
        for (GrantedItem g : items) {
            out.add(new RewardItemDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()));
        }
        return out;
    }

    private List<RewardItemDto> toRewardDtos(List<ItemStack> stacks) {
        List<RewardItemDto> out = new ArrayList<>();
        if (stacks == null) return out;
        for (ItemStack s : stacks) {
            OriginalItemCatalog.Item def = itemCatalog.get(s.itemId());
            String name = def != null ? def.name() : ("Vật phẩm #" + s.itemId());
            int quality = def != null ? def.quality() : 3;
            long icon = def != null && def.icon() > 0 ? def.icon() : s.itemId();
            out.add(new RewardItemDto(s.itemId(), name, quality, icon, s.count()));
        }
        return out;
    }

    private int parseMaxArtifactSkill(OriginalArtifactState st) {
        if (st == null || st.getArtifactsJson() == null || st.getArtifactsJson().isBlank()) return 1;
        try {
            JsonNode n = mapper.readTree(st.getArtifactsJson());
            int max = 1;
            if (n.isObject()) {
                var it = n.elements();
                while (it.hasNext()) {
                    JsonNode v = it.next();
                    max = Math.max(max, v.path("skillLv").asInt(1));
                }
            }
            return max;
        } catch (Exception ignored) {
            return 1;
        }
    }

    private Map<Integer, Long> parseLongMap(String json) {
        if (json == null || json.isBlank()) return Map.of();
        try {
            Map<String, Long> raw = mapper.readValue(json, new TypeReference<>() { });
            Map<Integer, Long> out = new HashMap<>();
            for (var e : raw.entrySet()) {
                try { out.put(Integer.parseInt(e.getKey()), e.getValue() == null ? 0L : e.getValue()); } catch (NumberFormatException ignored) { }
            }
            return out;
        } catch (Exception ignored) {
            return Map.of();
        }
    }

    private Set<Integer> parseIntSet(String json) {
        if (json == null || json.isBlank()) return new HashSet<>();
        try {
            return new HashSet<>(mapper.readValue(json, new TypeReference<List<Integer>>() { }));
        } catch (Exception ignored) {
            return new HashSet<>();
        }
    }

    private FundTrackSpec requireFundSpec(String code) {
        String norm = code == null ? "" : code.trim().toUpperCase();
        return FUND_TRACKS.stream()
                .filter(f -> f.code().equals(norm))
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy Chiến Lệnh: " + code));
    }

    private int fundProgressFor(String code, ProgressSnapshot snap) {
        return switch (code) {
            case "CAMPAIGN" -> snap.campaignLevel();
            case "TOWER" -> snap.towerFloor();
            case "HADES" -> snap.purLayer();
            default -> 0;
        };
    }

    private Map<String, StoredFundTrack> parseFundState(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try {
            Map<String, StoredFundTrack> raw = mapper.readValue(json, new TypeReference<>() { });
            return raw != null ? new HashMap<>(raw) : new HashMap<>();
        } catch (Exception ignored) {
            return new HashMap<>();
        }
    }

    private String writeFundState(Map<String, StoredFundTrack> map) {
        try {
            return mapper.writeValueAsString(map);
        } catch (Exception e) {
            return "{}";
        }
    }

    private String writeIntSet(Set<Integer> set) {
        try {
            return mapper.writeValueAsString(set.stream().sorted().toList());
        } catch (Exception e) {
            return "[]";
        }
    }
}
