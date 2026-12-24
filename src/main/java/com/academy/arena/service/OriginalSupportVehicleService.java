package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog.Pair;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog.ReformDef;
import com.academy.arena.domain.catalog.OriginalSupportVehicleCatalog.UpgradeDef;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalSupportVehicleDtos.*;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

/**
 * F30 — Hệ thống Chiến Xa / Thần Giáp Cơ gốc ({@code SUPPORTVEHICLE_INFO/STRENG/REFORM}, Luật 100):
 * <ul>
 *   <li>Cường hóa 111 cấp ({@code TAB_SupportUpgrade} Lv.0..110, tiêu hao 1148 Đá Điều Hòa + 8001 Vàng), cộng dồn HP & Công toàn đội.</li>
 *   <li>Cải tạo 10 giai đoạn ({@code TAB_SupportReform} M.E.K.A → Dạ Xoa Vương-Thần Giáp Cơ, tiêu hao 1149 Năng lượng đen + 1148 Đá Điều Hòa),
 *       áp dụng đúng xác suất + tích lũy may mắn khi thất bại (Luật 100 #4) và cộng thuộc tính toàn đội (I2).</li>
 * </ul>
 */
@Service
public class OriginalSupportVehicleService {

    public static final int ITEM_HARMONY_STONE = 1148; // Đá Điều Hòa (Cường hóa & Cải tạo)
    public static final int ITEM_DARK_ENERGY = 1149;   // Năng lượng đen (Cải tạo)
    /** TAB_Source[114].s_Describe. */
    public static final String RELIEF_LOCKED = "Hoàn thành nhiệm vụ mở khóa Viện Quân";

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalSupportStateRepository stateRepo;
    private final OriginalSupportVehicleCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewards;
    private final boolean starterTestMode;
    private final boolean devKeepResources;

