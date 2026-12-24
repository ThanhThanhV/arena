package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.StageClear;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalPveCatalog;
import com.academy.arena.domain.catalog.OriginalPveCatalog.Instance;
import com.academy.arena.domain.catalog.OriginalPveCatalog.TowerFloor;
import com.academy.arena.domain.entity.OriginalPveState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.repository.OriginalPveStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.TreeMap;

/**
 * PvE gốc:
 * <ul>
 *   <li><b>Tháp Vô Tận</b> (tower_pb, TAB_ClimbTower Type 1): khiêu chiến tầng tower_process+1 (không giới hạn lượt),
 *       thắng nhận FirstDrop; càn quét tầng cao nhất đã qua nhận ResDrop — miễn phí TAB_Vip 10021 (2/ngày),
 *       mua thêm TAB_Vip 10022 (3/ngày) giá TAB_PurchaseTimes[1] = 20/30/30/40/40/50 KC; thưởng mốc
 *       TAB_StageClear Type 2 (Param = tầng).</li>
 *   <li><b>Phó bản ngày</b> (instance_pb, TAB_Instance): 6 loại × 9 độ khó; khiêu chiến độ khó ≤ cao nhất đã qua + 1,
 *       càn quét độ khó cao nhất; mỗi loại TAB_Vip 10031 = 2 lượt/ngày, mua TAB_Vip 10032 (VIP0 = 0) giá
 *       TAB_PurchaseTimes[loại+2] (loại 6 dùng [20]). Thắng/càn quét nhận ResDrop.</li>
 * </ul>
 * QUY ƯỚC: lượt Phó bản chỉ trừ khi thắng (thua không mất lượt); VIP = 0.
 */
@Service
public class OriginalPveService {

    public static final int STAGE_CLEAR_TYPE_TOWER = 2;

    public record ItemDto(int itemId, String name, int quality, long icon, long count) { }

    public record MonsterDto(long monsterId, String name, int level, int position, long shapeId, int race, long fightValue) { }

    public record FloorDto(int floor, String name, long fightValueRecommend, long fightValue, boolean cleared,
                           boolean current, List<MonsterDto> monsters, List<ItemDto> firstReward, List<ItemDto> sweepReward) { }

    public record StageClearDto(int rewardIndex, int param, String description, List<ItemDto> reward, boolean claimed,
                                boolean claimable) { }

    public record TowerDto(int floor, int maxFloor, int freeSweepLeft, int buySweepLeft, long nextSweepCost,
                           List<FloorDto> floors, List<StageClearDto> stageClear) { }

    public record InstanceLevelDto(int id, String name, int difficulty, int difficultyIcon, long fightValueRecommend,
                                   boolean cleared, boolean unlocked, List<MonsterDto> monsters, List<ItemDto> reward) { }

    public record InstanceTypeDto(int type, String typeName, int maxDifficulty, int freeLeft, int buyLeft, long nextCost,
                                  List<InstanceLevelDto> levels) { }

    public record BattleResultDto(BattleReportDto battle, boolean victory, List<GrantedItem> award, int floor) { }

