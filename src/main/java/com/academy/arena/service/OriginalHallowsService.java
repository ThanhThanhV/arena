package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHallowsCatalog;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.AdvDef;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.LevelDef;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.MissionDef;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.Pair;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.RuleDef;
import com.academy.arena.domain.catalog.OriginalHallowsCatalog.StrongDef;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalHallowsState;
import com.academy.arena.domain.entity.OriginalItemStack;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHallowsDtos.AttrBonusDto;
import com.academy.arena.dto.OriginalHallowsDtos.CostItemDto;
import com.academy.arena.dto.OriginalHallowsDtos.HallowDetailDto;
import com.academy.arena.dto.OriginalHallowsDtos.HallowsActionResultDto;
import com.academy.arena.dto.OriginalHallowsDtos.HallowsOverviewDto;
import com.academy.arena.dto.OriginalHallowsDtos.MissionItemDto;
import com.academy.arena.repository.OriginalHallowsStateRepository;
import com.academy.arena.repository.OriginalItemStackRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * E2 — Hệ thống Thánh Đường / Thánh Văn gốc (hallow_pb / TAB_Hallows* / UIMyHeroSacristy).
 * <p>QUY ƯỚC Q18:
 * <ul>
 *   <li>Cả 6 Thánh Văn gốc (Khoa Học 1, Ma Pháp 2, Chiến Đấu 3, Thần Minh 4, Ác Ma 5, Hỗn Loạn 7) mở sẵn ở Lv.1
 *       để người chơi bồi dưỡng ngay không cần chờ khóa điều kiện phụ.</li>
 *   <li>Hỗ trợ đủ 4 trục nâng cấp chuẩn APK: Tăng cấp ({@code TAB_HallowsLevel}), Tiến bậc/Sao ({@code TAB_HallowsAdv}),
 *       Cường hóa ({@code TAB_HallowStrengthen}), Nhiệm vụ mốc ({@code TAB_HallowsMisson}) & Cài lại Tiến bậc (200 KC, hoàn 100% nguyên liệu).</li>
 *   <li>Toàn bộ thuộc tính cộng dồn thật vào chiến đấu & Lực chiến qua {@link CombatTeamBuilderService} cho anh hùng đúng hệ.</li>
 *   <li>Chế độ dev/test ({@code academy.dev.keep-resources} hoặc {@code academy.starter.test-mode}) cấp sẵn nguyên liệu Thánh Văn ({@code 1025..1031}, {@code 1154..1159}) để kiểm thử mọi bậc.</li>
 * </ul>
 */
@Service
public class OriginalHallowsService {

    public static final long RESET_ADVANCE_GEMS = 200L;
    private static final int[] DEV_MAT_IDS = {1025, 1026, 1027, 1028, 1029, 1030, 1031, 1154, 1155, 1156, 1157, 1158, 1159};

    private static final TypeReference<Map<Integer, HallowEntry>> ENTRY_MAP_TYPE = new TypeReference<>() { };
    private static final TypeReference<Set<Integer>> INT_SET_TYPE = new TypeReference<>() { };

    public record HallowsCombatBonus(
            long flatHp,
            long flatAtk,
            int flatSpd,
            double hpPct,
            double atkPct
    ) {
        public boolean isEmpty() {
            return flatHp == 0 && flatAtk == 0 && flatSpd == 0 && hpPct == 0.0 && atkPct == 0.0;
        }
    }

    public static class HallowEntry {
        public int lv = 1;
        public int exp = 0;
        public int advIndex = 0;
        public int strongLv = 0;
        public long spent1030 = 0L;
        public long spent1031 = 0L;
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHallowsStateRepository stateRepo;
    private final OriginalItemStackRepository stackRepo;
    private final OriginalHallowsCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;
    private final ObjectMapper mapper;
    private final boolean devKeepResources;
    private final boolean starterTestMode;