    public OriginalSupportVehicleService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalSupportStateRepository stateRepo,
            OriginalSupportVehicleCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewards,
            @Value("${academy.starter.test-mode:true}") boolean starterTestMode,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.rewards = rewards;
        this.starterTestMode = starterTestMode;
        this.devKeepResources = devKeepResources;
    }

    @Transactional
    public VehicleOverviewDto getOverview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalSupportState st = ensureState(p);
        return buildOverview(p, st);
    }

    @Transactional
    public VehicleActionResultDto strengthen(int times) {
        int safeTimes = Math.max(1, Math.min(10, times));
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalSupportState st = ensureState(p);
        requireStrengthenOpen(p, st);
        int maxLv = catalog.maxUpgradeLv();
        if (st.getVehicleStrengLevel() >= maxLv) {
            throw new IllegalStateException("Chiến Xa đã đạt cấp Cường Hóa tối đa (Lv." + maxLv + ").");
        }
        int gained = 0;
        for (int i = 0; i < safeTimes && st.getVehicleStrengLevel() < maxLv; i++) {
            UpgradeDef cur = catalog.upgrade(st.getVehicleStrengLevel());
            if (cur == null || cur.consume().isEmpty()) break;
            try {
                consumePairs(p, cur.consume());
            } catch (IllegalStateException ex) {
                if (gained == 0) throw ex;
                break;
            }
            st.setVehicleStrengLevel(st.getVehicleStrengLevel() + 1);
            gained++;
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new VehicleActionResultDto(
                "Đã cường hóa Chiến Xa lên Lv." + st.getVehicleStrengLevel() + " (+" + gained + " cấp)!",
                true,
                st.getVehicleStrengLevel(),
                st.getVehicleReformLevel(),
                st.getVehicleReformLuck(),
                buildOverview(p, st)
        );
    }

    @Transactional
    public VehicleActionResultDto reform() {
        return reformWithRoll(-1);
    }

    /** Cho phép kiểm thử xác định nhánh thành công/thất bại (Luật 100 #4); rollBps &lt; 0 dùng ngẫu nhiên 0..9999. */
    @Transactional
    public VehicleActionResultDto reformWithRoll(int forcedRollBps) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalSupportState st = ensureState(p);
        requireStrengthenOpen(p, st);
        int curReform = st.getVehicleReformLevel();
        int maxReform = catalog.maxReformLv();
        if (curReform >= maxReform) {
            throw new IllegalStateException("Chiến Xa đã đạt giai đoạn Cải Tạo tối đa.");
        }
        ReformDef curDef = catalog.reform(curReform);
        ReformDef nextDef = catalog.reform(curReform + 1);
        if (curDef == null || nextDef == null) {
            throw new IllegalStateException("Không tìm thấy cấu hình Cải Tạo kế tiếp.");
        }
        if (curDef.upgradeLv() > 0 && st.getVehicleStrengLevel() < curDef.upgradeLv()) {
            throw new IllegalStateException("Cần cường hóa Chiến Xa đạt Lv." + curDef.upgradeLv()
                    + " để cải tạo (hiện Lv." + st.getVehicleStrengLevel() + ").");
        }
        consumePairs(p, curDef.consume());

        int effectiveProb = Math.min(10_000, curDef.probability() + st.getVehicleReformLuck());
        int roll = forcedRollBps >= 0 ? forcedRollBps : ThreadLocalRandom.current().nextInt(10_000);
        boolean ok = roll < effectiveProb;
        String msg;
        if (ok) {
            st.setVehicleReformLevel(curReform + 1);
            st.setVehicleReformLuck(0);
            msg = "Cải tạo thành công! Chiến Xa tiến hóa thành [" + nextDef.name() + "]!";
        } else {
            int nextLuck = Math.min(10_000, st.getVehicleReformLuck() + Math.max(100, curDef.luck()));
            st.setVehicleReformLuck(nextLuck);
            int nextPct = Math.min(100, (curDef.probability() + nextLuck) / 100);
            msg = "Cải tạo thất bại! Vật liệu không hoàn trả — tỷ lệ lần kế tăng lên " + nextPct + "% (Luật 100 #4).";
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new VehicleActionResultDto(
                msg,
                ok,
                st.getVehicleStrengLevel(),
                st.getVehicleReformLevel(),
                st.getVehicleReformLuck(),
                buildOverview(p, st)
        );
    }

    /**
     * I2 — Cộng dồn thuộc tính cường hóa Chiến Xa cho toàn bộ đội hình ra trận:
     * TAB_SupportUpgrade Lv.0..strengLevel (6 HP phẳng, 7 Công phẳng — chuẩn UIMyHeroHelpUp.lua:24-31).
     * Buff cải tạo (Công/Chính xác/Bạo kích/Kháng bạo) chỉ duy trì 2 hiệp đầu trận nên nằm ở {@link #buildCombatSpec}.
     */
    @Transactional(readOnly = true)
    public Map<Integer, Long> computeVehicleAttrMap(Long playerId) {
        if (playerId == null) return Map.of();
        OriginalSupportState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return Map.of();
        int sLv = st.getVehicleStrengLevel();
        if (sLv <= 0 && st.getVehicleReformLevel() <= 0) return Map.of();
        return collectVehicleAttrs(sLv);
    }

    /**
     * null khi chưa mở khóa Viện Quân. Dựng đặc tả Chiến Xa đưa vào chiến đấu (UIFight.lua + TAB_SupportReform):
     * - modelId/name/animation cho Spine `uieffect_<modelId>` & hiệu ứng buff đầu trận `uieffect_241` (`animation_1..4`)
     * - reinforcementSpdBonusPct: thuộc tính 13 (`1200..3000` bps = `+12%..30%` tốc độ cho anh hùng Viện Quân thứ 6)
     * - openingBuff: Công/Chính xác/Bạo kích/Kháng bạo toàn đội trong 2 hiệp đầu (TAB_Skill 202001..202010)
     */
    @Transactional(readOnly = true)
    public CombatEngineService.SupportVehicleCombatSpec buildCombatSpec(Long playerId) {
        if (playerId == null) return null;
        OriginalSupportState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || !st.isReliefUnlocked()) return null; // chưa mở khóa Viện Quân thì không có Chiến Xa trong trận
        int sLv = st.getVehicleStrengLevel();
        int rLv = st.getVehicleReformLevel();
        ReformDef rf = catalog.reform(rLv);
        if (rf == null) rf = catalog.reform(0);
        int modelId = rf != null ? rf.modelId() : 160;
        String name = rf != null ? rf.name() : "M.E.K.A";
        int animation = rf != null ? rf.animation() : 0;
        String effectDesc = rf != null ? rf.effectDesc() : "";
        double reliefSpdPct = 0.0;
        if (rf != null) {
            for (Pair p : rf.attributes()) {
                if (p.id() == 13) {
                    reliefSpdPct += p.val() / 10_000.0;
                }
            }
        }
        Map<Integer, Double> team = new HashMap<>();
        if (rf != null) {
            for (Pair p : rf.teamAttrs()) team.merge(p.id(), p.val() / 10_000.0, Double::sum);
        }
        CombatUnit.OpeningBuff opening = new CombatUnit.OpeningBuff(
                team.getOrDefault(11, 0.0), team.getOrDefault(105, 0.0),
                team.getOrDefault(102, 0.0), team.getOrDefault(103, 0.0));
        return new CombatEngineService.SupportVehicleCombatSpec(
                sLv, rLv, modelId, name, animation, effectDesc, reliefSpdPct, opening);
    }

    /** % công toàn đội 2 hiệp đầu theo cấp sao Viện Quân (TAB_SupportAtt, TAB_Skill 203001). */
    public double reliefTeamAtkPct(int star) {
        return catalog.reliefTeamAtkPct(star);
    }

    /** Trả ID instance tướng thứ 6 (Viện Quân) đã lưu cho đội hình chính (lineupType = 1). */
    @Transactional(readOnly = true)
    public Long getMainReliefHeroInstanceId(Long playerId) {
        if (playerId == null) return null;
        return stateRepo.findByPlayerId(playerId)
                .map(OriginalSupportState::getReliefOriginalHeroInstanceId)
                .orElse(null);
    }

    @Transactional(readOnly = true)
    public boolean isReliefUnlocked(Long playerId) {
        return playerId != null && stateRepo.findByPlayerId(playerId).map(OriginalSupportState::isReliefUnlocked).orElse(false);
    }

    /** UIMyHeroBag.lua:89, UIMyHeroHelpUp.lua:102: đủ cấp TAB_GlobleValue[10353] và đã mở khóa Viện Quân. */
    private void requireStrengthenOpen(PlayerProfile p, OriginalSupportState st) {
        if (!st.isReliefUnlocked()) throw new IllegalStateException(RELIEF_LOCKED);
        if (p.getPlayerLevel() < catalog.strengthenNeedLevel()) {
            throw new IllegalStateException("Cấp " + catalog.strengthenNeedLevel() + " có thể cường hóa"); // TAB_Describe[3927]
        }
    }

    private Map<Integer, Long> collectVehicleAttrs(int strengLv) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        for (UpgradeDef u : catalog.upgrades()) {
            if (u.lv() <= strengLv) {
                for (Pair pair : u.attributes()) acc.merge(pair.id(), pair.val(), Long::sum);
            }
        }
        return acc;
    }

    private OriginalSupportState ensureState(PlayerProfile p) {
        OriginalSupportState st = stateRepo.findByPlayerId(p.getId())
                .orElseGet(() -> stateRepo.save(OriginalSupportState.starter(p.getId())));
        if (devKeepResources || starterTestMode) {
            topUp(p.getId(), ITEM_HARMONY_STONE, 200, 1000);
            topUp(p.getId(), ITEM_DARK_ENERGY, 40, 200);
        }
        return st;
    }

    private void topUp(Long playerId, int itemId, long minThreshold, long target) {
        long have = rewards.stackCount(playerId, itemId);
        if (have < minThreshold) {
            rewards.addStack(playerId, itemId, target - have);
        }
    }

    private long ownedAmount(PlayerProfile p, int itemId) {
        return switch (itemId) {
            case OriginalRewardService.GOLD -> p.getGold();
            case OriginalRewardService.DIAMOND -> p.getGems();
            default -> rewards.stackCount(p.getId(), itemId);
        };
    }

    private void consumePairs(PlayerProfile p, List<Pair> costs) {
        for (Pair c : costs) {
            long have = ownedAmount(p, c.id());
            if (have < c.val()) {
                throw new IllegalStateException("Không đủ " + itemCatalog.name(c.id())
                        + " (cần " + c.val() + ", hiện có " + have + ").");
            }
        }
        for (Pair c : costs) {
            switch (c.id()) {
                case OriginalRewardService.GOLD -> p.setGold(p.getGold() - c.val());
                case OriginalRewardService.DIAMOND -> p.setGems(p.getGems() - c.val());
                default -> rewards.addStack(p.getId(), c.id(), -c.val());
            }
        }
    }

    private VehicleOverviewDto buildOverview(PlayerProfile p, OriginalSupportState st) {
        int sLv = st.getVehicleStrengLevel();
        int maxSLv = catalog.maxUpgradeLv();
        int rLv = st.getVehicleReformLevel();
        int maxRLv = catalog.maxReformLv();
        int luck = st.getVehicleReformLuck();

        UpgradeDef curUp = catalog.upgrade(sLv);
        UpgradeDef nextUp = catalog.upgrade(sLv + 1);
        ReformDef curRf = catalog.reform(rLv);
        ReformDef nextRf = catalog.reform(rLv + 1);

        Map<Integer, Long> totalMap = collectVehicleAttrs(sLv);
        List<AttrDto> totalAttrs = toAttrDtos(totalMap);

        Map<Integer, Long> deltaMap = new LinkedHashMap<>();
        if (nextUp != null) {
            for (Pair pair : nextUp.attributes()) deltaMap.merge(pair.id(), pair.val(), Long::sum);
        }
        List<AttrDto> deltaAttrs = toAttrDtos(deltaMap);

        List<CostDto> upCosts = (curUp != null && sLv < maxSLv) ? toCostDtos(p, curUp.consume()) : List.of();
        List<CostDto> rfCosts = (curRf != null && rLv < maxRLv) ? toCostDtos(p, curRf.consume()) : List.of();

        int needSLv = curRf != null ? curRf.upgradeLv() : 0;
        int effProb = curRf != null ? Math.min(10_000, curRf.probability() + luck) : 10_000;
        boolean open = st.isReliefUnlocked() && p.getPlayerLevel() >= catalog.strengthenNeedLevel();
        boolean canStreng = open && !upCosts.isEmpty() && canAfford(upCosts);
        boolean canRf = open && !rfCosts.isEmpty() && sLv >= needSLv && canAfford(rfCosts);

        List<ReformStageDto> stages = catalog.reforms().stream().map(rf -> new ReformStageDto(
                rf.lv(), rf.name(), rf.modelId(), rf.upgradeLv(), rf.probability(), rf.luck(),
                rf.effectDesc(), rLv >= rf.lv(), rLv == rf.lv()
        )).toList();

        return new VehicleOverviewDto(
                sLv, maxSLv, rLv, maxRLv, luck, effProb,
                curRf != null ? curRf.name() : "M.E.K.A",
                nextRf != null ? nextRf.name() : "",
                curRf != null ? curRf.modelId() : 160,
                curRf != null ? curRf.effectDesc() : "",
                needSLv,
                totalAttrs, deltaAttrs, upCosts, rfCosts,
                canStreng, canRf,
                p.getGold(),
                rewards.stackCount(p.getId(), ITEM_HARMONY_STONE),
                rewards.stackCount(p.getId(), ITEM_DARK_ENERGY),
                stages,
                st.isReliefUnlocked(), catalog.reliefNeedLevel(), catalog.strengthenNeedLevel(), p.getPlayerLevel()
        );
    }

    private List<CostDto> toCostDtos(PlayerProfile p, List<Pair> pairs) {
        List<CostDto> out = new ArrayList<>();
        for (Pair c : pairs) {
            var it = itemCatalog.get(c.id());
            out.add(new CostDto(
                    c.id(),
                    itemCatalog.name(c.id()),
                    it == null ? c.id() : it.icon(),
                    it == null ? 3 : it.quality(),
                    c.val(),
                    ownedAmount(p, c.id())
            ));
        }
        return out;
    }

    private static boolean canAfford(List<CostDto> costs) {
        for (CostDto c : costs) if (c.owned() < c.need()) return false;
        return true;
    }

    private static List<AttrDto> toAttrDtos(Map<Integer, Long> map) {
        List<AttrDto> out = new ArrayList<>();
        for (var e : map.entrySet()) {
            if (e.getValue() == null || e.getValue() <= 0) continue;
            int id = e.getKey();
            boolean pct = id == 10 || id == 11 || id >= 100;
            String label = switch (id) {
                case 6 -> "HP";
                case 7 -> "Công";
                case 11 -> "Công%";
                case 102 -> "Bạo Kích";
                case 103 -> "Kháng Bạo";
                case 105 -> "Chính Xác";
                default -> "Thuộc tính #" + id;
            };
            out.add(new AttrDto(id, label, e.getValue(), pct));
        }
        return out;
    }
}
