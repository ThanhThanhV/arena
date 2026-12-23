package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalSupportCatalog;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.AttrMeta;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.AttrPair;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.CostPair;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.EquipHandbookSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.EquipStageSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.EquipSuiteSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.HeartenSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.LevelSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.RefineSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.SkillSpec;
import com.academy.arena.domain.catalog.OriginalSupportCatalog.SpriteSpec;
import com.academy.arena.domain.entity.OriginalSupportState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalSupportDtos.ActionResultDto;
import com.academy.arena.dto.OriginalSupportDtos.AttrValueDto;
import com.academy.arena.dto.OriginalSupportDtos.CostItemDto;
import com.academy.arena.dto.OriginalSupportDtos.EquipHandbookDto;
import com.academy.arena.dto.OriginalSupportDtos.EquipSlotDto;
import com.academy.arena.dto.OriginalSupportDtos.EquipSuiteDto;
import com.academy.arena.dto.OriginalSupportDtos.FreeDateEntryDto;
import com.academy.arena.dto.OriginalSupportDtos.HeartenViewDto;
import com.academy.arena.dto.OriginalSupportDtos.OverviewDto;
import com.academy.arena.dto.OriginalSupportDtos.SpriteViewDto;
import com.academy.arena.repository.OriginalSupportStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

/**
 * G5 — Hệ thống Tiếp Ứng gốc ({@code hearten_pb} / {@code UISupport}, {@code UISupportMain}):
 * <ul>
 *   <li>10 nhân vật Tiếp Ứng ({@code TAB_Hearten} 101..110), 70 cấp Hẹn ({@code TAB_HeartenLevel}), Tặng Quà Ấn Thánh ({@code HolySeal} 1037),
 *       Nâng/Cài lại Kỹ Năng ({@code TAB_HeartenSkill}), Du Lịch/Tinh Luyện ({@code TAB_HeartenRefine}), Linh Sủng ({@code TAB_HeartenSprite}).</li>
 *   <li>4 Linh Thú Thanh Long / Bạch Hổ / Chu Tước / Huyền Vũ ({@code TAB_HeartenEquipComp}) & 9 mốc Duyên phận ({@code TAB_HeartenEquipSuite}).</li>
 * </ul>
 * QUY ƯỚC Q14: mở sẵn Emilia (101) Lv.1 + chọn xuất chiến mặc định; các nhân vật 102..110 (bản gốc mở qua gói nạp/sự kiện) có thể mở khóa bằng 1.000 Kim Cương.
 */
@Service
public class OriginalSupportService {

    public static final int ITEM_ROSE = 1033;         // Hoa Hồng (Hẹn)
    public static final int ITEM_AMULET = 1034;       // Ngự Thủ (Kỹ năng)
    public static final int ITEM_ICECREAM = 1035;     // Que Kem Mát Lạnh (Du lịch)
    public static final int ITEM_PANCAKE = 1036;      // Bánh kếp (Du lịch)
    public static final int ITEM_SHELL = 1037;        // Dây Chuyền Vỏ Sò (Quà)
    public static final int EQUIP_AZURE = 1402101;    // Linh Thú Thanh Long
    public static final int EQUIP_TIGER = 1402201;    // Linh Thú Bạch Hổ
    public static final int EQUIP_PHOENIX = 1402301;  // Linh Thú Chu Tước
    public static final int EQUIP_TORTOISE = 1402401; // Linh Thú Huyền Vũ
    public static final long UNLOCK_GEM_COST = 1_000L;

    public static class HeartenProgress {
        public int lv = 1;
        public int exp = 0;
        public int sealCount = 0;
        public int skillLv = 1;
        public int refineLv = 0;
    }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalSupportStateRepository stateRepo;
    private final OriginalSupportCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalRewardService rewards;
    private final ObjectMapper mapper;
    private final boolean starterTestMode;
    private final boolean devKeepResources;

