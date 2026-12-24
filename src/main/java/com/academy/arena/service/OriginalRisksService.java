package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalRisksCatalog;
import com.academy.arena.domain.catalog.OriginalRisksCatalog.MissionDef;
import com.academy.arena.domain.catalog.OriginalRisksCatalog.RandTypeDef;
import com.academy.arena.domain.catalog.OriginalRisksCatalog.WeightedEntry;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.OriginalRisksState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalRisksDtos.MissionSlotDto;
import com.academy.arena.dto.OriginalRisksDtos.RewardPreviewDto;
import com.academy.arena.dto.OriginalRisksDtos.RisksActionResultDto;
import com.academy.arena.dto.OriginalRisksDtos.RisksOverviewDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.OriginalRisksStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * C8 — Thám Hiểm / Phái Cử gốc (adventure_pb / TAB_AdventureMission 69 nhiệm vụ + TAB_AdventureType 7 hàng).
 * <p>QUY ƯỚC Q16:
 * <ul>
 *   <li>Mỗi ngày cấp bảng 6 nhiệm vụ từ {@code TAB_AdventureType[3]} + trọng số {@code TAB_AdventureMission},
 *       và hồi Điểm Lịch Luyện (itemId {@code 8003}) tối thiểu {@value #DAILY_RISK_VALUE_FLOOR} điểm;
 *       giới hạn hiển thị lấy chuẩn {@code TAB_RoleExp.RiskValueLimit} theo cấp nhân vật.</li>
 *   <li>Thời lượng phái cử tỉ lệ 1 giờ gốc = 1 phút offline ({@code lastHours * 60} giây) để trải nghiệm mượt;
 *       phí Tăng Tốc tính động theo bậc thời gian còn lại chuẩn {@code TAB_AdventureMission.u_SpeedUp}
 *       (50 / 40 / 30 / 20 / 0 KC khi còn &lt; 1 phút).</li>
 *   <li>Làm mới chuẩn {@code TAB_Rule[14]} &amp; {@code TAB_GlobleValue[10036]}: {@value #FREE_REFRESH_PER_DAY} lượt miễn phí/ngày,
 *       sau đó ưu tiên tiêu 1 Vé Làm Mới Lịch Luyện (itemId {@value #REFRESH_TICKET_ITEM_ID}), hết vé mới tốn {@value #REFRESH_GEM_COST} KC/lượt;
 *       luôn giữ nguyên nhiệm vụ đang phái/đã hoàn thành.</li>
 *   <li>Hệ Hỗn Loạn (race = 7) đóng vai trò hệ vạn năng (multiset 1-1) cho yêu cầu {@code needRaces}.</li>
 * </ul>
 */
@Service
public class OriginalRisksService {

    public static final int DAILY_MISSION_COUNT = 6;
    public static final long DAILY_RISK_VALUE_FLOOR = 10_000L;
    /** TAB_RandType: 3 là lượt làm mới thường. */
    private static final int NORMAL_TYPE = 3;
    public static final int FREE_REFRESH_PER_DAY = 2;
    public static final int REFRESH_GEM_COST = 30;
    public static final int REFRESH_TICKET_ITEM_ID = 1006;
    public static final int RACE_CHAOS = 7;

    public static final String STATUS_IDLE = "IDLE";
    public static final String STATUS_IN_PROGRESS = "IN_PROGRESS";
    public static final String STATUS_COMPLETED = "COMPLETED";

    private static final TypeReference<List<StoredSlot>> SLOT_LIST_TYPE = new TypeReference<>() { };

    public static class StoredSlot {
        public int slotId;
        public int missionId;
        public String status = STATUS_IDLE;
        public List<Long> heroInstanceIds = new ArrayList<>();
        public long startedAtEpochMs;
        public long finishAtEpochMs;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalRisksStateRepository stateRepo;
    private final OriginalRisksCatalog catalog;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalDropService dropService;
    private final OriginalRewardService rewardService;
    private final ObjectMapper mapper;
    private final Random rng = new SecureRandom();
    private OriginalMissionService missionService;

    public OriginalRisksService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalRisksStateRepository stateRepo,
            OriginalRisksCatalog catalog,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroCatalog heroCatalog,
            OriginalItemStackRepository stackRepo,
            OriginalItemCatalog itemCatalog,
            OriginalDropService dropService,
            OriginalRewardService rewardService,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.stackRepo = stackRepo;
        this.itemCatalog = itemCatalog;
        this.dropService = dropService;
        this.rewardService = rewardService;
        this.mapper = mapper;
    }

    @Autowired(required = false)
    public void setPrivilegeService(OriginalPrivilegeService privilegeService) { this.privilegeService = privilegeService; }

    private OriginalPrivilegeService privilegeService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Transactional
    public RisksOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        if (syncCompletedStatuses(slots, System.currentTimeMillis())) {
            st.setMissionsJson(writeSlots(slots));
            stateRepo.save(st);
        }
        return buildOverview(me, st, slots);
    }

    @Transactional
    public RisksActionResultDto refresh() {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        long now = System.currentTimeMillis();
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        syncCompletedStatuses(slots, now);

        List<StoredSlot> pinned = new ArrayList<>();
        int idleCount = 0;
        for (StoredSlot s : slots) {
            if (STATUS_IDLE.equals(s.status)) {
                idleCount++;
            } else {
                pinned.add(s);
            }
        }
        int needed = Math.max(idleCount, Math.max(0, DAILY_MISSION_COUNT - pinned.size()));
        if (needed <= 0) {
            throw new IllegalStateException("Tất cả nhiệm vụ hiện tại đang phái cử hoặc đã hoàn thành.");
        }

        boolean usedFree = st.getFreeRefreshUsedToday() < FREE_REFRESH_PER_DAY;
        boolean usedTicket = false;
        if (usedFree) {
            st.setFreeRefreshUsedToday(st.getFreeRefreshUsedToday() + 1);
        } else if (getStackCount(me.getId(), REFRESH_TICKET_ITEM_ID) > 0) {
            consumeStack(me.getId(), REFRESH_TICKET_ITEM_ID, 1L);
            usedTicket = true;
            st.setPaidRefreshUsedToday(st.getPaidRefreshUsedToday() + 1);
        } else {
            if (me.getGems() < REFRESH_GEM_COST) {
                throw new IllegalStateException("Không đủ Kim Cương (cần " + REFRESH_GEM_COST + " KC để làm mới).");
            }
            me.setGems(me.getGems() - REFRESH_GEM_COST);
            playerRepo.save(me);
            st.setPaidRefreshUsedToday(st.getPaidRefreshUsedToday() + 1);
        }

        Set<Integer> usedMissionIds = pinned.stream().map(s -> s.missionId).collect(Collectors.toSet());
        List<StoredSlot> nextSlots = new ArrayList<>(pinned);
        int sure = usedFree || privilegeService == null ? 0 : privilegeService.guaranteedRiskType(me.getId(), st.getPaidRefreshUsedToday());
        for (int i = 0; i < needed; i++) {
            MissionDef def = rollMission(usedMissionIds, i == 0 && sure > 0 ? sure : NORMAL_TYPE);
            usedMissionIds.add(def.id());
            nextSlots.add(createIdleSlot(st, def.id()));
        }
        st.setMissionsJson(writeSlots(nextSlots));
        stateRepo.save(st);

        String msg = usedFree
                ? "Đã làm mới nhiệm vụ Lịch Luyện miễn phí!"
                : (usedTicket
                        ? "Đã dùng 1 Vé Làm Mới Lịch Luyện để làm mới nhiệm vụ!"
                        : "Đã dùng " + REFRESH_GEM_COST + " KC làm mới nhiệm vụ Lịch Luyện!");
        return new RisksActionResultDto(msg, List.of(), buildOverview(me, st, nextSlots));
    }

    @Transactional
    public RisksActionResultDto dispatch(int slotId, List<Long> rawHeroIds) {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        long now = System.currentTimeMillis();
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        syncCompletedStatuses(slots, now);

        StoredSlot slot = findSlot(slots, slotId);
        if (!STATUS_IDLE.equals(slot.status)) {
            throw new IllegalStateException("Nhiệm vụ này đã được phái cử hoặc hoàn thành.");
        }
        MissionDef def = requireMission(slot.missionId);

        List<Long> heroIds = sanitizeHeroIds(rawHeroIds);
        if (heroIds.size() != def.needHero()) {
            throw new IllegalArgumentException("Nhiệm vụ yêu cầu đúng " + def.needHero() + " anh hùng.");
        }

        Set<Long> busyIds = busyHeroIds(slots);
        Map<Long, OriginalHeroInstance> ownedById = new HashMap<>();
        for (OriginalHeroInstance inst : heroRepo.findByPlayerIdOrderByIdAsc(me.getId())) {
            ownedById.put(inst.getId(), inst);
        }

        List<OriginalHeroInstance> picked = new ArrayList<>(heroIds.size());
        for (Long hid : heroIds) {
            OriginalHeroInstance inst = ownedById.get(hid);
            if (inst == null) {
                throw new IllegalArgumentException("Anh hùng #" + hid + " không thuộc đội hình của bạn.");
            }
            if (busyIds.contains(hid)) {
                throw new IllegalStateException("Anh hùng này đang thực hiện một nhiệm vụ Thám Hiểm khác.");
            }
            picked.add(inst);
        }

        validateMissionConditions(def, picked);

        // Trừ Điểm Lịch Luyện (itemId 8003 hoặc costItemId của nhiệm vụ)
        if (def.costAmount() > 0) {
            consumeStack(me.getId(), def.costItemId(), def.costAmount());
        }

        long durationSec = durationSeconds(def);
        slot.status = STATUS_IN_PROGRESS;
        slot.heroInstanceIds = new ArrayList<>(heroIds);
        slot.startedAtEpochMs = now;
        slot.finishAtEpochMs = now + durationSec * 1000L;

        st.setMissionsJson(writeSlots(slots));
        stateRepo.save(st);

        return new RisksActionResultDto(
                "Đã phái cử " + picked.size() + " anh hùng thực hiện \"" + def.name() + "\"!",
                List.of(),
                buildOverview(me, st, slots)
        );
    }

    @Transactional
    public RisksActionResultDto speedUp(int slotId) {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        long now = System.currentTimeMillis();
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        syncCompletedStatuses(slots, now);

        StoredSlot slot = findSlot(slots, slotId);
        if (STATUS_COMPLETED.equals(slot.status)) {
            st.setMissionsJson(writeSlots(slots));
            stateRepo.save(st);
            return new RisksActionResultDto("Nhiệm vụ đã hoàn thành, bạn có thể nhận thưởng ngay!", List.of(), buildOverview(me, st, slots));
        }
        if (!STATUS_IN_PROGRESS.equals(slot.status)) {
            throw new IllegalStateException("Nhiệm vụ chưa được phái cử.");
        }
        MissionDef def = requireMission(slot.missionId);
        long remSec = Math.max(0L, (slot.finishAtEpochMs - now + 999L) / 1000L);
        int gemCost = computeSpeedUpGemCost(remSec);
        if (gemCost > 0) {
            if (me.getGems() < gemCost) {
                throw new IllegalStateException("Không đủ Kim Cương (cần " + gemCost + " KC để tăng tốc).");
            }
            me.setGems(me.getGems() - gemCost);
            playerRepo.save(me);
        }

        slot.finishAtEpochMs = now;
        slot.status = STATUS_COMPLETED;
        st.setMissionsJson(writeSlots(slots));
        stateRepo.save(st);

        return new RisksActionResultDto(
                "Đã tăng tốc hoàn thành \"" + def.name() + "\"!",
                List.of(),
                buildOverview(me, st, slots)
        );
    }

    @Transactional
    public RisksActionResultDto claim(int slotId) {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        long now = System.currentTimeMillis();
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        syncCompletedStatuses(slots, now);

        StoredSlot slot = findSlot(slots, slotId);
        if (!STATUS_COMPLETED.equals(slot.status)) {
            throw new IllegalStateException("Nhiệm vụ chưa hoàn thành.");
        }
        MissionDef def = requireMission(slot.missionId);
        List<RewardPreviewDto> granted = grantMissionReward(me, def);
        slots.remove(slot);
        st.setTotalCompleted(st.getTotalCompleted() + 1);
        st.setMissionsJson(writeSlots(slots));
        playerRepo.save(me);
        stateRepo.save(st);
        recordMissionProgress(me.getId(), def);

        return new RisksActionResultDto(
                "Nhận thưởng \"" + def.name() + "\" thành công!",
                granted,
                buildOverview(me, st, slots)
        );
    }

    @Transactional
    public RisksActionResultDto claimAll() {
        PlayerProfile me = lockMe();
        OriginalRisksState st = loadOrRefreshDaily(me);
        long now = System.currentTimeMillis();
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        syncCompletedStatuses(slots, now);

        List<StoredSlot> ready = slots.stream()
                .filter(s -> STATUS_COMPLETED.equals(s.status))
                .toList();
        if (ready.isEmpty()) {
            throw new IllegalStateException("Chưa có nhiệm vụ nào hoàn thành để nhận nhanh.");
        }

        Map<Integer, RewardPreviewDto> merged = new LinkedHashMap<>();
        for (StoredSlot s : ready) {
            MissionDef def = requireMission(s.missionId);
            for (RewardPreviewDto r : grantMissionReward(me, def)) {
                merged.merge(r.itemId(), r, (a, b) -> new RewardPreviewDto(
                        a.itemId(), a.name(), a.quality(), a.icon(), a.count() + b.count()));
            }
            recordMissionProgress(me.getId(), def);
            slots.remove(s);
            st.setTotalCompleted(st.getTotalCompleted() + 1);
        }

        st.setMissionsJson(writeSlots(slots));
        playerRepo.save(me);
        stateRepo.save(st);

        return new RisksActionResultDto(
                "Đã nhận nhanh " + ready.size() + " nhiệm vụ Thám Hiểm!",
                List.copyOf(merged.values()),
                buildOverview(me, st, slots)
        );
    }

    /**
     * I13 — Gỡ tham chiếu bản thể anh hùng đã bị tiêu hao/điều trả khỏi danh sách anh hùng đang phái cử
     * để tránh ID mồ côi trong {@code OriginalRisksState.missionsJson} (giữ nguyên nhiệm vụ đang chạy).
     */
    @Transactional
    public void releaseHeroFromMissions(long playerId, long originalHeroInstanceId) {
        OriginalRisksState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || st.getMissionsJson() == null || st.getMissionsJson().isBlank()) return;
        List<StoredSlot> slots = parseSlots(st.getMissionsJson());
        boolean changed = false;
        for (StoredSlot s : slots) {
            if (s.heroInstanceIds != null && s.heroInstanceIds.removeIf(id -> id != null && id == originalHeroInstanceId)) {
                changed = true;
            }
        }
        if (changed) {
            st.setMissionsJson(writeSlots(slots));
            stateRepo.save(st);
        }
    }

    // ------------------------------------------------------------------ Helpers

    private PlayerProfile lockMe() {
        return bootstrapService.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalRisksState loadOrRefreshDaily(PlayerProfile me) {
        LocalDate today = GameTime.today();
        OriginalRisksState st = stateRepo.findByPlayerId(me.getId()).orElse(null);
        boolean isNew = st == null;
        if (isNew) {
            st = new OriginalRisksState(me.getId());
            st.setNextSlotSeq(1);
            st.setMissionsJson("[]");
        }

        if (isNew || !today.equals(st.getDailyResetDate())) {
            st.setDailyResetDate(today);
            st.setFreeRefreshUsedToday(0);
            st.setPaidRefreshUsedToday(0);

            // Hồi Điểm Lịch Luyện (8003) hằng ngày tối thiểu DAILY_RISK_VALUE_FLOOR
            ensureDailyRiskValue(me.getId());

            List<StoredSlot> current = parseSlots(st.getMissionsJson());
            List<StoredSlot> pinned = current.stream()
                    .filter(s -> !STATUS_IDLE.equals(s.status))
                    .collect(Collectors.toCollection(ArrayList::new));
            Set<Integer> used = pinned.stream().map(s -> s.missionId).collect(Collectors.toSet());
            int need = Math.max(0, DAILY_MISSION_COUNT - pinned.size());
            for (int i = 0; i < need; i++) {
                MissionDef def = rollMission(used);
                used.add(def.id());
                pinned.add(createIdleSlot(st, def.id()));
            }
            st.setMissionsJson(writeSlots(pinned));
            st = stateRepo.save(st);
        }
        return st;
    }

    private void ensureDailyRiskValue(Long playerId) {
        OriginalItemStack stack = stackRepo.findByPlayerIdAndItemId(playerId, OriginalRewardService.ADVENTURE_POINT)
                .orElse(null);
        if (stack == null) {
            stack = new OriginalItemStack(playerId, OriginalRewardService.ADVENTURE_POINT, DAILY_RISK_VALUE_FLOOR);
            stackRepo.save(stack);
        } else if (stack.getCount() < DAILY_RISK_VALUE_FLOOR) {
            stack.setCount(DAILY_RISK_VALUE_FLOOR);
            stackRepo.save(stack);
        }
    }

    private long getRiskValue(Long playerId) {
        return getStackCount(playerId, OriginalRewardService.ADVENTURE_POINT);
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
            throw new IllegalStateException("Không đủ " + itemName + " (cần " + amount + ", đang có " + have + ").");
        }
        stack.setCount(have - amount);
        stackRepo.save(stack);
    }

    private MissionDef rollMission(Set<Integer> excludeIds) { return rollMission(excludeIds, NORMAL_TYPE); }

    private MissionDef rollMission(Set<Integer> excludeIds, int randType) {
        RandTypeDef rt = catalog.getRandType(randType);
        int pickedRandType = 1;
        if (rt != null && !rt.weights().isEmpty()) {
            pickedRandType = pickWeighted(rt.weights());
        }
        List<MissionDef> pool = catalog.missionsForRandType(pickedRandType);
        if (pool.isEmpty()) {
            pool = catalog.allMissions();
        }
        List<MissionDef> fresh = pool.stream().filter(m -> !excludeIds.contains(m.id())).toList();
        List<MissionDef> candidates = fresh.isEmpty() ? pool : fresh;
        int totalWeight = 0;
        for (MissionDef m : candidates) totalWeight += Math.max(1, m.weight());
        int roll = rng.nextInt(Math.max(1, totalWeight));
        int acc = 0;
        for (MissionDef m : candidates) {
            acc += Math.max(1, m.weight());
            if (roll < acc) return m;
        }
        return candidates.get(0);
    }

    private int pickWeighted(List<WeightedEntry> entries) {
        int total = 0;
        for (WeightedEntry e : entries) total += Math.max(0, e.weight());
        if (total <= 0) return entries.get(0).key();
        int roll = rng.nextInt(total);
        int acc = 0;
        for (WeightedEntry e : entries) {
            acc += Math.max(0, e.weight());
            if (roll < acc) return e.key();
        }
        return entries.get(0).key();
    }

    private StoredSlot createIdleSlot(OriginalRisksState st, int missionId) {
        StoredSlot slot = new StoredSlot();
        int seq = Math.max(1, st.getNextSlotSeq());
        slot.slotId = seq;
        st.setNextSlotSeq(seq + 1);
        slot.missionId = missionId;
        slot.status = STATUS_IDLE;
        return slot;
    }

    private boolean syncCompletedStatuses(List<StoredSlot> slots, long now) {
        boolean changed = false;
        for (StoredSlot s : slots) {
            if (STATUS_IN_PROGRESS.equals(s.status) && s.finishAtEpochMs > 0 && now >= s.finishAtEpochMs) {
                s.status = STATUS_COMPLETED;
                changed = true;
            }
        }
        return changed;
    }

    private void validateMissionConditions(MissionDef def, List<OriginalHeroInstance> picked) {
        // 1. Điều kiện số sao tối thiểu (needStars — hỗ trợ multiset nếu nhiệm vụ yêu cầu nhiều mốc sao)
        if (!def.needStars().isEmpty()) {
            List<Integer> reqSorted = new ArrayList<>(def.needStars());
            reqSorted.sort(Comparator.reverseOrder());
            List<Integer> heroStars = picked.stream()
                    .map(OriginalHeroInstance::getStars)
                    .sorted(Comparator.reverseOrder())
                    .toList();
            for (int i = 0; i < reqSorted.size(); i++) {
                int reqStar = reqSorted.get(i);
                if (i >= heroStars.size() || heroStars.get(i) < reqStar) {
                    throw new IllegalArgumentException("Cần anh hùng đạt từ " + reqStar + "★ trở lên.");
                }
            }
        }
        // 2. Điều kiện hệ (needRaces — đếm multiset theo từng hệ, Hỗn Loạn race=7 bù 1-1 cho mỗi hệ thiếu)
        if (!def.needRaces().isEmpty()) {
            Map<Integer, Integer> raceCounts = new HashMap<>();
            int chaosCount = 0;
            for (OriginalHeroInstance h : picked) {
                JsonNode meta = heroCatalog.contains(h.getOriginalHeroId())
                        ? heroCatalog.getHero(h.getOriginalHeroId()) : null;
                int race = meta == null ? 0 : meta.path("race").asInt(0);
                if (race == RACE_CHAOS) {
                    chaosCount++;
                } else if (race > 0) {
                    raceCounts.merge(race, 1, Integer::sum);
                }
            }
            int missing = 0;
            for (int reqRace : def.needRaces()) {
                int have = raceCounts.getOrDefault(reqRace, 0);
                if (have > 0) {
                    raceCounts.put(reqRace, have - 1);
                } else {
                    missing++;
                }
            }
            if (chaosCount < missing) {
                throw new IllegalArgumentException("Đội hình phái cử chưa đủ hệ yêu cầu của nhiệm vụ.");
            }
        }
    }

    private List<RewardPreviewDto> grantMissionReward(PlayerProfile me, MissionDef def) {
        List<ItemStack> rolled = dropService.roll(def.rewardDropId(), rng);
        if (rolled.isEmpty()) {
            rolled = dropService.preview(def.rewardDropId());
        }
        GrantResult res = rewardService.grant(me, rolled);
        List<RewardPreviewDto> out = new ArrayList<>(res.items().size());
        for (GrantedItem g : res.items()) {
            out.add(new RewardPreviewDto(g.itemId(), g.name(), g.quality(), g.icon(), g.count()));
        }
        return out;
    }

    private void recordMissionProgress(Long playerId, MissionDef def) {
        if (missionService == null) return;
        try {
            missionService.recordProgress(playerId, OriginalMissionService.TYPE_RISKS, 1);
            if (def.quality() >= 4) {
                missionService.recordProgress(playerId, OriginalMissionService.TYPE_RISKS_ORANGE, 1);
            }
        } catch (RuntimeException ignored) {
            // Không làm gián đoạn việc nhận thưởng nếu thống kê nhiệm vụ lỗi phụ
        }
    }

    private RisksOverviewDto buildOverview(PlayerProfile me, OriginalRisksState st, List<StoredSlot> slots) {
        long now = System.currentTimeMillis();
        Set<Long> busy = busyHeroIds(slots);
        int claimable = 0;
        List<MissionSlotDto> dtos = new ArrayList<>(slots.size());
        for (StoredSlot s : slots) {
            MissionDef def = catalog.getMission(s.missionId);
            if (def == null) continue;
            if (STATUS_COMPLETED.equals(s.status)) claimable++;
            long remSec = STATUS_IN_PROGRESS.equals(s.status)
                    ? Math.max(0L, (s.finishAtEpochMs - now + 999L) / 1000L)
                    : 0L;
            long durSec = durationSeconds(def);
            int speedCost = STATUS_COMPLETED.equals(s.status)
                    ? 0
                    : (STATUS_IN_PROGRESS.equals(s.status)
                            ? computeSpeedUpGemCost(remSec)
                            : computeSpeedUpGemCost(durSec));
            dtos.add(new MissionSlotDto(
                    s.slotId,
                    def.id(),
                    def.name(),
                    def.quality(),
                    def.explain(),
                    def.needHero(),
                    def.needStars(),
                    def.needRaces(),
                    def.costItemId(),
                    def.costAmount(),
                    def.lastHours(),
                    durSec,
                    speedCost,
                    s.status,
                    s.heroInstanceIds == null ? List.of() : List.copyOf(s.heroInstanceIds),
                    s.startedAtEpochMs,
                    s.finishAtEpochMs,
                    remSec,
                    previewRewards(def.rewardDropId())
            ));
        }

        // Thứ tự chuẩn UIRisks.lua: COMPLETED (quality giảm) → IDLE (quality giảm) → IN_PROGRESS (starttime giảm)
        dtos.sort((a, b) -> {
            int r = Integer.compare(statusRank(a.status()), statusRank(b.status()));
            if (r != 0) return r;
            if (STATUS_IN_PROGRESS.equals(a.status())) {
                int t = Long.compare(b.startedAtEpochMs(), a.startedAtEpochMs());
                if (t != 0) return t;
            } else {
                int q = Integer.compare(b.quality(), a.quality());
                if (q != 0) return q;
            }
            return Integer.compare(a.slotId(), b.slotId());
        });

        long riskVal = getRiskValue(me.getId());
        long riskMax = riskValueLimitForLevel(me.getPlayerLevel());
        long refreshTickets = getStackCount(me.getId(), REFRESH_TICKET_ITEM_ID);
        int freeLeft = Math.max(0, FREE_REFRESH_PER_DAY - st.getFreeRefreshUsedToday());

        return new RisksOverviewDto(
                riskVal,
                riskMax,
                me.getGems(),
                freeLeft,
                REFRESH_GEM_COST,
                refreshTickets,
                REFRESH_TICKET_ITEM_ID,
                st.getFreeRefreshUsedToday() + st.getPaidRefreshUsedToday(),
                st.getTotalCompleted(),
                claimable,
                privilegeService != null && privilegeService.riskPurple(me.getId()),
                privilegeService != null && privilegeService.riskOrange(me.getId()),
                List.copyOf(busy),
                dtos
        );
    }

    private List<RewardPreviewDto> previewRewards(int dropId) {
        List<ItemStack> stacks = dropService.preview(dropId);
        List<RewardPreviewDto> out = new ArrayList<>(stacks.size());
        for (ItemStack s : stacks) {
            OriginalItemCatalog.Item it = itemCatalog.get(s.itemId());
            String name = it == null ? ("#" + s.itemId()) : it.name();
            int quality = it == null ? 1 : it.quality();
            long icon = it == null ? s.itemId() : it.icon();
            out.add(new RewardPreviewDto(s.itemId(), name, quality, icon, s.count()));
        }
        return out;
    }

    private static int statusRank(String status) {
        if (STATUS_COMPLETED.equals(status)) return 0;
        if (STATUS_IDLE.equals(status)) return 1;
        return 2;
    }

    /** Chuẩn TAB_RoleExp.RiskValueLimit theo cấp nhân vật gốc (Lv1-9: 6000 → Lv15+: 22000). */
    public static long riskValueLimitForLevel(int playerLevel) {
        if (playerLevel >= 15) return 22_000L;
        if (playerLevel == 14) return 19_000L;
        if (playerLevel == 13) return 16_000L;
        if (playerLevel == 12) return 14_000L;
        if (playerLevel == 11) return 11_000L;
        if (playerLevel == 10) return 8_000L;
        return 6_000L;
    }

    /**
     * Phí tăng tốc động chuẩn TAB_AdventureMission.u_SpeedUp
     * (ánh xạ 1 giờ gốc = 60 giây quy ước Q16: 0 KC khi còn ≤ 1 phút, 20/30/40/50 KC cho 1/2/3/≥4 đơn vị giờ còn lại).
     */
    public static int computeSpeedUpGemCost(long remainingSeconds) {
        if (remainingSeconds <= 0L) return 0;
        long remUnits = (remainingSeconds - 1L) / 60L;
        if (remUnits <= 0L) return 0;
        if (remUnits == 1L) return 20;
        if (remUnits == 2L) return 30;
        if (remUnits == 3L) return 40;
        return 50;
    }

    private static long durationSeconds(MissionDef def) {
        return Math.max(60L, (long) def.lastHours() * 60L);
    }

    private static Set<Long> busyHeroIds(List<StoredSlot> slots) {
        Set<Long> out = new LinkedHashSet<>();
        for (StoredSlot s : slots) {
            if (STATUS_IN_PROGRESS.equals(s.status) && s.heroInstanceIds != null) {
                out.addAll(s.heroInstanceIds);
            }
        }
        return out;
    }

    private static List<Long> sanitizeHeroIds(List<Long> raw) {
        if (raw == null || raw.isEmpty()) return List.of();
        LinkedHashSet<Long> dedup = new LinkedHashSet<>();
        for (Long id : raw) {
            if (id != null && id > 0) dedup.add(id);
        }
        return List.copyOf(dedup);
    }

    private StoredSlot findSlot(List<StoredSlot> slots, int slotId) {
        return slots.stream()
                .filter(s -> s.slotId == slotId)
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy nhiệm vụ #" + slotId + "."));
    }

    private MissionDef requireMission(int missionId) {
        MissionDef def = catalog.getMission(missionId);
        if (def == null) {
            throw new IllegalStateException("Dữ liệu nhiệm vụ #" + missionId + " không tồn tại.");
        }
        return def;
    }

    private List<StoredSlot> parseSlots(String json) {
        if (json == null || json.isBlank()) return new ArrayList<>();
        try {
            List<StoredSlot> list = mapper.readValue(json, SLOT_LIST_TYPE);
            return list == null ? new ArrayList<>() : new ArrayList<>(list);
        } catch (Exception ex) {
            return new ArrayList<>();
        }
    }

    private String writeSlots(List<StoredSlot> slots) {
        try {
            return mapper.writeValueAsString(slots);
        } catch (Exception ex) {
            throw new IllegalStateException("Không thể lưu trạng thái Thám Hiểm.", ex);
        }
    }
}