    public OriginalHallowsService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHallowsStateRepository stateRepo,
            OriginalItemStackRepository stackRepo,
            OriginalHallowsCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewardService,
            ObjectMapper mapper,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources,
            @Value("${academy.starter.test-mode:false}") boolean starterTestMode) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.stackRepo = stackRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
        this.mapper = mapper;
        this.devKeepResources = devKeepResources;
        this.starterTestMode = starterTestMode;
    }

    @Transactional
    public HallowsOverviewDto getOverview() {
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        return buildOverview(me, st);
    }

    @Transactional
    public HallowsActionResultDto levelUp(int race) {
        requireRule(race);
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        HallowEntry e = map.computeIfAbsent(race, k -> new HallowEntry());

        List<LevelDef> levels = catalog.getLevels(race);
        LevelDef curDef = findLevel(levels, e.lv);
        if (curDef == null || curDef.maxExp() <= 0 || curDef.cost().isEmpty() || e.lv >= maxLevel(levels)) {
            throw new IllegalStateException("Thánh Văn đã đạt cấp tối đa.");
        }

        consumeCosts(me, curDef.cost());
        e.exp += Math.max(1, curDef.stepExp());
        boolean leveled = false;
        if (e.exp >= curDef.maxExp()) {
            e.exp = 0;
            e.lv += 1;
            leveled = true;
        }

        st.setEntriesJson(writeJson(map));
        playerRepo.save(me);
        stateRepo.save(st);

        String name = catalog.getRule(race).name();
        String msg = leveled
                ? name + " đã tăng lên Lv." + e.lv + "!"
                : "Đã truyền năng lượng vào " + name + " (" + e.exp + "/" + curDef.maxExp() + ")!";
        return new HallowsActionResultDto(msg, leveled, buildOverview(me, st));
    }

    @Transactional
    public HallowsActionResultDto advance(int race) {
        requireRule(race);
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        HallowEntry e = map.computeIfAbsent(race, k -> new HallowEntry());

        List<AdvDef> advs = catalog.getAdvances(race);
        if (e.advIndex >= advs.size() - 1) {
            throw new IllegalStateException("Thánh Văn đã đạt Tiến Bậc tối đa.");
        }
        AdvDef curDef = advs.get(e.advIndex);
        if (e.lv < curDef.needHallLv()) {
            throw new IllegalStateException("Cần Thánh Văn đạt Lv." + curDef.needHallLv() + " để Tiến Bậc (hiện Lv." + e.lv + ").");
        }
        if (curDef.cost().isEmpty()) {
            throw new IllegalStateException("Thánh Văn đã đạt Tiến Bậc tối đa.");
        }

        consumeCosts(me, curDef.cost());
        for (Pair p : curDef.cost()) {
            if (p.id() == 1030) e.spent1030 += p.val();
            if (p.id() == 1031) e.spent1031 += p.val();
        }
        e.advIndex += 1;
        AdvDef nextDef = advs.get(e.advIndex);

        st.setEntriesJson(writeJson(map));
        playerRepo.save(me);
        stateRepo.save(st);

        String name = catalog.getRule(race).name();
        return new HallowsActionResultDto(
                name + " Tiến Bậc thành công: Bậc " + nextDef.adv() + " • " + nextDef.star() + "★!",
                true,
                buildOverview(me, st)
        );
    }

    @Transactional
    public HallowsActionResultDto resetAdvance(int race) {
        requireRule(race);
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        HallowEntry e = map.computeIfAbsent(race, k -> new HallowEntry());
        if (e.advIndex <= 0) {
            throw new IllegalStateException("Thánh Văn chưa Tiến Bậc nên không cần cài lại.");
        }
        if (me.getGems() < RESET_ADVANCE_GEMS) {
            throw new IllegalStateException("Cần " + RESET_ADVANCE_GEMS + " Kim Cương để cài lại Tiến Bậc.");
        }
        me.setGems(me.getGems() - RESET_ADVANCE_GEMS);
        if (e.spent1030 > 0) addStack(me.getId(), 1030, e.spent1030);
        if (e.spent1031 > 0) addStack(me.getId(), 1031, e.spent1031);
        e.advIndex = 0;
        e.spent1030 = 0L;
        e.spent1031 = 0L;

        st.setEntriesJson(writeJson(map));
        playerRepo.save(me);
        stateRepo.save(st);

        return new HallowsActionResultDto(
                "Đã cài lại Tiến Bậc " + catalog.getRule(race).name() + " và hoàn trả 100% nguyên liệu!",
                false,
                buildOverview(me, st)
        );
    }

    @Transactional
    public HallowsActionResultDto strengthen(int race) {
        requireRule(race);
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        HallowEntry e = map.computeIfAbsent(race, k -> new HallowEntry());

        List<StrongDef> strongs = catalog.getStrengthens(race);
        StrongDef curDef = findStrong(strongs, e.strongLv);
        if (curDef == null || (curDef.cost().isEmpty() && curDef.extraCost().isEmpty()) || e.strongLv >= maxStrong(strongs)) {
            throw new IllegalStateException("Thánh Văn đã đạt cấp Cường Hóa tối đa.");
        }
        if (curDef.needHallLv() > 0 && e.lv < curDef.needHallLv()) {
            throw new IllegalStateException("Cần Thánh Văn đạt Lv." + curDef.needHallLv() + " để Cường Hóa tiếp.");
        }

        List<Pair> allCost = new ArrayList<>(curDef.cost());
        allCost.addAll(curDef.extraCost());
        consumeCosts(me, allCost);
        e.strongLv += 1;

        st.setEntriesJson(writeJson(map));
        playerRepo.save(me);
        stateRepo.save(st);

        return new HallowsActionResultDto(
                "Cường Hóa " + catalog.getRule(race).name() + " lên +" + e.strongLv + " thành công!",
                true,
                buildOverview(me, st)
        );
    }

    @Transactional
    public HallowsActionResultDto claimMission(int missionId) {
        MissionDef def = catalog.getMission(missionId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy mốc nhiệm vụ Thánh Văn #" + missionId + ".");
        }
        PlayerProfile me = lockMe();
        OriginalHallowsState st = loadOrInit(me);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        Set<Integer> claimed = parseClaimed(st.getClaimedMissionsJson());
        if (claimed.contains(missionId)) {
            throw new IllegalStateException("Bạn đã nhận phần thưởng mốc này rồi.");
        }
        HallowEntry e = map.getOrDefault(def.race(), new HallowEntry());
        if (e.lv < def.needLv()) {
            throw new IllegalStateException("Cần " + catalog.getRule(def.race()).name() + " đạt Lv." + def.needLv() + ".");
        }

        rewardService.grant(me, List.of(new ItemStack(def.rewardItemId(), def.rewardCount())));
        claimed.add(missionId);

        st.setClaimedMissionsJson(writeJson(claimed));
        playerRepo.save(me);
        stateRepo.save(st);

        String itemName = itemCatalog.name(def.rewardItemId());
        return new HallowsActionResultDto(
                "Nhận thưởng mốc Lv." + def.needLv() + ": " + itemName + " ×" + def.rewardCount() + "!",
                false,
                buildOverview(me, st)
        );
    }

    /**
     * Tính cộng dồn thuộc tính Thánh Văn cho 1 anh hùng thuộc hệ {@code heroRace} trong chiến đấu.
     * Gồm toàn bộ thuộc tính cấp/tiến bậc/cường hóa của đúng hệ + thuộc tính toàn đội từ cường hóa các hệ khác.
     */
    @Transactional(readOnly = true)
    public HallowsCombatBonus computeBonusForHeroRace(Long playerId, int heroRace) {
        if (playerId == null || heroRace <= 0) return new HallowsCombatBonus(0, 0, 0, 0.0, 0.0);
        OriginalHallowsState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return new HallowsCombatBonus(0, 0, 0, 0.0, 0.0);
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        Map<Integer, Long> acc = new LinkedHashMap<>();

        HallowEntry raceEntry = map.get(heroRace);
        if (raceEntry != null) {
            accumulateRaceAttrs(heroRace, raceEntry, acc);
        }
        // Cộng thuộc tính toàn đội (teamAttrs) từ cường hóa của mọi Thánh Văn
        for (var ent : map.entrySet()) {
            int r = ent.getKey();
            int sLv = ent.getValue().strongLv;
            if (sLv <= 0) continue;
            for (StrongDef sd : catalog.getStrengthens(r)) {
                if (sd.lv() > 0 && sd.lv() <= sLv) {
                    for (Pair p : sd.teamAttrs()) acc.merge(p.id(), p.val(), Long::sum);
                }
            }
        }

        long flatHp = acc.getOrDefault(6, 0L);
        long flatAtk = acc.getOrDefault(7, 0L);
        int flatSpd = (int) (acc.getOrDefault(5, 0L) + acc.getOrDefault(9, 0L));
        double hpPct = acc.getOrDefault(10, 0L) / 10000.0;
        double atkPct = acc.getOrDefault(11, 0L) / 10000.0;
        return new HallowsCombatBonus(flatHp, flatAtk, flatSpd, hpPct, atkPct);
    }

    // ------------------------------------------------------------------ Helpers

    private void accumulateRaceAttrs(int race, HallowEntry e, Map<Integer, Long> acc) {
        List<LevelDef> levels = catalog.getLevels(race);
        LevelDef lvDef = findLevel(levels, e.lv);
        if (lvDef != null) {
            for (Pair p : lvDef.attrs()) acc.merge(p.id(), p.val(), Long::sum);
            int steps = lvDef.stepExp() > 0 ? (e.exp / lvDef.stepExp()) : 0;
            if (steps > 0) {
                for (Pair p : lvDef.expAttrs()) acc.merge(p.id(), p.val() * steps, Long::sum);
            }
        }
        List<AdvDef> advs = catalog.getAdvances(race);
        int advLimit = Math.min(e.advIndex, advs.size() - 1);
        for (int i = 1; i <= advLimit; i++) {
            for (Pair p : advs.get(i).attrs()) acc.merge(p.id(), p.val(), Long::sum);
        }
        if (e.strongLv > 0) {
            for (StrongDef sd : catalog.getStrengthens(race)) {
                if (sd.lv() > 0 && sd.lv() <= e.strongLv) {
                    for (Pair p : sd.raceAttrs()) acc.merge(p.id(), p.val(), Long::sum);
                }
            }
        }
    }

    private PlayerProfile lockMe() {
        PlayerProfile cur = bootstrapService.getOrCreateDefaultPlayer();
        return playerRepo.findByIdForUpdate(cur.getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }

    private OriginalHallowsState loadOrInit(PlayerProfile me) {
        OriginalHallowsState st = stateRepo.findByPlayerId(me.getId()).orElse(null);
        boolean dirty = false;
        if (st == null) {
            st = new OriginalHallowsState(me.getId());
            Map<Integer, HallowEntry> init = new LinkedHashMap<>();
            for (RuleDef r : catalog.allRules()) {
                init.put(r.race(), new HallowEntry());
            }
            st.setEntriesJson(writeJson(init));
            st.setClaimedMissionsJson("[]");
            dirty = true;
        }
        if (devKeepResources || starterTestMode) {
            for (int itemId : DEV_MAT_IDS) {
                ensureMinStack(me.getId(), itemId, 500L);
            }
        }
        return dirty ? stateRepo.save(st) : st;
    }

    private HallowsOverviewDto buildOverview(PlayerProfile me, OriginalHallowsState st) {
        Map<Integer, HallowEntry> map = parseEntries(st.getEntriesJson());
        Set<Integer> claimed = parseClaimed(st.getClaimedMissionsJson());
        List<HallowDetailDto> details = new ArrayList<>();
        long totalPower = 0L;
        int totalClaimable = 0;

        for (RuleDef r : catalog.allRules()) {
            HallowEntry e = map.computeIfAbsent(r.race(), k -> new HallowEntry());
            List<LevelDef> levels = catalog.getLevels(r.race());
            List<AdvDef> advs = catalog.getAdvances(r.race());
            List<StrongDef> strongs = catalog.getStrengthens(r.race());

            LevelDef lvDef = findLevel(levels, e.lv);
            int maxLv = maxLevel(levels);
            int advMax = Math.max(0, advs.size() - 1);
            int curAdvIdx = Math.min(e.advIndex, advMax);
            AdvDef advDef = advs.isEmpty() ? null : advs.get(curAdvIdx);
            int strongMax = maxStrong(strongs);
            StrongDef strongDef = findStrong(strongs, e.strongLv);

            // Tổng thuộc tính của Thánh Văn này
            Map<Integer, Long> totalAttrMap = new LinkedHashMap<>();
            accumulateRaceAttrs(r.race(), e, totalAttrMap);

            // Delta cho lần nâng cấp kế tiếp (để hiện mũi tên xanh)
            Map<Integer, Long> nextDeltaMap = new LinkedHashMap<>();
            if (lvDef != null) {
                for (Pair p : lvDef.expAttrs()) nextDeltaMap.merge(p.id(), p.val(), Long::sum);
            }

            List<AttrBonusDto> totalAttrDtos = toAttrDtos(totalAttrMap, nextDeltaMap);

            // Thuộc tính riêng của Cường Hóa
            Map<Integer, Long> strongAttrMap = new LinkedHashMap<>();
            for (StrongDef sd : strongs) {
                if (sd.lv() > 0 && sd.lv() <= e.strongLv) {
                    for (Pair p : sd.raceAttrs()) strongAttrMap.merge(p.id(), p.val(), Long::sum);
                    for (Pair p : sd.teamAttrs()) strongAttrMap.merge(p.id(), p.val(), Long::sum);
                }
            }
            Map<Integer, Long> strongNextMap = new LinkedHashMap<>();
            StrongDef nextStrong = findStrong(strongs, e.strongLv + 1);
            if (nextStrong != null) {
                for (Pair p : nextStrong.raceAttrs()) strongNextMap.merge(p.id(), p.val(), Long::sum);
                for (Pair p : nextStrong.teamAttrs()) strongNextMap.merge(p.id(), p.val(), Long::sum);
            }
            List<AttrBonusDto> strongAttrDtos = toAttrDtos(strongAttrMap, strongNextMap);

            // Chi phí
            List<CostItemDto> lvCosts = (lvDef != null && e.lv < maxLv) ? toCostDtos(me, lvDef.cost()) : List.of();
            List<CostItemDto> advCosts = (advDef != null && curAdvIdx < advMax) ? toCostDtos(me, advDef.cost()) : List.of();
            List<Pair> stPairs = new ArrayList<>();
            if (strongDef != null && e.strongLv < strongMax) {
                stPairs.addAll(strongDef.cost());
                stPairs.addAll(strongDef.extraCost());
            }
            List<CostItemDto> strongCosts = toCostDtos(me, stPairs);

            boolean canLv = !lvCosts.isEmpty() && canAfford(lvCosts);
            int advNeedLv = advDef == null ? 0 : advDef.needHallLv();
            boolean canAdv = !advCosts.isEmpty() && e.lv >= advNeedLv && canAfford(advCosts);
            int strongNeedLv = strongDef == null ? 0 : strongDef.needHallLv();
            boolean canStrong = !strongCosts.isEmpty() && e.lv >= strongNeedLv && canAfford(strongCosts);

            // Nhiệm vụ mốc của hệ này
            List<MissionItemDto> raceMissions = new ArrayList<>();
            for (MissionDef m : catalog.allMissions()) {
                if (m.race() != r.race()) continue;
                boolean reached = e.lv >= m.needLv();
                boolean isClaimed = claimed.contains(m.id());
                boolean claimable = reached && !isClaimed;
                if (claimable) totalClaimable++;
                OriginalItemCatalog.Item it = itemCatalog.get(m.rewardItemId());
                raceMissions.add(new MissionItemDto(
                        m.id(), m.race(), m.needLv(), m.rewardItemId(),
                        it == null ? ("#" + m.rewardItemId()) : it.name(),
                        it == null ? m.rewardItemId() : it.icon(),
                        it == null ? 3 : it.quality(),
                        m.rewardCount(), reached, isClaimed, claimable
                ));
            }

            totalPower += Math.round(totalAttrMap.getOrDefault(6, 0L) * 0.08
                    + totalAttrMap.getOrDefault(7, 0L) * 1.2
                    + (totalAttrMap.getOrDefault(5, 0L) + totalAttrMap.getOrDefault(9, 0L)) * 18.0
                    + (totalAttrMap.getOrDefault(10, 0L) + totalAttrMap.getOrDefault(11, 0L)) * 1.5);

            details.add(new HallowDetailDto(
                    r.race(), r.name(), r.icon(), r.desc(),
                    e.lv, maxLv, e.exp,
                    lvDef == null ? 0 : lvDef.maxExp(),
                    lvDef == null ? 0 : lvDef.stepExp(),
                    advDef == null ? 0 : advDef.adv(),
                    advDef == null ? 0 : advDef.star(),
                    curAdvIdx, advMax, advNeedLv,
                    e.strongLv, strongMax, strongNeedLv,
                    totalAttrDtos, strongAttrDtos,
                    lvCosts, advCosts, strongCosts,
                    canLv, canAdv, canStrong, RESET_ADVANCE_GEMS,
                    raceMissions
            ));
        }

        return new HallowsOverviewDto(me.getGold(), me.getGems(), totalPower, totalClaimable, details);
    }

    private List<CostItemDto> toCostDtos(PlayerProfile me, List<Pair> pairs) {
        List<CostItemDto> out = new ArrayList<>(pairs.size());
        for (Pair p : pairs) {
            OriginalItemCatalog.Item it = itemCatalog.get(p.id());
            long owned = p.id() == OriginalRewardService.GOLD
                    ? me.getGold()
                    : (p.id() == OriginalRewardService.DIAMOND ? me.getGems() : getStackCount(me.getId(), p.id()));
            out.add(new CostItemDto(
                    p.id(),
                    it == null ? ("#" + p.id()) : it.name(),
                    it == null ? p.id() : it.icon(),
                    p.val(),
                    owned
            ));
        }
        return out;
    }

    private static boolean canAfford(List<CostItemDto> costs) {
        for (CostItemDto c : costs) {
            if (c.owned() < c.required()) return false;
        }
        return true;
    }

    private void consumeCosts(PlayerProfile me, List<Pair> costs) {
        for (Pair p : costs) {
            if (p.id() == OriginalRewardService.GOLD) {
                if (me.getGold() < p.val()) throw new IllegalStateException("Không đủ Vàng.");
            } else if (p.id() == OriginalRewardService.DIAMOND) {
                if (me.getGems() < p.val()) throw new IllegalStateException("Không đủ Kim Cương.");
            } else {
                long have = getStackCount(me.getId(), p.id());
                if (have < p.val()) {
                    throw new IllegalStateException("Không đủ " + itemCatalog.name(p.id())
                            + " (cần " + p.val() + ", đang có " + have + ").");
                }
            }
        }
        for (Pair p : costs) {
            if (p.id() == OriginalRewardService.GOLD) {
                me.setGold(me.getGold() - p.val());
            } else if (p.id() == OriginalRewardService.DIAMOND) {
                me.setGems(me.getGems() - p.val());
            } else {
                consumeStack(me.getId(), p.id(), p.val());
            }
        }
    }

    private static List<AttrBonusDto> toAttrDtos(Map<Integer, Long> vals, Map<Integer, Long> deltas) {
        Set<Integer> keys = new LinkedHashSet<>(vals.keySet());
        keys.addAll(deltas.keySet());
        List<AttrBonusDto> out = new ArrayList<>();
        for (int aid : keys) {
            long v = vals.getOrDefault(aid, 0L);
            long d = deltas.getOrDefault(aid, 0L);
            if (v == 0 && d == 0) continue;
            boolean pct = aid == 10 || aid == 11 || aid >= 100;
            out.add(new AttrBonusDto(aid, attrLabel(aid), v, pct, d));
        }
        return out;
    }

    private static String attrLabel(int attrId) {
        return switch (attrId) {
            case 5, 9 -> "Tốc độ";
            case 6 -> "HP";
            case 7 -> "Công";
            case 10 -> "HP%";
            case 11 -> "Công%";
            case 118 -> "Khắc chế chính xác";
            case 119 -> "Miễn ST khắc chế";
            case 120 -> "Miễn giảm bạo thương";
            default -> "Thuộc tính #" + attrId;
        };
    }

    private void requireRule(int race) {
        if (catalog.getRule(race) == null) {
            throw new IllegalArgumentException("Không tìm thấy Thánh Văn hệ #" + race + ".");
        }
    }

    private static LevelDef findLevel(List<LevelDef> levels, int lv) {
        for (LevelDef d : levels) if (d.lv() == lv) return d;
        return levels.isEmpty() ? null : levels.get(levels.size() - 1);
    }

    private static int maxLevel(List<LevelDef> levels) {
        return levels.isEmpty() ? 1 : levels.get(levels.size() - 1).lv();
    }

    private static StrongDef findStrong(List<StrongDef> list, int lv) {
        for (StrongDef d : list) if (d.lv() == lv) return d;
        return null;
    }

    private static int maxStrong(List<StrongDef> list) {
        return list.isEmpty() ? 0 : list.get(list.size() - 1).lv();
    }

    private long getStackCount(Long playerId, int itemId) {
        return stackRepo.findByPlayerIdAndItemId(playerId, itemId).map(OriginalItemStack::getCount).orElse(0L);
    }

    private void ensureMinStack(Long playerId, int itemId, long minCount) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        if (s == null) stackRepo.save(new OriginalItemStack(playerId, itemId, minCount));
        else if (s.getCount() < minCount) { s.setCount(minCount); stackRepo.save(s); }
    }

    private void addStack(Long playerId, int itemId, long delta) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId).orElse(null);
        if (s == null) stackRepo.save(new OriginalItemStack(playerId, itemId, delta));
        else { s.setCount(s.getCount() + delta); stackRepo.save(s); }
    }

    private void consumeStack(Long playerId, int itemId, long amount) {
        OriginalItemStack s = stackRepo.findByPlayerIdAndItemId(playerId, itemId)
                .orElseThrow(() -> new IllegalStateException("Không đủ vật phẩm #" + itemId));
        if (s.getCount() < amount) throw new IllegalStateException("Không đủ " + itemCatalog.name(itemId));
        s.setCount(s.getCount() - amount);
        stackRepo.save(s);
    }

    private Map<Integer, HallowEntry> parseEntries(String json) {
        if (json == null || json.isBlank()) return new LinkedHashMap<>();
        try {
            Map<Integer, HallowEntry> m = mapper.readValue(json, ENTRY_MAP_TYPE);
            return m == null ? new LinkedHashMap<>() : new LinkedHashMap<>(m);
        } catch (Exception ex) {
            return new LinkedHashMap<>();
        }
    }

    private Set<Integer> parseClaimed(String json) {
        if (json == null || json.isBlank()) return new LinkedHashSet<>();
        try {
            Set<Integer> s = mapper.readValue(json, INT_SET_TYPE);
            return s == null ? new LinkedHashSet<>() : new LinkedHashSet<>(s);
        } catch (Exception ex) {
            return new LinkedHashSet<>();
        }
    }

    private String writeJson(Object obj) {
        try {
            return mapper.writeValueAsString(obj);
        } catch (Exception ex) {
            throw new IllegalStateException("Không thể lưu trạng thái Thánh Đường.", ex);
        }
    }
}