    public OriginalSupportService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalSupportStateRepository stateRepo,
            OriginalSupportCatalog catalog,
            OriginalItemCatalog items,
            OriginalRewardService rewards,
            ObjectMapper mapper,
            @Value("${academy.starter.test-mode:true}") boolean starterTestMode,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.items = items;
        this.rewards = rewards;
        this.mapper = mapper;
        this.starterTestMode = starterTestMode;
        this.devKeepResources = devKeepResources;
    }

    private PlayerProfile lockedPlayer() {
        return bootstrap.getOrCreateDefaultPlayerForUpdate();
    }

    private void topUpItem(Long playerId, Map<Integer, Long> stacks, int itemId, long minThreshold, long target) {
        long have = stacks.getOrDefault(itemId, 0L);
        if (have < minThreshold) {
            rewards.addStack(playerId, itemId, target - have);
            stacks.put(itemId, target);
        }
    }

    private void ensureDevMaterials(PlayerProfile p) {
        if (!devKeepResources) return;
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        topUpItem(p.getId(), stacks, ITEM_ROSE, 500, 5000);
        topUpItem(p.getId(), stacks, ITEM_AMULET, 200, 2000);
        topUpItem(p.getId(), stacks, ITEM_ICECREAM, 100, 1000);
        topUpItem(p.getId(), stacks, ITEM_PANCAKE, 200, 2000);
        topUpItem(p.getId(), stacks, ITEM_SHELL, 50, 500);
        topUpItem(p.getId(), stacks, EQUIP_AZURE, 5, 20);
        topUpItem(p.getId(), stacks, EQUIP_TIGER, 5, 20);
        topUpItem(p.getId(), stacks, EQUIP_PHOENIX, 5, 20);
        topUpItem(p.getId(), stacks, EQUIP_TORTOISE, 5, 20);
    }

    private OriginalSupportState ensureState(PlayerProfile p) {
        OriginalSupportState state = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> {
            OriginalSupportState st = new OriginalSupportState(p.getId());
            Map<Integer, HeartenProgress> init = new LinkedHashMap<>();
            init.put(101, new HeartenProgress()); // Emilia mở sẵn (QUY ƯỚC Q14)
            st.setHeartensJson(writeJson(init));
            st.setEquipsJson("{\"1\":0,\"2\":0,\"3\":0,\"4\":0}");
            st.setDeployedHeartenId(101);
            st.setFreeCount(catalog.freeCapVip0());
            st.setLastFreeRegenAt(Instant.now());
            if (starterTestMode) {
                Map<Integer, Long> stacks = rewards.stackMap(p.getId());
                topUpItem(p.getId(), stacks, ITEM_ROSE, 200, 1000);
                topUpItem(p.getId(), stacks, ITEM_AMULET, 100, 500);
                topUpItem(p.getId(), stacks, ITEM_ICECREAM, 50, 200);
                topUpItem(p.getId(), stacks, ITEM_PANCAKE, 100, 400);
                topUpItem(p.getId(), stacks, ITEM_SHELL, 20, 100);
                topUpItem(p.getId(), stacks, EQUIP_AZURE, 3, 10);
                topUpItem(p.getId(), stacks, EQUIP_TIGER, 3, 10);
                topUpItem(p.getId(), stacks, EQUIP_PHOENIX, 3, 10);
                topUpItem(p.getId(), stacks, EQUIP_TORTOISE, 3, 10);
            }
            return stateRepo.save(st);
        });
        ensureDevMaterials(p);
        if (devKeepResources) {
            Map<Integer, HeartenProgress> pm = readHeartens(state.getHeartensJson());
            boolean addedAny = false;
            for (HeartenSpec hs : catalog.heartens()) {
                if (!pm.containsKey(hs.id())) {
                    pm.put(hs.id(), new HeartenProgress());
                    addedAny = true;
                }
            }
            if (addedAny) {
                state.setHeartensJson(writeJson(pm));
                state = stateRepo.save(state);
            }
        }
        regenFreeCount(state);
        return state;
    }

    private void regenFreeCount(OriginalSupportState st) {
        int cap = catalog.freeCapVip0();
        Instant now = Instant.now();
        if (st.getFreeCount() >= cap) {
            st.setFreeCount(cap);
            st.setLastFreeRegenAt(now);
            return;
        }
        Instant last = st.getLastFreeRegenAt() != null ? st.getLastFreeRegenAt() : now;
        long elapsed = Math.max(0L, Duration.between(last, now).getSeconds());
        long interval = Math.max(60L, catalog.freeRegenSeconds());
        if (elapsed >= interval) {
            int gained = (int) Math.min(cap - st.getFreeCount(), elapsed / interval);
            st.setFreeCount(st.getFreeCount() + gained);
            st.setLastFreeRegenAt(st.getFreeCount() >= cap ? now : last.plusSeconds(gained * interval));
        }
    }

    private long secondsToNextRegen(OriginalSupportState st) {
        int cap = catalog.freeCapVip0();
        if (st.getFreeCount() >= cap) return 0L;
        Instant last = st.getLastFreeRegenAt() != null ? st.getLastFreeRegenAt() : Instant.now();
        long elapsed = Math.max(0L, Duration.between(last, Instant.now()).getSeconds());
        return Math.max(0L, catalog.freeRegenSeconds() - elapsed);
    }

    private Map<Integer, HeartenProgress> readHeartens(String json) {
        Map<Integer, HeartenProgress> out = new LinkedHashMap<>();
        try {
            if (json != null && !json.isBlank()) {
                Map<String, HeartenProgress> raw = mapper.readValue(json, new TypeReference<>() { });
                raw.forEach((k, v) -> out.put(Integer.parseInt(k), v != null ? v : new HeartenProgress()));
            }
        } catch (Exception ignored) { }
        if (out.isEmpty()) out.put(101, new HeartenProgress());
        return out;
    }

    private Map<Integer, Integer> readEquips(String json) {
        Map<Integer, Integer> out = new LinkedHashMap<>();
        for (int p = 1; p <= 4; p++) out.put(p, 0);
        try {
            if (json != null && !json.isBlank()) {
                Map<String, Integer> raw = mapper.readValue(json, new TypeReference<>() { });
                raw.forEach((k, v) -> out.put(Integer.parseInt(k), v != null ? Math.max(0, v) : 0));
            }
        } catch (Exception ignored) { }
        return out;
    }

    private String writeJson(Object obj) {
        try {
            return mapper.writeValueAsString(obj);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private int calcSuitStage(Map<Integer, Integer> equips) {
        int min = Integer.MAX_VALUE;
        for (int pos = 1; pos <= 4; pos++) {
            min = Math.min(min, equips.getOrDefault(pos, 0));
        }
        return min == Integer.MAX_VALUE ? 0 : Math.max(0, min);
    }

    private long ownedAmount(PlayerProfile p, int itemId) {
        return switch (itemId) {
            case OriginalRewardService.GOLD -> p.getGold();
            case OriginalRewardService.DIAMOND -> p.getGems();
            case OriginalRewardService.HERO_EXP -> p.getHeroExp();
            case OriginalRewardService.BREAK_STONE -> p.getBreakthroughStones();
            default -> rewards.stackCount(p.getId(), itemId);
        };
    }

    private long ownedAmount(PlayerProfile p, int itemId, Map<Integer, Long> stacks) {
        return switch (itemId) {
            case OriginalRewardService.GOLD -> p.getGold();
            case OriginalRewardService.DIAMOND -> p.getGems();
            case OriginalRewardService.HERO_EXP -> p.getHeroExp();
            case OriginalRewardService.BREAK_STONE -> p.getBreakthroughStones();
            default -> stacks.getOrDefault(itemId, 0L);
        };
    }

    private void consumeCosts(PlayerProfile p, List<CostPair> costs) {
        for (CostPair c : costs) {
            if (c == null || c.count() <= 0) continue;
            long have = ownedAmount(p, c.itemId());
            if (have < c.count()) {
                throw new IllegalStateException("Không đủ " + items.name(c.itemId())
                        + " (cần " + c.count() + ", hiện có " + have + ").");
            }
        }
        for (CostPair c : costs) {
            if (c == null || c.count() <= 0) continue;
            switch (c.itemId()) {
                case OriginalRewardService.GOLD -> p.setGold(p.getGold() - c.count());
                case OriginalRewardService.DIAMOND -> p.setGems(p.getGems() - c.count());
                case OriginalRewardService.HERO_EXP -> p.setHeroExp(p.getHeroExp() - c.count());
                case OriginalRewardService.BREAK_STONE -> p.setBreakthroughStones(p.getBreakthroughStones() - c.count());
                default -> rewards.addStack(p.getId(), c.itemId(), -c.count());
            }
        }
    }

    private List<CostItemDto> toCostDtos(PlayerProfile p, CostPair mat, List<CostPair> extra, Map<Integer, Long> stacks) {
        List<CostPair> all = new ArrayList<>();
        if (mat != null && mat.count() > 0) all.add(mat);
        if (extra != null) {
            for (CostPair c : extra) if (c != null && c.count() > 0) all.add(c);
        }
        List<CostItemDto> out = new ArrayList<>();
        for (CostPair c : all) {
            var it = items.get(c.itemId());
            out.add(new CostItemDto(
                    c.itemId(),
                    items.name(c.itemId()),
                    it == null ? 4 : it.quality(),
                    it == null ? c.itemId() : it.icon(),
                    c.count(),
                    ownedAmount(p, c.itemId(), stacks)
            ));
        }
        return out;
    }

    private List<AttrValueDto> toAttrDtos(Map<Integer, Long> map) {
        List<AttrValueDto> out = new ArrayList<>();
        for (var e : map.entrySet()) {
            if (e.getValue() <= 0) continue;
            AttrMeta m = catalog.attr(e.getKey());
            out.add(new AttrValueDto(m.id(), m.name(), m.icon(), m.percent(), e.getValue()));
        }
        return out;
    }

    private Map<Integer, Long> computeDateAttrs(LevelSpec cfg, int exp, double suitMult) {
        Map<Integer, Long> m = new LinkedHashMap<>();
        if (cfg == null) return m;
        for (AttrPair a : cfg.attributes()) {
            m.merge(a.attrId(), a.value(), Long::sum);
        }
        for (AttrPair g : cfg.growAttributes()) {
            long add = (cfg.material() == null || cfg.exp() <= 0)
                    ? g.value()
                    : Math.floorDiv((long) exp * g.value(), cfg.exp());
            m.merge(g.attrId(), add, Long::sum);
        }
        if (suitMult > 1.0) {
            m.replaceAll((k, v) -> Math.round(v * suitMult));
        }
        return m;
    }

    private Map<Integer, Long> computeGiftAttrs(HeartenSpec hs, int sealCount, double giftMult) {
        Map<Integer, Long> m = new LinkedHashMap<>();
        if (hs == null) return m;
        for (AttrPair a : hs.holySealAttrs()) {
            long val = Math.round(a.value() * (long) sealCount * giftMult);
            m.merge(a.attrId(), val, Long::sum);
        }
        return m;
    }

    private Map<Integer, Long> computeRefineAttrsUpTo(int heartenId, int maxLv) {
        Map<Integer, Long> m = new LinkedHashMap<>();
        for (var e : catalog.refines(heartenId).entrySet()) {
            if (e.getKey() <= maxLv && e.getValue().attribute() != null) {
                AttrPair a = e.getValue().attribute();
                m.merge(a.attrId(), a.value(), Long::sum);
            }
        }
        return m;
    }

    private int findNextSkillUnlockLv(int heartenId, int curSkillLv, int maxSkillTotal) {
        int target = Math.min(curSkillLv + 1, maxSkillTotal);
        int maxLv = catalog.maxLevel(heartenId);
        for (int lv = 1; lv <= maxLv; lv++) {
            LevelSpec ls = catalog.level(heartenId, lv);
            if (ls != null && ls.maxSkillLv() >= target) return lv;
        }
        return maxLv;
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalSupportState st) {
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        Map<Integer, Integer> equips = readEquips(st.getEquipsJson());
        int suitStage = calcSuitStage(equips);
        EquipSuiteSpec activeSuite = suitStage > 0 ? catalog.suite(suitStage) : null;
        int activeSpriteStar = activeSuite != null ? activeSuite.spriteStar() : 0;
        double apptMult = activeSuite != null ? (1.0 + activeSuite.appointmentPct() / 10000.0) : 1.0;
        double giftMult = activeSuite != null ? (1.0 + activeSuite.giftPct() / 10000.0) : 1.0;

        Map<Integer, Long> totalBase = new LinkedHashMap<>();
        Map<Integer, Long> totalRefine = new LinkedHashMap<>();
        Map<Integer, Long> totalEquip = new LinkedHashMap<>();

        List<HeartenViewDto> heartenDtos = new ArrayList<>();
        for (HeartenSpec hs : catalog.heartens()) {
            HeartenProgress hp = progressMap.get(hs.id());
            boolean unlocked = hp != null;
            int lv = unlocked ? Math.max(1, Math.min(catalog.maxLevel(hs.id()), hp.lv)) : 1;
            int exp = unlocked ? Math.max(0, hp.exp) : 0;
            int sealCount = unlocked ? Math.max(0, hp.sealCount) : 0;
            int skillLv = unlocked ? Math.max(1, hp.skillLv) : 1;
            int refineLv = unlocked ? Math.max(0, hp.refineLv) : 0;

            int maxLv = catalog.maxLevel(hs.id());
            LevelSpec lvCfg = catalog.level(hs.id(), lv);
            LevelSpec maxLvCfg = catalog.level(hs.id(), maxLv);
            int maxSkillTotal = Math.min(catalog.maxSkillLevel(hs.skillGroupId()),
                    maxLvCfg != null ? maxLvCfg.maxSkillLv() : 10);
            int maxSealTotal = maxLvCfg != null ? maxLvCfg.maxSealNumber() : 100;
            int maxRefineTotal = maxLvCfg != null ? maxLvCfg.maxRefineLv() : 70;

            Map<Integer, Long> dateAttrs = computeDateAttrs(lvCfg, exp, apptMult);
            Map<Integer, Long> giftAttrs = computeGiftAttrs(hs, sealCount, giftMult);
            Map<Integer, Long> refAttrs = computeRefineAttrsUpTo(hs.id(), refineLv);
            Map<Integer, Long> refNextAttrs = computeRefineAttrsUpTo(hs.id(), Math.min(maxRefineTotal, refineLv + 1));
            Map<Integer, Long> refMaxAttrs = computeRefineAttrsUpTo(hs.id(), maxRefineTotal);

            if (unlocked) {
                dateAttrs.forEach((k, v) -> totalBase.merge(k, v, Long::sum));
                giftAttrs.forEach((k, v) -> totalBase.merge(k, v, Long::sum));
                refAttrs.forEach((k, v) -> totalRefine.merge(k, v, Long::sum));
            }

            SkillSpec curSk = catalog.skill(hs.skillGroupId(), skillLv);
            SkillSpec nextSk = catalog.skill(hs.skillGroupId(), skillLv + 1);
            RefineSpec curRef = catalog.refine(hs.id(), refineLv);

            SpriteViewDto spriteDto = null;
            if (!hs.sprites().isEmpty()) {
                SpriteSpec first = hs.sprites().get(0);
                int maxSpStar = hs.sprites().stream().mapToInt(SpriteSpec::star).max().orElse(3);
                int curSpStar = unlocked ? Math.min(maxSpStar, activeSpriteStar) : 0;
                SpriteSpec curSp = hs.sprites().stream().filter(s -> s.star() == curSpStar).findFirst().orElse(null);
                int nxtSpStar = Math.min(maxSpStar, curSpStar + 1);
                SpriteSpec nxtSp = hs.sprites().stream().filter(s -> s.star() == nxtSpStar).findFirst().orElse(first);
                spriteDto = new SpriteViewDto(
                        curSp != null ? curSp.id() : first.id(),
                        first.name(),
                        curSpStar,
                        maxSpStar,
                        first.icon(),
                        first.draw(),
                        curSp != null ? curSp.skillId() : first.skillId(),
                        curSp != null ? curSp.skillDesc() : "Chưa kích hoạt",
                        nxtSpStar,
                        curSpStar >= maxSpStar ? "Vui lòng đợi" : nxtSp.skillDesc()
                );
            }

            heartenDtos.add(new HeartenViewDto(
                    hs.id(),
                    hs.name(),
                    hs.quality(),
                    hs.icon(),
                    hs.description(),
                    hs.openDesc(),
                    hs.voices(),
                    unlocked,
                    unlocked && st.getDeployedHeartenId() == hs.id(),
                    hs.id() == 101 ? 0L : UNLOCK_GEM_COST,
                    lv,
                    maxLv,
                    exp,
                    lvCfg != null ? lvCfg.exp() : 0,
                    sealCount,
                    lvCfg != null ? lvCfg.maxSealNumber() : 1,
                    maxSealTotal,
                    skillLv,
                    lvCfg != null ? lvCfg.maxSkillLv() : 1,
                    maxSkillTotal,
                    findNextSkillUnlockLv(hs.id(), skillLv, maxSkillTotal),
                    refineLv,
                    lvCfg != null ? lvCfg.maxRefineLv() : 0,
                    maxRefineTotal,
                    hs.holySealItemId(),
                    hs.holySealName(),
                    ownedAmount(p, hs.holySealItemId(), stacks),
                    toAttrDtos(dateAttrs),
                    toAttrDtos(giftAttrs),
                    toAttrDtos(refAttrs),
                    toAttrDtos(refNextAttrs),
                    toAttrDtos(refMaxAttrs),
                    lv < maxLv && lvCfg != null ? toCostDtos(p, lvCfg.material(), lvCfg.consume(), stacks) : List.of(),
                    curSk != null ? curSk.skillId() : 0,
                    curSk != null ? curSk.name() : hs.name(),
                    curSk != null ? curSk.icon() : 0,
                    curSk != null ? curSk.description() : "",
                    nextSk != null ? nextSk.description() : "Đã đạt giới hạn kỹ năng của cấp hẹn",
                    curSk != null && skillLv < maxSkillTotal ? toCostDtos(p, curSk.material(), curSk.consume(), stacks) : List.of(),
                    curRef != null && refineLv < maxRefineTotal ? toCostDtos(p, curRef.material(), curRef.consume(), stacks) : List.of(),
                    spriteDto
            ));
        }

        List<EquipSlotDto> equipDtos = new ArrayList<>();
        boolean anyEquipNotMax = false;
        for (int pos = 1; pos <= 4; pos++) {
            int star = equips.getOrDefault(pos, 0);
            int maxStar = catalog.maxEquipStar(pos);
            if (star < maxStar) anyEquipNotMax = true;
            EquipStageSpec cur = catalog.equipStage(pos, star);
            EquipStageSpec next = catalog.equipStage(pos, Math.min(maxStar, star + 1));
            Map<Integer, Long> curMap = new LinkedHashMap<>();
            Map<Integer, Long> nextMap = new LinkedHashMap<>();
            if (cur != null && star > 0) {
                for (AttrPair a : cur.attributes()) {
                    curMap.merge(a.attrId(), a.value(), Long::sum);
                    totalEquip.merge(a.attrId(), a.value(), Long::sum);
                }
            }
            if (next != null) {
                for (AttrPair a : next.attributes()) {
                    nextMap.merge(a.attrId(), a.value(), Long::sum);
                }
            }
            equipDtos.add(new EquipSlotDto(
                    pos,
                    star,
                    maxStar,
                    cur != null ? cur.itemId() : (1402001 + pos * 100),
                    cur != null ? cur.name() : ("Linh Thú #" + pos),
                    cur != null ? cur.typeDesc() : "Linh Thú",
                    toAttrDtos(curMap),
                    toAttrDtos(nextMap),
                    star < maxStar && cur != null ? toCostDtos(p, null, cur.consume(), stacks) : List.of()
            ));
        }

        if (activeSuite != null) {
            for (AttrPair a : activeSuite.attributes()) {
                totalEquip.merge(a.attrId(), a.value(), Long::sum);
            }
        }

        List<EquipSuiteDto> suiteDtos = catalog.suites().stream()
                .map(s -> new EquipSuiteDto(
                        s.stage(), s.spriteStar(), s.appointmentPct(), s.giftPct(),
                        s.description(), suitStage >= s.stage()
                )).toList();

        List<EquipHandbookDto> bookDtos = catalog.equipHandbook().stream()
                .map(b -> new EquipHandbookDto(b.pos(), b.itemId(), b.name(), b.star(), b.description(), b.source()))
                .toList();

        LocalDate today = GameTime.today();
        boolean canClaimDailyBox = anyEquipNotMax && (st.getDailyBoxDate() == null || !st.getDailyBoxDate().equals(today));

        return new OverviewDto(
                st.getFreeCount(),
                catalog.freeCapVip0(),
                secondsToNextRegen(st),
                catalog.resetSkillGemCost(),
                st.getDeployedHeartenId(),
                suitStage,
                activeSpriteStar,
                canClaimDailyBox,
                heartenDtos,
                equipDtos,
                suiteDtos,
                bookDtos,
                toAttrDtos(totalBase),
                toAttrDtos(totalRefine),
                toAttrDtos(totalEquip)
        );
    }

    /** Toàn bộ thuộc tính chuẩn TAB_Attribute (phẳng + % + phụ) của Hệ thống Tiếp Ứng gốc cho toàn đội hình. */
    public Map<Integer, Long> computeTeamAttrMap(Long playerId) {
        if (playerId == null) return Map.of();
        OriginalSupportState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return Map.of();
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        Map<Integer, Integer> equips = readEquips(st.getEquipsJson());
        int suitStage = calcSuitStage(equips);
        EquipSuiteSpec activeSuite = suitStage > 0 ? catalog.suite(suitStage) : null;
        double apptMult = activeSuite != null ? (1.0 + activeSuite.appointmentPct() / 10000.0) : 1.0;
        double giftMult = activeSuite != null ? (1.0 + activeSuite.giftPct() / 10000.0) : 1.0;

        Map<Integer, Long> totals = new LinkedHashMap<>();
        for (var entry : progressMap.entrySet()) {
            HeartenSpec hs = catalog.hearten(entry.getKey());
            if (hs == null) continue;
            HeartenProgress p = entry.getValue();
            LevelSpec lvCfg = catalog.level(hs.id(), Math.max(1, Math.min(catalog.maxLevel(hs.id()), p.lv)));
            computeDateAttrs(lvCfg, p.exp, apptMult).forEach((k, v) -> totals.merge(k, v, Long::sum));
            computeGiftAttrs(hs, p.sealCount, giftMult).forEach((k, v) -> totals.merge(k, v, Long::sum));
            computeRefineAttrsUpTo(hs.id(), p.refineLv).forEach((k, v) -> totals.merge(k, v, Long::sum));
        }
        for (int pos = 1; pos <= 4; pos++) {
            int star = equips.getOrDefault(pos, 0);
            if (star <= 0) continue;
            EquipStageSpec es = catalog.equipStage(pos, star);
            if (es == null) continue;
            for (AttrPair a : es.attributes()) {
                totals.merge(a.attrId(), a.value(), Long::sum);
            }
        }
        if (activeSuite != null) {
            for (AttrPair a : activeSuite.attributes()) {
                totals.merge(a.attrId(), a.value(), Long::sum);
            }
        }
        return totals;
    }

    /** Hào quang cộng chỉ số phẳng tương thích ngược từ Hệ thống Tiếp Ứng gốc (HP/Công/Thủ/Tốc). */
    public DuelDiskService.DuelDiskFlatAura computeTeamAura(Long playerId) {
        Map<Integer, Long> totals = computeTeamAttrMap(playerId);
        if (totals.isEmpty()) return null;
        long hp = totals.getOrDefault(2, 0L) + totals.getOrDefault(6, 0L);
        long atk = totals.getOrDefault(3, 0L) + totals.getOrDefault(7, 0L);
        long def = totals.getOrDefault(4, 0L) + totals.getOrDefault(8, 0L);
        long spd = totals.getOrDefault(5, 0L) + totals.getOrDefault(9, 0L);
        long power = Math.round(hp * 0.15 + atk * 1.6 + def * 2.0 + spd * 8.0);
        return new DuelDiskService.DuelDiskFlatAura(hp, atk, def, (int) Math.min(Integer.MAX_VALUE, spd), power);
    }

    // ==================== API OPERATIONS ====================

    @Transactional
    public OverviewDto overview() {
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        stateRepo.save(st);
        return buildOverview(p, st);
    }

    @Transactional
    public ActionResultDto freeDate(boolean oneKey) {
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        if (st.getFreeCount() <= 0) {
            throw new IllegalStateException("Không có lượt hẹn có thể dùng.");
        }
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        List<Integer> upgradable = new ArrayList<>();
        for (var e : progressMap.entrySet()) {
            if (e.getValue().lv < catalog.maxLevel(e.getKey())) {
                upgradable.add(e.getKey());
            }
        }
        if (upgradable.isEmpty()) {
            throw new IllegalStateException("Tiếp ứng của bạn đã đạt cấp tối đa toàn bộ.");
        }

        int uses = oneKey ? st.getFreeCount() : 1;
        List<FreeDateEntryDto> results = new ArrayList<>();
        boolean anyLvUp = false;
        Integer lvUpId = null, lvUpOld = null, lvUpNew = null;
        ThreadLocalRandom rng = ThreadLocalRandom.current();

        for (int i = 0; i < uses; i++) {
            upgradable.removeIf(hid -> progressMap.get(hid).lv >= catalog.maxLevel(hid));
            if (upgradable.isEmpty()) break;
            int hid = upgradable.get(rng.nextInt(upgradable.size()));
            HeartenProgress hp = progressMap.get(hid);
            HeartenSpec hs = catalog.hearten(hid);
            LevelSpec cfg = catalog.level(hid, hp.lv);
            if (cfg == null) break;
            int oldLv = hp.lv;
            int addExp = rng.nextInt(Math.max(1, cfg.growMin()), Math.max(cfg.growMin() + 1, cfg.growMax() + 1));
            hp.exp += addExp;
            if (hp.exp >= cfg.exp() && hp.lv < catalog.maxLevel(hid)) {
                hp.exp -= cfg.exp();
                hp.lv += 1;
                if (hp.lv >= catalog.maxLevel(hid)) {
                    hp.exp = 0;
                }
                anyLvUp = true;
                lvUpId = hid;
                lvUpOld = oldLv;
                lvUpNew = hp.lv;
            }
            st.setFreeCount(st.getFreeCount() - 1);
            results.add(new FreeDateEntryDto(hid, hs != null ? hs.name() : ("#" + hid), hs != null ? hs.icon() : 1, addExp, oldLv, hp.lv));
        }

        st.setHeartensJson(writeJson(progressMap));
        stateRepo.save(st);
        return new ActionResultDto(
                oneKey ? ("Hẹn nhanh hoàn tất (" + results.size() + " lượt)!") : "Hẹn ngẫu nhiên thành công!",
                anyLvUp, lvUpId, lvUpOld, lvUpNew, results, List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto unlockHearten(int heartenId) {
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        if (progressMap.containsKey(heartenId)) {
            throw new IllegalStateException("Bạn đã sở hữu " + hs.name() + " rồi.");
        }
        if (heartenId != 101) {
            consumeCosts(p, List.of(new CostPair(OriginalRewardService.DIAMOND, UNLOCK_GEM_COST)));
        }
        progressMap.put(heartenId, new HeartenProgress());
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã kết duyên thành công với " + hs.name() + "!",
                false, heartenId, 0, 1, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto unlockAllHeartens() {
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        List<HeartenSpec> locked = catalog.heartens().stream()
                .filter(hs -> !progressMap.containsKey(hs.id()))
                .toList();
        if (locked.isEmpty()) {
            return new ActionResultDto(
                    "Bạn đã mở khóa toàn bộ 10 nhân vật Tiếp Ứng!",
                    false, 0, null, null, List.of(), List.of(), buildOverview(p, st)
            );
        }
        long totalGems = 0L;
        for (HeartenSpec hs : locked) {
            if (hs.id() != 101 && !devKeepResources) {
                totalGems += UNLOCK_GEM_COST;
            }
        }
        if (totalGems > 0L) {
            consumeCosts(p, List.of(new CostPair(OriginalRewardService.DIAMOND, totalGems)));
        }
        for (HeartenSpec hs : locked) {
            progressMap.put(hs.id(), new HeartenProgress());
        }
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã kết duyên mở khóa toàn bộ " + locked.size() + " nhân vật Tiếp Ứng còn lại!",
                false, locked.get(0).id(), 0, 1, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto dateHearten(int heartenId, boolean autoToNextLv) {
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(heartenId);
        if (hp == null) throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        int maxLv = catalog.maxLevel(heartenId);
        if (hp.lv >= maxLv) throw new IllegalStateException(hs.name() + " đã đạt cấp Hẹn tối đa.");

        int oldLv = hp.lv;
        int steps = autoToNextLv ? 25 : 1;
        int done = 0;
        int totalExp = 0;
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        for (int i = 0; i < steps; i++) {
            if (hp.lv >= maxLv) break;
            LevelSpec cfg = catalog.level(heartenId, hp.lv);
            if (cfg == null) break;
            List<CostPair> costs = new ArrayList<>();
            if (cfg.material() != null) costs.add(cfg.material());
            costs.addAll(cfg.consume());
            try {
                consumeCosts(p, costs);
            } catch (IllegalStateException ex) {
                if (done == 0) throw ex;
                break;
            }
            int addExp = rng.nextInt(Math.max(1, cfg.growMin()), Math.max(cfg.growMin() + 1, cfg.growMax() + 1));
            hp.exp += addExp;
            totalExp += addExp;
            done++;
            if (hp.exp >= cfg.exp()) {
                hp.exp -= cfg.exp();
                hp.lv += 1;
                if (hp.lv >= maxLv) {
                    hp.exp = 0;
                }
                if (autoToNextLv) break; // dừng khi lên đúng 1 cấp
            }
        }
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        boolean leveledUp = hp.lv > oldLv;
        return new ActionResultDto(
                leveledUp ? ("Hẹn hò thành công! " + hs.name() + " tăng lên Lv." + hp.lv + "!")
                        : ("Hẹn hò thành công! EXP Hẹn +" + totalExp),
                leveledUp, heartenId, oldLv, hp.lv, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto giftHearten(int heartenId, int count) {
        if (count <= 0) throw new IllegalArgumentException("Lúc số quà bằng 0 không thể tặng.");
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(heartenId);
        if (hp == null) throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        LevelSpec cfg = catalog.level(heartenId, hp.lv);
        int cap = cfg != null ? cfg.maxSealNumber() : 1;
        if (hp.sealCount >= cap) {
            throw new IllegalStateException("Hiện đã đạt giới hạn tặng của cấp quà (" + cap + ").");
        }
        int give = Math.min(count, cap - hp.sealCount);
        consumeCosts(p, List.of(new CostPair(hs.holySealItemId(), give)));
        hp.sealCount += give;
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Tặng thành công " + give + "× " + hs.holySealName() + " cho " + hs.name() + "!",
                false, heartenId, hp.lv, hp.lv, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto skillUp(int heartenId) {
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(heartenId);
        if (hp == null) throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        LevelSpec cfg = catalog.level(heartenId, hp.lv);
        int maxSkillTotal = catalog.maxSkillLevel(hs.skillGroupId());
        int cap = Math.min(maxSkillTotal, cfg != null ? cfg.maxSkillLv() : 1);
        if (hp.skillLv >= maxSkillTotal) {
            throw new IllegalStateException("Kỹ năng Tiếp Ứng đã đạt cấp tối đa (" + maxSkillTotal + ").");
        }
        if (hp.skillLv >= cap) {
            throw new IllegalStateException("Đã đạt giới hạn kỹ năng của cấp hẹn (tăng cấp Hẹn để mở tiếp).");
        }
        SkillSpec curSk = catalog.skill(hs.skillGroupId(), hp.skillLv);
        if (curSk == null) throw new IllegalStateException("Thiếu cấu hình kỹ năng Tiếp Ứng.");
        List<CostPair> costs = new ArrayList<>();
        if (curSk.material() != null) costs.add(curSk.material());
        costs.addAll(curSk.consume());
        consumeCosts(p, costs);
        hp.skillLv += 1;
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Tăng cấp kỹ năng thành công (" + curSk.name() + " Lv." + hp.skillLv + ")!",
                false, heartenId, hp.lv, hp.lv, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto resetSkill(int heartenId) {
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(heartenId);
        if (hp == null) throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        if (hp.skillLv <= 1) throw new IllegalStateException("Kỹ năng đang ở Lv.1, không cần cài lại.");

        consumeCosts(p, List.of(new CostPair(OriginalRewardService.DIAMOND, catalog.resetSkillGemCost())));
        Map<Integer, Long> refund = new LinkedHashMap<>();
        for (int lv = 1; lv < hp.skillLv; lv++) {
            SkillSpec sk = catalog.skill(hs.skillGroupId(), lv);
            if (sk == null) continue;
            if (sk.material() != null) refund.merge(sk.material().itemId(), sk.material().count(), Long::sum);
            for (CostPair c : sk.consume()) refund.merge(c.itemId(), c.count(), Long::sum);
        }
        hp.skillLv = 1;
        List<ItemStack> stacks = refund.entrySet().stream()
                .map(e -> new ItemStack(e.getKey(), e.getValue())).toList();
        List<GrantedItem> granted = stacks.isEmpty() ? List.of() : rewards.grant(p, stacks).items();
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã cài lại kỹ năng " + hs.name() + " về Lv.1 và hoàn trả toàn bộ vật liệu!",
                false, heartenId, hp.lv, hp.lv, List.of(), granted, buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto refineHearten(int heartenId) {
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(heartenId);
        if (hp == null) throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        LevelSpec cfg = catalog.level(heartenId, hp.lv);
        int cap = cfg != null ? cfg.maxRefineLv() : 0;
        if (hp.refineLv >= cap) {
            throw new IllegalStateException("Hiện đã đạt giới hạn du lịch của cấp hẹn (" + cap + ").");
        }
        RefineSpec curRef = catalog.refine(heartenId, hp.refineLv);
        if (curRef == null) throw new IllegalStateException("Đã đạt cấp du lịch tối đa.");
        List<CostPair> costs = new ArrayList<>();
        if (curRef.material() != null) costs.add(curRef.material());
        costs.addAll(curRef.consume());
        consumeCosts(p, costs);
        hp.refineLv += 1;
        st.setHeartensJson(writeJson(progressMap));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Du Lịch thành công! Cấp du lịch tăng lên Lv." + hp.refineLv + "!",
                false, heartenId, hp.lv, hp.lv, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto upgradeEquip(int pos) {
        if (pos < 1 || pos > 4) throw new IllegalArgumentException("Vị trí Linh Thú không hợp lệ: " + pos);
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        Map<Integer, Integer> equips = readEquips(st.getEquipsJson());
        int star = equips.getOrDefault(pos, 0);
        int maxStar = catalog.maxEquipStar(pos);
        if (star >= maxStar) throw new IllegalStateException("Linh Thú này đã đạt bậc tối đa.");
        EquipStageSpec cfg = catalog.equipStage(pos, star);
        if (cfg == null) throw new IllegalStateException("Thiếu cấu hình Linh Thú.");
        consumeCosts(p, cfg.consume());
        equips.put(pos, star + 1);
        st.setEquipsJson(writeJson(equips));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                star == 0 ? ("Kích hoạt thành công " + cfg.name() + "!")
                        : ("Tăng bậc thành công " + cfg.name() + " lên Bậc " + (star + 1) + "!"),
                false, null, null, null, List.of(), List.of(), buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto claimDailyBox() {
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        LocalDate today = GameTime.today();
        if (today.equals(st.getDailyBoxDate())) {
            throw new IllegalStateException("Hôm nay bạn đã nhận quà Linh Thú rồi.");
        }
        st.setDailyBoxDate(today);
        List<ItemStack> stacks = List.of(
                new ItemStack(ITEM_ROSE, 200),
                new ItemStack(ITEM_AMULET, 40),
                new ItemStack(ITEM_SHELL, 5)
        );
        List<GrantedItem> granted = rewards.grant(p, stacks).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã nhận rương quà Tiếp Ứng hàng ngày!",
                false, null, null, null, List.of(), granted, buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto deployHearten(int heartenId) {
        PlayerProfile p = lockedPlayer();
        OriginalSupportState st = ensureState(p);
        if (heartenId == 0) {
            st.setDeployedHeartenId(0);
            stateRepo.save(st);
            return new ActionResultDto("Đã hủy Tiếp Ứng xuất chiến.", false, 0, null, null, List.of(), List.of(), buildOverview(p, st));
        }
        HeartenSpec hs = catalog.hearten(heartenId);
        if (hs == null) throw new IllegalArgumentException("Không tìm thấy Tiếp Ứng #" + heartenId);
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        if (!progressMap.containsKey(heartenId)) {
            throw new IllegalStateException("Bạn chưa kết duyên với " + hs.name() + ".");
        }
        st.setDeployedHeartenId(heartenId);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã chọn " + hs.name() + " xuất chiến Tiếp Ứng!",
                false, heartenId, null, null, List.of(), List.of(), buildOverview(p, st)
        );
    }

    /** Tiếp Ứng đang xuất chiến để người khác xem (UIChatAdd:drawHearten); null nếu chưa cử ai. */
    public com.academy.arena.dto.OriginalPlayerViewDtos.HeartenDto publicView(Long playerId) {
        OriginalSupportState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || st.getDeployedHeartenId() <= 0) return null;
        HeartenSpec hs = catalog.hearten(st.getDeployedHeartenId());
        HeartenProgress hp = readHeartens(st.getHeartensJson()).get(st.getDeployedHeartenId());
        if (hs == null || hp == null) return null;
        SkillSpec sk = catalog.skill(hs.skillGroupId(), Math.max(1, hp.skillLv));
        return new com.academy.arena.dto.OriginalPlayerViewDtos.HeartenDto(hs.id(), hs.name(), hs.icon(), hs.quality(),
                hp.lv, hp.skillLv, sk == null ? hs.name() : sk.name(), sk == null ? 0 : sk.icon(),
                sk == null ? "" : sk.description());
    }

    /** Dựng đặc tả kỹ năng Tiếp Ứng đang xuất chiến (TAB_Hearten + TAB_Rule[34]) cho CombatEngineService. */
    public CombatEngineService.SupportCombatSpec buildCombatSpec(Long playerId) {
        if (playerId == null) return null;
        OriginalSupportState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null || st.getDeployedHeartenId() <= 0) return null;
        int hid = st.getDeployedHeartenId();
        HeartenSpec hs = catalog.hearten(hid);
        if (hs == null) return null;
        Map<Integer, HeartenProgress> progressMap = readHeartens(st.getHeartensJson());
        HeartenProgress hp = progressMap.get(hid);
        if (hp == null) return null;
        int skillLv = Math.max(1, Math.min(catalog.maxSkillLevel(hs.skillGroupId()), hp.skillLv));
        SkillSpec sk = catalog.skill(hs.skillGroupId(), skillLv);
        if (sk == null) sk = catalog.skill(hs.skillGroupId(), 1);
        Map<Integer, Integer> equips = readEquips(st.getEquipsJson());
        int suitStage = calcSuitStage(equips);
        EquipSuiteSpec activeSuite = suitStage > 0 ? catalog.suite(suitStage) : null;
        int activeSpriteStar = activeSuite != null ? activeSuite.spriteStar() : 0;
        int maxSpStar = hs.sprites() != null && !hs.sprites().isEmpty()
                ? hs.sprites().stream().mapToInt(SpriteSpec::star).max().orElse(3)
                : 0;
        int spriteStar = Math.min(maxSpStar, activeSpriteStar);
        String spriteName = (hs.sprites() != null && !hs.sprites().isEmpty())
                ? hs.sprites().get(0).name()
                : "";
        return new CombatEngineService.SupportCombatSpec(
                hs.id(),
                hs.name(),
                hs.icon(),
                sk != null ? sk.name() : hs.name(),
                skillLv,
                spriteStar,
                spriteName
        );
    }
}