    public record AwardDto(List<GrantedItem> award, long cost) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalPveStateRepository stateRepo;
    private final OriginalPveCatalog pve;
    private final OriginalCampaignCatalog campaign;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final OriginalMonsterBattleService battles;
    private final ObjectMapper mapper;
    private OriginalMissionService missionService;
    private OriginalVideoService videoService;

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) {
        this.videoService = videoService;
    }
    private OriginalVipService vipService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setVipService(OriginalVipService vipService) {
        this.vipService = vipService;
    }

    private int instanceBuyLimit(Long playerId) {
        return vipService != null ? vipService.getInstanceBuyLimit(playerId) : pve.vip0().instanceBuy();
    }

    public OriginalPveService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo,
                              OriginalPveStateRepository stateRepo, OriginalPveCatalog pve,
                              OriginalCampaignCatalog campaign, OriginalItemCatalog items, OriginalDropService drops,
                              OriginalRewardService rewards, OriginalMonsterBattleService battles, ObjectMapper mapper) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.pve = pve;
        this.campaign = campaign;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.battles = battles;
        this.mapper = mapper;
    }

    // ------------------------------------------------------------------ helpers

    private PlayerProfile locked() {
        return bootstrap.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalPveState stateOf(Long playerId) {
        OriginalPveState st = stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalPveState s = new OriginalPveState();
            s.setPlayerId(playerId);
            return s;
        });
        LocalDate today = GameTime.today();
        if (!today.equals(st.getResetDate())) {
            st.setResetDate(today);
            st.setTowerFreeUsed(0);
            st.setTowerBuyUsed(0);
            Map<Integer, int[]> inst = readInstances(st);
            inst.values().forEach(v -> { v[1] = 0; v[2] = 0; });
            writeInstances(st, inst);
            st.setPurCount(pve.purgatoryConfig().freeSweep());
            st.setPurBought(0);
        }
        return st;
    }

    private Map<Integer, int[]> readInstances(OriginalPveState st) {
        try {
            Map<Integer, int[]> m = mapper.readValue(st.getInstances() == null ? "{}" : st.getInstances(),
                    new TypeReference<TreeMap<Integer, int[]>>() { });
            return new TreeMap<>(m);
        } catch (Exception e) {
            return new TreeMap<>();
        }
    }

    private void writeInstances(OriginalPveState st, Map<Integer, int[]> m) {
        try {
            st.setInstances(mapper.writeValueAsString(m));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private List<ItemDto> itemDtos(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            var it = items.get(s.itemId());
            return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 0 : it.quality(),
                    it == null ? s.itemId() : it.icon(), s.count());
        }).toList();
    }

    private List<MonsterDto> monsters(List<MonsterSpawn> spawns) {
        List<MonsterDto> out = new ArrayList<>();
        for (MonsterSpawn s : spawns) {
            Monster m = pve.monster(s.monsterId());
            if (m != null) out.add(new MonsterDto(m.id(), m.name(), m.level(), s.position(), m.shapeId(), m.race(), m.fightValue()));
        }
        return out;
    }

    private static long price(List<Integer> list, int used) {
        if (list.isEmpty()) return 0;
        return list.get(Math.max(0, Math.min(list.size() - 1, used)));
    }

    // ------------------------------------------------------------------ Tháp Vô Tận

    @Transactional
    public TowerDto tower() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalPveState st = stateOf(p.getId());
        stateRepo.save(st);
        return towerDto(st);
    }

    private TowerDto towerDto(OriginalPveState st) {
        var v = pve.vip0();
        int floor = st.getTowerFloor();
        List<FloorDto> floors = new ArrayList<>();
        // client gốc hiện các tầng 1..max(tower_process+2, 3); trả thêm vài tầng đã qua gần nhất
        int from = Math.max(1, floor - 2);
        int to = Math.min(pve.maxFloor(), Math.max(floor + 2, 3));
        for (int f = from; f <= to; f++) {
            TowerFloor t = pve.floor(f);
            if (t == null) continue;
            List<MonsterDto> mons = monsters(t.monsters());
            floors.add(new FloorDto(f, t.name(), t.fightValueRecommend(), mons.stream().mapToLong(MonsterDto::fightValue).sum(),
                    f <= floor, f == floor + 1, mons, itemDtos(drops.preview(t.firstDrop())), itemDtos(drops.preview(t.resDrop()))));
        }
        List<StageClearDto> sc = new ArrayList<>();
        for (StageClear s : campaign.stageClear(STAGE_CLEAR_TYPE_TOWER)) {
            boolean claimed = s.rewardIndex() <= st.getTowerStageClearIndex();
            sc.add(new StageClearDto(s.rewardIndex(), s.param(), s.description(),
                    itemDtos(s.reward().stream().map(a -> new ItemStack(a[0], a[1])).toList()), claimed,
                    !claimed && s.rewardIndex() == st.getTowerStageClearIndex() + 1 && floor >= s.param()));
        }
        int freeLeft = Math.max(0, v.towerFreeSweep() - st.getTowerFreeUsed());
        int buyLeft = Math.max(0, v.towerBuySweep() - st.getTowerBuyUsed());
        long cost = freeLeft > 0 ? 0 : buyLeft > 0 ? price(pve.towerSweepPrice(), st.getTowerBuyUsed()) : -1;
        return new TowerDto(floor, pve.maxFloor(), freeLeft, buyLeft, cost, floors, sc);
    }

    /** MSG_TOWER_CHALLENGE_REQ — đánh tầng tower_process + 1. */
    @Transactional
    public BattleResultDto towerChallenge() {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        int target = st.getTowerFloor() + 1;
        TowerFloor t = pve.floor(target);
        if (t == null) throw new IllegalStateException("Đã vượt toàn bộ " + pve.maxFloor() + " tầng Tháp Vô Tận.");
        long seed = System.nanoTime() ^ ((long) target << 20);
        BattleReportDto sim = battles.fight(p, t.monsters(), pve::monster, pve::skill, target, "T" + target,
                "Tháp Vô Tận • " + t.name(), t.fightGround(), false, seed);
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            st.setTowerFloor(target);
            award = rewards.grant(p, drops.roll(t.firstDrop(), new Random(seed))).items();
            playerRepo.save(p);
            if (missionService != null) {
                missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TOWER, 1);
            }
        }
        stateRepo.save(st);
        if (videoService != null) {
            videoService.recordBattle(p, "TOWER", "Tháp Vô Tận • " + t.name(), t.name(), sim);
        }
        return new BattleResultDto(sim, sim.victory(), award, st.getTowerFloor());
    }

    /** MSG_TOWER_FASTCHALLENGE_REQ — càn quét tầng cao nhất đã qua (ResDrop). */
    @Transactional
    public AwardDto towerSweep() {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        if (st.getTowerFloor() <= 0) throw new IllegalStateException("Cần vượt ít nhất 1 tầng để càn quét.");
        var v = pve.vip0();
        long cost = 0;
        if (st.getTowerFreeUsed() < v.towerFreeSweep()) {
            st.setTowerFreeUsed(st.getTowerFreeUsed() + 1);
        } else if (st.getTowerBuyUsed() < v.towerBuySweep()) {
            cost = price(pve.towerSweepPrice(), st.getTowerBuyUsed());
            if (p.getGems() < cost) throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + ").");
            p.setGems(p.getGems() - cost);
            st.setTowerBuyUsed(st.getTowerBuyUsed() + 1);
        } else {
            throw new IllegalStateException("Đã hết lượt càn quét hôm nay.");
        }
        TowerFloor t = pve.floor(st.getTowerFloor());
        List<GrantedItem> award = rewards.grant(p, drops.roll(t.resDrop(), new Random(System.nanoTime()))).items();
        playerRepo.save(p);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TOWER, 1);
        }
        return new AwardDto(award, cost);
    }

    /** Thưởng mốc tầng TAB_StageClear Type 2 — nhận lần lượt. */
    @Transactional
    public AwardDto towerStageClear() {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        StageClear next = campaign.stageClear(STAGE_CLEAR_TYPE_TOWER).stream()
                .filter(s -> s.rewardIndex() == st.getTowerStageClearIndex() + 1).findFirst()
                .orElseThrow(() -> new IllegalStateException("Đã nhận hết thưởng mốc tháp."));
        if (st.getTowerFloor() < next.param()) throw new IllegalStateException("Cần vượt tầng " + next.param() + ".");
        List<GrantedItem> award = rewards.grant(p, next.reward().stream().map(a -> new ItemStack(a[0], a[1])).toList()).items();
        st.setTowerStageClearIndex(next.rewardIndex());
        playerRepo.save(p);
        stateRepo.save(st);
        return new AwardDto(award, 0);
    }

    // ------------------------------------------------------------------ Phó bản ngày

    @Transactional
    public List<InstanceTypeDto> instances() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalPveState st = stateOf(p.getId());
        stateRepo.save(st);
        Map<Integer, int[]> inst = readInstances(st);
        List<InstanceTypeDto> out = new ArrayList<>();
        for (int type : pve.instanceTypes()) out.add(instanceDto(p.getId(), type, inst.getOrDefault(type, new int[3])));
        return out;
    }

    private InstanceTypeDto instanceDto(Long playerId, int type, int[] s) {
        var v = pve.vip0();
        int buyLimit = instanceBuyLimit(playerId);
        List<Instance> levels = pve.instances(type);
        List<InstanceLevelDto> lv = levels.stream().map(i -> new InstanceLevelDto(i.id(), i.name(), i.difficulty(),
                i.difficultyIcon(), i.fightValueRecommend(), i.difficulty() <= s[0], i.difficulty() <= s[0] + 1,
                monsters(i.monsters()), itemDtos(drops.preview(i.resDrop())))).toList();
        int freeLeft = Math.max(0, v.instanceFree() - s[1]);
        int buyLeft = Math.max(0, buyLimit - s[2]);
        long cost = freeLeft > 0 ? 0 : buyLeft > 0 ? price(pve.instancePrice(type), s[2]) : -1;
        return new InstanceTypeDto(type, levels.isEmpty() ? "" : levels.get(0).typeName(), s[0], freeLeft, buyLeft, cost, lv);
    }

    /** Trừ 1 lượt (miễn phí trước, sau đó mua); trả về giá KC đã trả. */
    private long useInstanceCount(PlayerProfile p, int type, int[] s) {
        var v = pve.vip0();
        int buyLimit = instanceBuyLimit(p.getId());
        if (s[1] < v.instanceFree()) {
            s[1]++;
            return 0;
        }
        if (s[2] < buyLimit) {
            long cost = price(pve.instancePrice(type), s[2]);
            if (p.getGems() < cost) throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + ").");
            p.setGems(p.getGems() - cost);
            s[2]++;
            return cost;
        }
        throw new IllegalStateException("Đã hết lượt Phó bản này hôm nay.");
    }

    private void requireCount(Long playerId, int type, int[] s) {
        var v = pve.vip0();
        int buyLimit = instanceBuyLimit(playerId);
        if (s[1] >= v.instanceFree() && s[2] >= buyLimit) throw new IllegalStateException("Đã hết lượt Phó bản này hôm nay.");
    }

    /** MSG_INSTANCE_CHALLENGE_REQ(instancetype, difficulty). */
    @Transactional
    public BattleResultDto instanceChallenge(int type, int difficulty) {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        Map<Integer, int[]> inst = readInstances(st);
        int[] s = inst.computeIfAbsent(type, k -> new int[3]);
        Instance lv = pve.instances(type).stream().filter(i -> i.difficulty() == difficulty).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không có Phó bản loại " + type + " độ khó " + difficulty));
        if (difficulty > s[0] + 1) throw new IllegalStateException("Cần vượt độ khó trước.");
        requireCount(p.getId(), type, s);
        long seed = System.nanoTime() ^ lv.id();
        BattleReportDto sim = battles.fight(p, lv.monsters(), pve::monster, pve::skill, lv.id(), "I" + lv.id(),
                lv.typeName() + " • " + lv.name(), lv.fightGround(), false, seed);
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            useInstanceCount(p, type, s);
            s[0] = Math.max(s[0], difficulty);
            award = rewards.grant(p, drops.roll(lv.resDrop(), new Random(seed))).items();
            playerRepo.save(p);
            if (missionService != null) {
                missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_DAILY_INSTANCE, 1);
                if (type == 1) missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_GOLD_INSTANCE, 1);
                if (type == 2) missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_EXP_INSTANCE, 1);
            }
        }
        writeInstances(st, inst);
        stateRepo.save(st);
        if (videoService != null) {
            videoService.recordBattle(p, "INSTANCE", lv.typeName() + " • " + lv.name(), lv.name(), sim);
        }
        return new BattleResultDto(sim, sim.victory(), award, s[0]);
    }

    /** MSG_INSTANCE_AUTOCHALLENGE_REQ(instancetype, difficulty, all) — càn quét độ khó cao nhất đã qua (hoặc độ khó chỉ định ≤ cao nhất). */
    @Transactional
    public AwardDto instanceSweep(int type, boolean all) {
        return instanceSweep(type, all, null);
    }

    @Transactional
    public AwardDto instanceSweep(int type, boolean all, Integer difficulty) {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        Map<Integer, int[]> inst = readInstances(st);
        List<ItemStack> loot = new ArrayList<>();
        long cost = 0;
        List<Integer> types = all ? pve.instanceTypes() : List.of(type);
        Random rng = new Random(System.nanoTime());
        int totalSweeps = 0;
        int goldSweeps = 0;
        int expSweeps = 0;
        for (int t : types) {
            int[] s = inst.computeIfAbsent(t, k -> new int[3]);
            if (s[0] <= 0) {
                if (all) continue;
                throw new IllegalStateException("Cần vượt Phó bản này ít nhất 1 lần để càn quét.");
            }
            int targetDiff = (!all && difficulty != null) ? difficulty : s[0];
            if (targetDiff < 1 || targetDiff > s[0]) {
                throw new IllegalStateException("Cần vượt độ khó " + targetDiff + " trước khi càn quét.");
            }
            var v = pve.vip0();
            int times = all ? Math.max(0, v.instanceFree() - s[1]) : 1;
            for (int i = 0; i < times; i++) {
                cost += useInstanceCount(p, t, s);
                int diff = targetDiff;
                Instance lv = pve.instances(t).stream().filter(x -> x.difficulty() == diff).findFirst()
                        .orElseThrow(() -> new IllegalArgumentException("Không có Phó bản loại " + t + " độ khó " + diff));
                loot = OriginalDropService.merge(loot, drops.roll(lv.resDrop(), rng));
                totalSweeps++;
                if (t == 1) goldSweeps++;
                if (t == 2) expSweeps++;
            }
        }
        if (loot.isEmpty()) throw new IllegalStateException("Không có Phó bản nào để càn quét.");
        List<GrantedItem> award = rewards.grant(p, loot).items();
        writeInstances(st, inst);
        playerRepo.save(p);
        stateRepo.save(st);
        if (missionService != null && totalSweeps > 0) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_DAILY_INSTANCE, totalSweeps);
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_GOLD_INSTANCE, goldSweeps);
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_EXP_INSTANCE, expSweeps);
        }
        return new AwardDto(award, cost);
    }

    // ------------------------------------------------------------------ Cung Hades (TOWER_PURGATORY_*)

    public record PurLayerDto(int layer, String name, boolean master, int stars, boolean cleared, boolean current,
                              long recommend, List<String> starConditions, List<MonsterDto> monsters,
                              List<ItemDto> firstReward, List<ItemDto> sweepReward) { }

    public record PurStarRewardDto(int type, int index, int star, boolean claimed, boolean claimable, List<ItemDto> reward) { }

    public record PurgatoryDto(boolean open, int openTowerFloor, int layer, int maxLayer, int count, int buyLeft,
                               long nextBuyCost, int totalStars, int masterStars, List<PurLayerDto> layers,
                               List<PurStarRewardDto> starRewards, List<PurLayerDto> incompleteLayers) {
        public PurgatoryDto(boolean open, int openTowerFloor, int layer, int maxLayer, int count, int buyLeft,
                            long nextBuyCost, int totalStars, int masterStars, List<PurLayerDto> layers,
                            List<PurStarRewardDto> starRewards) {
            this(open, openTowerFloor, layer, maxLayer, count, buyLeft, nextBuyCost, totalStars, masterStars,
                    layers, starRewards, List.of());
        }
    }

    public record PurBattleDto(BattleReportDto battle, boolean victory, int stars, List<String> starResults,
                               List<GrantedItem> award, int layer) { }

    private Map<Integer, Integer> purStars(OriginalPveState st) {
        try {
            return new TreeMap<>(mapper.readValue(st.getPurStars() == null ? "{}" : st.getPurStars(),
                    new TypeReference<TreeMap<Integer, Integer>>() { }));
        } catch (Exception e) {
            return new TreeMap<>();
        }
    }

    private Map<Integer, List<Integer>> purClaimed(OriginalPveState st) {
        try {
            return new TreeMap<>(mapper.readValue(st.getPurClaimed() == null ? "{}" : st.getPurClaimed(),
                    new TypeReference<TreeMap<Integer, List<Integer>>>() { }));
        } catch (Exception e) {
            return new TreeMap<>();
        }
    }

    private String json(Object o) {
        try {
            return mapper.writeValueAsString(o);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private void requirePurgatoryOpen(OriginalPveState st) {
        int need = pve.purgatoryConfig().openTowerFloor();
        if (st.getTowerFloor() < need) throw new IllegalStateException("Cung Hades mở khi vượt " + need + " tầng Tháp Vô Tận.");
    }

    /** Chữ của một mục tiêu sao TAB_PurgatoryTask. */
    public String starTaskText(int taskId) {
        return taskText(taskId);
    }

    private String taskText(int taskId) {
        var t = pve.purgatoryTask(taskId);
        if (t == null) return "#" + taskId;
        return t.description().contains("%s") ? t.description().replace("%s", String.valueOf(t.progress())) : t.description();
    }

    @Transactional
    public PurgatoryDto purgatory() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        OriginalPveState st = stateOf(p.getId());
        stateRepo.save(st);
        var cfg = pve.purgatoryConfig();
        Map<Integer, Integer> stars = purStars(st);
        int total = stars.values().stream().mapToInt(Integer::intValue).sum();
        List<PurLayerDto> layers = new ArrayList<>();
        int cur = st.getPurLayer();
        for (int l = Math.max(1, cur - 2); l <= Math.min(pve.purgatoryMaxLayer(), Math.max(cur + 3, 4)); l++) {
            var pl = pve.purgatoryLayer(l);
            if (pl == null) continue;
            layers.add(new PurLayerDto(l, pl.name(), pl.master(), stars.getOrDefault(l, 0), l <= cur, l == cur + 1,
                    pl.recommend(), pl.starTasks().stream().map(this::taskText).toList(), monsters(pl.monsters()),
                    itemDtos(drops.preview(pl.firstDrop())), itemDtos(drops.preview(pl.resDrop()))));
        }
        Map<Integer, List<Integer>> claimed = purClaimed(st);
        List<PurStarRewardDto> rewardsDto = new ArrayList<>();
        for (int type = 1; type <= 2; type++) {
            for (var r : pve.purgatoryRewards(type)) {
                boolean c = claimed.getOrDefault(type, List.of()).contains(r.index());
                rewardsDto.add(new PurStarRewardDto(type, r.index(), r.star(), c, !c && total >= r.star(),
                        itemDtos(drops.preview(r.dropId()))));
            }
        }
        List<PurLayerDto> incompleteLayers = new ArrayList<>();
        for (int l = 1; l <= cur; l++) {
            int stCount = stars.getOrDefault(l, 0);
            if (stCount >= 1 && stCount < 3) {
                var pl = pve.purgatoryLayer(l);
                if (pl == null) continue;
                incompleteLayers.add(new PurLayerDto(l, pl.name(), pl.master(), stCount, true, false,
                        pl.recommend(), pl.starTasks().stream().map(this::taskText).toList(), monsters(pl.monsters()),
                        itemDtos(drops.preview(pl.firstDrop())), itemDtos(drops.preview(pl.resDrop()))));
            }
        }
        int buyLeft = Math.max(0, cfg.buySweep() - st.getPurBought());
        return new PurgatoryDto(st.getTowerFloor() >= cfg.openTowerFloor(), cfg.openTowerFloor(), cur,
                pve.purgatoryMaxLayer(), st.getPurCount(), buyLeft,
                buyLeft > 0 ? price(pve.towerSweepPrice(), st.getPurBought()) : -1, total, cfg.masterStars(), layers,
                rewardsDto, incompleteLayers);
    }

    /** MSG_TOWER_PURGATORY_CHALLENGE_REQ(layer) — tầng mới (curlayer+1) hoặc đánh lại tầng đã qua để lấy thêm sao. */
    @Transactional
    public PurBattleDto purgatoryChallenge(int layer) {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        requirePurgatoryOpen(st);
        if (layer < 1 || layer > st.getPurLayer() + 1) throw new IllegalStateException("Cần vượt tầng trước.");
        var pl = pve.purgatoryLayer(layer);
        if (pl == null) throw new IllegalArgumentException("Không có tầng " + layer + ".");
        long seed = System.nanoTime() ^ ((long) layer << 24);
        BattleReportDto sim = battles.fight(p, pl.monsters(), pve::monster, pve::skill, layer, "H" + layer,
                "Cung Hades • " + pl.name(), pl.fightGround(), pl.master(), seed);
        List<String> results = new ArrayList<>();
        int stars = 0;
        for (int taskId : pl.starTasks()) {
            boolean ok = sim.victory() && starTaskMet(taskId, sim, p);
            results.add((ok ? "★ " : "☆ ") + taskText(taskId));
            if (ok) stars++;
        }
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            if (layer == st.getPurLayer() + 1) {
                st.setPurLayer(layer);
                award = rewards.grant(p, drops.roll(pl.firstDrop(), new Random(seed))).items();
                playerRepo.save(p);
            }
            Map<Integer, Integer> all = purStars(st);
            all.merge(layer, stars, Math::max);
            st.setPurStars(json(all));
            if (missionService != null) {
                missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TOWER, 1);
            }
        }
        stateRepo.save(st);
        if (videoService != null) {
            videoService.recordBattle(p, "TOWER", "Cung Hades • " + pl.name(), "Hades Tầng " + layer, sim);
        }
        return new PurBattleDto(sim, sim.victory(), stars, results, award, st.getPurLayer());
    }

    /** Kiểm tra điều kiện sao TAB_PurgatoryTask trên kết quả trận. */
    public boolean starTaskMet(int taskId, BattleReportDto sim, PlayerProfile p) {
        var t = pve.purgatoryTask(taskId);
        if (t == null) return false;
        var mine = sim.initialUnits().stream().filter(u -> u.playerSide()).toList();
        switch (t.type()) {
            case 1:
                return sim.victory();
            case 20:
                return sim.totalRounds() <= t.progress();
            case 22:
                return p.getFormationPattern() != null && p.getFormationPattern().getOriginalArrangementId() == t.progress();
            case 21:
            case 23: {
                Map<String, Long> hp = new java.util.HashMap<>();
                mine.forEach(u -> hp.put(u.unitId(), u.maxHp()));
                for (var ev : sim.events()) {
                    if (ev.targetUnitId() != null && hp.containsKey(ev.targetUnitId())) hp.put(ev.targetUnitId(), ev.targetHpAfter());
                }
                if (t.type() == 23) return hp.values().stream().allMatch(v -> v > 0);
                long max = mine.stream().mapToLong(u -> u.maxHp()).sum();
                long left = hp.values().stream().mapToLong(v -> Math.max(0, v)).sum();
                return max > 0 && left * 100 >= max * (long) t.progress();
            }
            default: {
                if (t.heroNumber().isEmpty()) return false;
                for (int[] h : t.heroNumber()) {
                    long n = mine.stream().filter(u -> h[0] == 1 ? raceOf(u.faction()) == h[1] : typeOf(u.role()) == h[1]).count();
                    boolean ok = h[3] == 2 ? n <= h[2] : n >= h[2];
                    if (!ok) return false;
                }
                return true;
            }
        }
    }

    private static int raceOf(com.academy.arena.domain.enums.Faction f) {
        return switch (f) {
            case SCIENCE -> 1;
            case MAGIC -> 2;
            case COMBAT -> 3;
            case DIVINE -> 4;
            case DEMON -> 5;
            default -> 6;
        };
    }

    private static int typeOf(com.academy.arena.domain.enums.HeroRole r) {
        return switch (r) {
            case DPS -> 1;
            case CONTROL -> 2;
            case TANK -> 3;
            case SUPPORT -> 4;
            default -> 0;
        };
    }

    /** MSG_TOWER_PURGATORY_AUTO_REQ — càn quét tầng cao nhất (ResDrop), tốn 1 lượt. */
    @Transactional
    public AwardDto purgatorySweep() {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        requirePurgatoryOpen(st);
        if (st.getPurLayer() <= 0) throw new IllegalStateException("Cần vượt ít nhất 1 tầng Cung Hades.");
        if (purStars(st).getOrDefault(st.getPurLayer(), 0) < 3) {
            throw new IllegalStateException("Cần đạt 3 sao ở tầng " + st.getPurLayer() + " Cung Hades để càn quét.");
        }
        if (st.getPurCount() <= 0) throw new IllegalStateException("Đã hết lượt càn quét Cung Hades.");
        var pl = pve.purgatoryLayer(st.getPurLayer());
        List<GrantedItem> award = rewards.grant(p, drops.roll(pl.resDrop(), new Random(System.nanoTime()))).items();
        st.setPurCount(st.getPurCount() - 1);
        playerRepo.save(p);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(p.getId(), OriginalMissionService.TYPE_TOWER, 1);
        }
        return new AwardDto(award, 0);
    }

    /** MSG_TOWER_PURGATORY_BUY_REQ — mua thêm 1 lượt (TAB_Vip 90012, giá TAB_PurchaseTimes[1]). */
    @Transactional
    public AwardDto purgatoryBuy() {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        requirePurgatoryOpen(st);
        if (st.getPurBought() >= pve.purgatoryConfig().buySweep()) throw new IllegalStateException("Đã hết lượt mua hôm nay.");
        long cost = price(pve.towerSweepPrice(), st.getPurBought());
        if (p.getGems() < cost) throw new IllegalStateException("Không đủ Kim Cương (cần " + cost + ").");
        p.setGems(p.getGems() - cost);
        st.setPurBought(st.getPurBought() + 1);
        st.setPurCount(st.getPurCount() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new AwardDto(List.of(), cost);
    }

    /** MSG_TOWER_PURGATORY_GETTASK_REQ(type, index) — thưởng theo tổng sao (TAB_PurgatoryPrice). */
    @Transactional
    public AwardDto purgatoryStarReward(int type, int index) {
        PlayerProfile p = locked();
        OriginalPveState st = stateOf(p.getId());
        var r = pve.purgatoryRewards(type).stream().filter(x -> x.index() == index).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không có mốc sao " + type + "/" + index));
        Map<Integer, List<Integer>> claimed = purClaimed(st);
        List<Integer> list = new ArrayList<>(claimed.getOrDefault(type, List.of()));
        if (list.contains(index)) throw new IllegalStateException("Đã nhận mốc sao này.");
        int total = purStars(st).values().stream().mapToInt(Integer::intValue).sum();
        if (total < r.star()) throw new IllegalStateException("Cần " + r.star() + " sao (hiện có " + total + ").");
        List<GrantedItem> award = rewards.grant(p, drops.roll(r.dropId(), new Random(System.nanoTime()))).items();
        list.add(index);
        claimed.put(type, list);
        st.setPurClaimed(json(claimed));
        playerRepo.save(p);
        stateRepo.save(st);
        return new AwardDto(award, 0);
    }
}
