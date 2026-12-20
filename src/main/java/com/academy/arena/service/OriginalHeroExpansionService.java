package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.*;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroExpansionDtos.*;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Service hợp nhất 6 hệ thống mở rộng trên màn tướng gốc (UIMyHero):
 * E7 (Vũ Khí Độc Quyền, Bổ Hoàn, Tùy Tùng), E6 (Stand / Thế Thân), E5 (Máy Dẫn Lực), E3 (Totem).
 */
@Service
public class OriginalHeroExpansionService {

    public record HeroExpansionBonus(
            long flatHp, long flatAtk, long flatDef, int flatSpd,
            double hpPct, double atkPct, double critRate, double dmgBonus, double dmgReduct, long extraPower
    ) {
        public boolean isEmpty() {
            return flatHp == 0 && flatAtk == 0 && flatDef == 0 && flatSpd == 0
                    && hpPct == 0 && atkPct == 0 && critRate == 0 && dmgBonus == 0 && dmgReduct == 0;
        }
    }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroExpansionStateRepository stateRepo;
    private final OriginalHeroExpansionCatalog catalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewards;
    private final ObjectMapper mapper;
    private final boolean starterTestMode;
    private final boolean devKeepResources;

    public OriginalHeroExpansionService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroExpansionStateRepository stateRepo,
            OriginalHeroExpansionCatalog catalog,
            OriginalHeroCatalog heroCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewards,
            ObjectMapper mapper,
            @Value("${academy.starter.test-mode:true}") boolean starterTestMode,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.heroCatalog = heroCatalog;
        this.itemCatalog = itemCatalog;
        this.rewards = rewards;
        this.mapper = mapper;
        this.starterTestMode = starterTestMode;
        this.devKeepResources = devKeepResources;
    }

    private PlayerProfile lockedPlayer() {
        return bootstrap.getOrCreateDefaultPlayerForUpdate();
    }

    private OriginalHeroInstance requireOwnedHero(PlayerProfile p, long heroInstanceId) {
        OriginalHeroInstance inst = heroRepo.findById(heroInstanceId)
                .orElseThrow(() -> new IllegalArgumentException("Không tìm thấy bản thể Anh Hùng #" + heroInstanceId));
        if (!Objects.equals(inst.getPlayerId(), p.getId())) {
            throw new IllegalArgumentException("Bản thể Anh Hùng không thuộc sở hữu của bạn.");
        }
        return inst;
    }

    private OriginalHeroExpansionState ensureState(PlayerProfile p, OriginalHeroInstance hero) {
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(hero.getId())
                .orElseGet(() -> stateRepo.save(new OriginalHeroExpansionState(p.getId(), hero.getId())));
        ensureDevMaterials(p, hero);
        return st;
    }

    private void ensureDevMaterials(PlayerProfile p, OriginalHeroInstance hero) {
        if (!starterTestMode && !devKeepResources) return;
        topUp(p.getId(), 1114, 1500, 3000); // Nguyên liệu Vũ Khí Độc Quyền
        topUp(p.getId(), 1115, 10, 25);     // Đá Tiến Bậc Vũ Khí Độc Quyền
        topUp(p.getId(), 1032, 20, 60);     // Hạt nhân Bổ Hoàn / Thức Tỉnh
        topUp(p.getId(), 1173, 150, 400);   // Tùy Tùng nâng bậc
        topUp(p.getId(), 1174, 100, 300);   // Tùy Tùng tẩy luyện
        topUp(p.getId(), 1175, 20, 60);     // Khóa Tùy Tùng
        topUp(p.getId(), 1179, 1500, 4000); // Tinh Hoa Stand
        topUp(p.getId(), 1038, 30, 80);     // Đá Tiến Bậc Totem
        topUp(p.getId(), 1039, 100, 300);   // Đá Cường Hóa Totem
        // Stand icon item cho tướng có Stand
        StandSpec sp = catalog.standForHero(hero.getOriginalHeroId().intValue());
        if (sp != null && sp.icon() > 0) {
            topUp(p.getId(), sp.icon(), 3, 6);
        }
        // Máy Dẫn Lực & Bảo Thạch mẫu
        for (OrbmentSpec os : catalog.allOrbments()) {
            if (os.icon() > 0) topUp(p.getId(), os.icon(), 2, 5);
        }
        for (OrbmentGem og : catalog.allOrbmentGems()) {
            if (og.level() == 1 && og.itemId() > 0) {
                topUp(p.getId(), og.itemId(), 4, 8);
            }
        }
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
            case OriginalRewardService.HERO_EXP -> p.getHeroExp();
            case OriginalRewardService.BREAK_STONE -> p.getBreakthroughStones();
            default -> rewards.stackCount(p.getId(), itemId);
        };
    }

    private void consumePairs(PlayerProfile p, List<Pair> costs) {
        if (costs == null || costs.isEmpty()) return;
        for (Pair c : costs) {
            if (c.val() <= 0) continue;
            long have = ownedAmount(p, c.id());
            if (have < c.val()) {
                throw new IllegalStateException("Không đủ " + itemCatalog.name(c.id())
                        + " (cần " + c.val() + ", hiện có " + have + ").");
            }
        }
        for (Pair c : costs) {
            if (c.val() <= 0) continue;
            switch (c.id()) {
                case OriginalRewardService.GOLD -> p.setGold(p.getGold() - c.val());
                case OriginalRewardService.DIAMOND -> p.setGems(p.getGems() - c.val());
                case OriginalRewardService.HERO_EXP -> p.setHeroExp(p.getHeroExp() - c.val());
                case OriginalRewardService.BREAK_STONE -> p.setBreakthroughStones(p.getBreakthroughStones() - c.val());
                default -> rewards.addStack(p.getId(), c.id(), -c.val());
            }
        }
    }

    private List<CostDto> toCostDtos(PlayerProfile p, List<Pair> pairs) {
        if (pairs == null || pairs.isEmpty()) return List.of();
        List<CostDto> out = new ArrayList<>();
        for (Pair c : pairs) {
            if (c.val() <= 0) continue;
            var it = itemCatalog.get(c.id());
            out.add(new CostDto(
                    c.id(),
                    itemCatalog.name(c.id()),
                    it == null ? c.id() : (int) it.icon(),
                    it == null ? 3 : it.quality(),
                    c.val(),
                    ownedAmount(p, c.id())
            ));
        }
        return out;
    }

    private List<AttrDto> toAttrDtos(Map<Integer, Long> attrMap) {
        List<AttrDto> out = new ArrayList<>();
        for (var e : attrMap.entrySet()) {
            if (e.getValue() == null || e.getValue() == 0L) continue;
            AttrMeta m = catalog.attr(e.getKey());
            out.add(new AttrDto(m.id(), m.name(), e.getValue(), m.percent(), m.icon()));
        }
        return out;
    }

    private static void addPairs(Map<Integer, Long> target, List<Pair> pairs) {
        if (pairs == null) return;
        for (Pair p : pairs) {
            if (p.id() > 0 && p.val() != 0) {
                target.merge(p.id(), p.val(), Long::sum);
            }
        }
    }

    // ==================== COMBAT BONUS AGGREGATION ====================

    public Map<Integer, Long> computeHeroAttrMap(Long heroInstanceId) {
        if (heroInstanceId == null) {
            return Map.of();
        }
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(heroInstanceId).orElse(null);
        if (st == null) {
            return Map.of();
        }
        OriginalHeroInstance hero = heroRepo.findById(heroInstanceId).orElse(null);
        int origHeroId = hero != null ? hero.getOriginalHeroId().intValue() : 0;
        return collectAttrsFromState(st, origHeroId);
    }

    public HeroExpansionBonus computeHeroBonus(Long heroInstanceId) {
        if (heroInstanceId == null) {
            return new HeroExpansionBonus(0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        }
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(heroInstanceId).orElse(null);
        if (st == null) {
            return new HeroExpansionBonus(0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        }
        OriginalHeroInstance hero = heroRepo.findById(heroInstanceId).orElse(null);
        int origHeroId = hero != null ? hero.getOriginalHeroId().intValue() : 0;
        return computeBonusFromState(st, origHeroId);
    }

    private Map<Integer, Long> collectAttrsFromState(OriginalHeroExpansionState st, int origHeroId) {
        Map<Integer, Long> sum = new LinkedHashMap<>();

        // 1. Exclusive Weapon
        ExclusiveWeapon ew = catalog.exclusiveForHero(origHeroId);
        if (ew != null && st.isExclusiveActivated()) {
            ExclusiveLevel lv = catalog.exclusiveLevel(ew.lvType(), Math.max(1, st.getExclusiveLevel()));
            if (lv != null) addPairs(sum, lv.attributes());
            ExclusiveGrade gr = catalog.exclusiveGrade(ew.id(), st.getExclusiveGrade());
            if (gr != null) addPairs(sum, gr.attributes());
        }

        // 2. AidProject
        Integer aidGroup = catalog.aidGroupForHero(origHeroId);
        if (aidGroup != null && st.getAidStarId() > 0) {
            for (AidNode n : catalog.aidNodes(aidGroup, st.getAidTree())) {
                if (n.starId() <= st.getAidStarId()) {
                    addPairs(sum, n.attributes());
                }
            }
        }

        // 3. Follower
        if (st.getFollowerGrade() > 0) {
            FollowerGrade fg = catalog.followerGrade(st.getFollowerGrade());
            if (fg != null) addPairs(sum, fg.baseAttrs());
            for (FollowerStatDto fs : readFollowerStats(st.getFollowerStatsJson())) {
                sum.merge(fs.attrId(), (long) fs.value(), Long::sum);
            }
        }

        // 4. Stand
        StandSpec sp = catalog.standForHero(origHeroId);
        if (sp != null && st.isStandActivated()) {
            if (st.getStandHpBonus() > 0) sum.merge(6, st.getStandHpBonus(), Long::sum);
            if (st.getStandAtkBonus() > 0) sum.merge(7, st.getStandAtkBonus(), Long::sum);
            if (st.getStandCritResBonus() > 0) sum.merge(120, st.getStandCritResBonus(), Long::sum);
            for (StandGrade sg : catalog.standGrades(sp.id())) {
                if (sg.grade() <= st.getStandGrade()) {
                    addPairs(sum, sg.attributes());
                }
            }
        }

        // 5. Orbment
        if (st.getOrbmentId() > 0) {
            OrbmentSpec os = catalog.orbment(st.getOrbmentId());
            if (os != null) {
                OrbmentStar star = catalog.orbmentStar(os.starId(), Math.max(1, st.getOrbmentStar()));
                if (star != null) addPairs(sum, star.attributes());
                Map<Integer, Integer> gems = readIntMap(st.getOrbmentGemsJson());
                for (Integer gemId : gems.values()) {
                    OrbmentGem g = catalog.orbmentGem(gemId);
                    if (g != null) addPairs(sum, g.attributes());
                }
            }
        }

        // 6. Totem (cộng dồn toàn bộ Lv.1..level và Grade 1..grade chuẩn UICardRaise:att)
        if (st.getTotemId() > 0) {
            collectTotemAttrs(sum, st.getTotemId(), Math.max(1, st.getTotemLevel()), Math.max(1, st.getTotemGrade()));
        }
        return sum;
    }

    /** Cộng dồn thuộc tính Totem từ TAB_TotemLevel (1..level) + TAB_TotemGrade (1..grade) theo UICardRaise.lua:302-320. */
    private void collectTotemAttrs(Map<Integer, Long> target, int totemId, int level, int grade) {
        if (totemId <= 0) return;
        for (int lv = 1; lv <= level; lv++) {
            TotemLevel tl = catalog.totemLevel(totemId, lv);
            if (tl != null) addPairs(target, tl.attributes());
        }
        for (TotemGrade tg : catalog.totemGrades(totemId)) {
            if (tg.grade() <= grade) {
                addPairs(target, tg.attributes());
            }
        }
    }

    /** Tính 100% vật liệu hoàn trả khi cài lại Thẻ Tarot theo Luật 86 #5 & UICardRaiseSell.lua:71-95. */
    private List<Pair> computeTotemResetRefundPairs(int totemId, int level, int grade) {
        if (totemId <= 0 || (level <= 1 && grade <= 1)) return List.of();
        Map<Integer, Long> merged = new LinkedHashMap<>();
        for (int lv = 1; lv < level; lv++) {
            TotemLevel tl = catalog.totemLevel(totemId, lv);
            if (tl != null) addPairs(merged, tl.cost());
        }
        for (TotemGrade tg : catalog.totemGrades(totemId)) {
            if (tg.grade() < grade) {
                addPairs(merged, tg.cost());
            }
        }
        List<Pair> out = new ArrayList<>();
        for (var e : merged.entrySet()) {
            if (e.getKey() > 0 && e.getValue() != null && e.getValue() > 0) {
                out.add(new Pair(e.getKey(), e.getValue()));
            }
        }
        return out;
    }

    private List<GrantedItem> grantRefundPairs(PlayerProfile p, List<Pair> pairs) {
        if (pairs == null || pairs.isEmpty()) return List.of();
        List<ItemStack> stacks = pairs.stream()
                .filter(pair -> pair.id() > 0 && pair.val() > 0)
                .map(pair -> new ItemStack(pair.id(), pair.val()))
                .toList();
        if (stacks.isEmpty()) return List.of();
        return rewards.grant(p, stacks).items();
    }

    private HeroExpansionBonus computeBonusFromState(OriginalHeroExpansionState st, int origHeroId) {
        Map<Integer, Long> sum = collectAttrsFromState(st, origHeroId);

        long flatHp = sum.getOrDefault(2, 0L) + sum.getOrDefault(6, 0L) + sum.getOrDefault(22, 0L);
        long flatAtk = sum.getOrDefault(3, 0L) + sum.getOrDefault(7, 0L) + sum.getOrDefault(23, 0L);
        long flatDef = sum.getOrDefault(4, 0L) + sum.getOrDefault(8, 0L) + sum.getOrDefault(24, 0L);
        int flatSpd = (int) (sum.getOrDefault(5, 0L) + sum.getOrDefault(9, 0L) + sum.getOrDefault(25, 0L));
        double hpPct = sum.getOrDefault(10, 0L) / 10000.0;
        double atkPct = sum.getOrDefault(11, 0L) / 10000.0;
        double critRate = (sum.getOrDefault(102, 0L) + sum.getOrDefault(125, 0L)) / 10000.0;
        double dmgBonus = (sum.getOrDefault(109, 0L) + sum.getOrDefault(121, 0L)
                + Math.max(sum.getOrDefault(14, 0L), sum.getOrDefault(15, 0L))) / 10000.0;
        double dmgReduct = (sum.getOrDefault(110, 0L) + sum.getOrDefault(122, 0L)
                + Math.max(sum.getOrDefault(16, 0L), sum.getOrDefault(17, 0L))) / 10000.0;

        long extraPower = Math.max(0L, Math.round(
                flatHp * 0.08 + flatAtk * 1.2 + flatDef * 2.0 + flatSpd * 18.0
                        + (hpPct + atkPct + critRate + dmgBonus + dmgReduct) * 8000.0
        ));
        return new HeroExpansionBonus(flatHp, flatAtk, flatDef, flatSpd, hpPct, atkPct, critRate, dmgBonus, dmgReduct, extraPower);
    }

    // ==================== OVERVIEW ====================

    @Transactional
    public OverviewDto getOverview(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        return buildOverview(p, hero, st);
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalHeroInstance hero, OriginalHeroExpansionState st) {
        int origHeroId = hero.getOriginalHeroId().intValue();
        var heroJson = heroCatalog.getHero(origHeroId);
        String heroName = heroJson != null ? heroJson.path("name").asText("Anh Hùng #" + origHeroId) : "Anh Hùng #" + origHeroId;

        ExclusiveDto exclusiveDto = buildExclusiveDto(p, origHeroId, st);
        AidProjectDto aidDto = buildAidDto(p, origHeroId, hero.getStars(), st);
        FollowerDto followerDto = buildFollowerDto(p, st);
        StandDto standDto = buildStandDto(p, origHeroId, st);
        OrbmentDto orbmentDto = buildOrbmentDto(p, st);
        TotemDto totemDto = buildTotemDto(p, st);
        HeroExpansionBonus b = computeBonusFromState(st, origHeroId);
        BonusSummaryDto bonusDto = new BonusSummaryDto(
                b.flatHp(), b.flatAtk(), b.flatDef(), b.flatSpd(),
                b.hpPct(), b.atkPct(), b.critRate(), b.dmgBonus(), b.dmgReduct(), b.extraPower());

        return new OverviewDto(
                hero.getId(), origHeroId, heroName, hero.getStars(), p.getPlayerLevel(),
                exclusiveDto, aidDto, followerDto, standDto, orbmentDto, totemDto, bonusDto);
    }

    private ExclusiveDto buildExclusiveDto(PlayerProfile p, int origHeroId, OriginalHeroExpansionState st) {
        ExclusiveWeapon w = catalog.exclusiveForHero(origHeroId);
        if (w == null) {
            return new ExclusiveDto(false, 0, 0, "", "", false, 0, 0, 0, 0,
                    List.of(), List.of(), List.of(), List.of(), false, false, List.of());
        }
        List<ExclusiveGrade> grades = catalog.exclusiveGrades(w.id());
        int maxGrade = grades.stream().mapToInt(ExclusiveGrade::grade).max().orElse(5);
        ExclusiveGrade curG = catalog.exclusiveGrade(w.id(), st.getExclusiveGrade());
        int curMaxLv = curG != null ? curG.maxLevel() : 20;

        Map<Integer, Long> attrMap = new LinkedHashMap<>();
        ExclusiveLevel lvSpec = catalog.exclusiveLevel(w.lvType(), Math.max(1, st.getExclusiveLevel()));
        if (lvSpec != null) addPairs(attrMap, lvSpec.attributes());
        if (curG != null) addPairs(attrMap, curG.attributes());

        List<CostDto> actCost = toCostDtos(p, w.activateCost());
        List<CostDto> lvCost = (st.isExclusiveActivated() && lvSpec != null && st.getExclusiveLevel() < curMaxLv)
                ? toCostDtos(p, lvSpec.cost()) : List.of();
        List<CostDto> grCost = (st.isExclusiveActivated() && curG != null && st.getExclusiveGrade() < maxGrade)
                ? toCostDtos(p, curG.cost()) : List.of();

        boolean canLv = st.isExclusiveActivated() && st.getExclusiveLevel() < curMaxLv && !lvCost.isEmpty();
        boolean canGr = st.isExclusiveActivated() && st.getExclusiveLevel() >= curMaxLv && st.getExclusiveGrade() < maxGrade;

        List<ExclusiveGradeDto> gradeDtos = grades.stream().map(g -> new ExclusiveGradeDto(
                g.grade(), g.maxLevel(), g.desc(), g.heroStar(), g.quality(),
                st.isExclusiveActivated() && st.getExclusiveGrade() >= g.grade()
        )).toList();

        return new ExclusiveDto(true, w.id(), w.icon(), w.name(), w.desc(),
                st.isExclusiveActivated(), st.getExclusiveLevel(), curMaxLv, st.getExclusiveGrade(), maxGrade,
                toAttrDtos(attrMap), actCost, lvCost, grCost, canLv, canGr, gradeDtos);
    }

    private AidProjectDto buildAidDto(PlayerProfile p, int origHeroId, int heroStars, OriginalHeroExpansionState st) {
        Integer groupId = catalog.aidGroupForHero(origHeroId);
        if (groupId == null) {
            return new AidProjectDto(false, 0, catalog.aidUnlockStar(), heroStars >= catalog.aidUnlockStar(),
                    st.getAidTree(), 0, 0, 0, List.of(), List.of());
        }
        int tree = st.getAidTree() == 2 ? 2 : 1;
        List<AidNode> nodes = catalog.aidNodes(groupId, tree);
        int maxStar = nodes.stream().mapToInt(AidNode::starId).max().orElse(0);
        int rate = 0;
        Map<Integer, Long> totalAttrs = new LinkedHashMap<>();
        List<AidNodeDto> nodeDtos = new ArrayList<>();
        for (AidNode n : nodes) {
            boolean unlocked = n.starId() <= st.getAidStarId();
            boolean isNext = n.starId() == st.getAidStarId() + 1;
            if (unlocked) {
                rate = Math.max(rate, n.rate());
                addPairs(totalAttrs, n.attributes());
            }
            Map<Integer, Long> na = new LinkedHashMap<>();
            addPairs(na, n.attributes());
            nodeDtos.add(new AidNodeDto(
                    n.starId(), n.lineId(), n.round(), n.rate(), n.name(), n.iconId(), n.desc(),
                    unlocked, isNext, toAttrDtos(na), toCostDtos(p, n.itemCost())
            ));
        }
        return new AidProjectDto(true, groupId, catalog.aidUnlockStar(), heroStars >= catalog.aidUnlockStar(),
                tree, st.getAidStarId(), maxStar, rate, toAttrDtos(totalAttrs), nodeDtos);
    }

    private FollowerDto buildFollowerDto(PlayerProfile p, OriginalHeroExpansionState st) {
        int grade = Math.max(0, Math.min(6, st.getFollowerGrade()));
        FollowerGrade cur = catalog.followerGrade(grade);
        FollowerGrade next = catalog.followerGrade(grade + 1);
        Map<Integer, Long> baseMap = new LinkedHashMap<>();
        if (cur != null) addPairs(baseMap, cur.baseAttrs());

        List<FollowerStatDto> activeStats = readFollowerStats(st.getFollowerStatsJson());
        List<FollowerStatDto> pendingStats = readFollowerStats(st.getFollowerPendingJson());
        List<CostDto> upCost = (cur != null && grade < 6) ? toCostDtos(p, cur.upCost()) : List.of();
        List<CostDto> refCost = (cur != null && grade >= 2) ? toCostDtos(p, cur.refreshCost()) : List.of();
        FollowerLock l1 = catalog.followerLock(1);
        List<CostDto> lockCost = l1 != null ? toCostDtos(p, l1.cost()) : List.of();

        return new FollowerDto(true, grade, 6,
                cur != null ? cur.name() : "Servant Frame",
                next != null ? next.name() : "Đạt tối đa",
                toAttrDtos(baseMap), activeStats, pendingStats,
                upCost, refCost, lockCost, grade < 6, grade >= 2);
    }

    private StandDto buildStandDto(PlayerProfile p, int origHeroId, OriginalHeroExpansionState st) {
        StandSpec sp = catalog.standForHero(origHeroId);
        if (sp == null) {
            return new StandDto(false, 0, "", 0, 0, false, 0, 0, 200, 0, 4,
                    0, 0, 0, 0, 0, 0, List.of(), List.of(), List.of(), List.of(), List.of(), false, false);
        }
        List<StandGrade> grades = catalog.standGrades(sp.id());
        int maxGrade = grades.stream().mapToInt(StandGrade::grade).max().orElse(4);
        StandGrade curG = catalog.standGrade(sp.id(), st.getStandGrade());
        int lvLimit = curG != null ? curG.levelLimit() : 20;

        long hpMax = 0, atkMax = 0, crMax = 0;
        for (Pair pr : sp.maxAttrs()) {
            if (pr.id() == 6) hpMax = pr.val();
            else if (pr.id() == 7) atkMax = pr.val();
            else if (pr.id() == 120) crMax = pr.val();
        }

        List<Pair> radarSrc = (curG != null && !curG.radar().isEmpty()) ? curG.radar() : sp.initialRadar();
        List<StandRadarDto> radarDtos = radarSrc.stream().map(pr -> {
            StandSkillQuality sq = catalog.standSkillQuality(pr.id(), (int) pr.val());
            return new StandRadarDto(pr.id(), sq.name(), (int) pr.val(), sq.rank());
        }).toList();

        List<StandGradeDto> gradeDtos = grades.stream().map(g -> new StandGradeDto(
                g.grade(), g.levelLimit(), g.desc(), st.isStandActivated() && st.getStandGrade() >= g.grade()
        )).toList();

        StandLevel sl = catalog.standLevel(sp.lvType(), st.getStandLevel());
        List<CostDto> actCost = toCostDtos(p, sp.activateCost());
        List<CostDto> trainCost = (st.isStandActivated() && sl != null && st.getStandLevel() < lvLimit)
                ? toCostDtos(p, sl.cost()) : List.of();
        List<CostDto> grCost = (st.isStandActivated() && curG != null && st.getStandGrade() < maxGrade)
                ? toCostDtos(p, curG.cost()) : List.of();

        boolean canTrain = st.isStandActivated() && st.getStandLevel() < lvLimit && !trainCost.isEmpty();
        boolean canGrade = st.isStandActivated() && st.getStandLevel() >= lvLimit && st.getStandGrade() < maxGrade;

        return new StandDto(true, sp.id(), sp.name(), sp.image(), sp.icon(),
                st.isStandActivated(), st.getStandLevel(), lvLimit, 200, st.getStandGrade(), maxGrade,
                st.getStandHpBonus(), hpMax, st.getStandAtkBonus(), atkMax, st.getStandCritResBonus(), crMax,
                radarDtos, gradeDtos, actCost, trainCost, grCost, canTrain, canGrade);
    }

    private OrbmentDto buildOrbmentDto(PlayerProfile p, OriginalHeroExpansionState st) {
        OrbmentSpec equipped = st.getOrbmentId() > 0 ? catalog.orbment(st.getOrbmentId()) : null;
        int star = Math.max(1, st.getOrbmentStar());
        int maxStar = equipped != null
                ? catalog.orbmentStars(equipped.starId()).stream().mapToInt(OrbmentStar::starLevel).max().orElse(5)
                : 5;
        OrbmentStar curStar = equipped != null ? catalog.orbmentStar(equipped.starId(), star) : null;
        OrbmentStar nextStar = equipped != null ? catalog.orbmentStar(equipped.starId(), star + 1) : null;

        Map<Integer, Long> totalAttrs = new LinkedHashMap<>();
        if (curStar != null) addPairs(totalAttrs, curStar.attributes());

        Set<Integer> unlockedHoles = curStar != null ? new HashSet<>(curStar.holes()) : Set.of();
        Map<Integer, Integer> socketed = readIntMap(st.getOrbmentGemsJson());
        List<OrbmentHoleDto> holeDtos = new ArrayList<>();
        for (OrbmentHole h : catalog.allOrbmentHoles()) {
            Integer gemId = socketed.get(h.position());
            OrbmentGem g = gemId != null ? catalog.orbmentGem(gemId) : null;
            if (g != null && equipped != null) {
                addPairs(totalAttrs, g.attributes());
            }
            holeDtos.add(new OrbmentHoleDto(
                    h.position(),
                    equipped != null && unlockedHoles.contains(h.position()),
                    h.gemTypes(),
                    g != null ? toGemDto(p, g) : null
            ));
        }

        List<OrbmentChoiceDto> choices = catalog.allOrbments().stream().map(os -> new OrbmentChoiceDto(
                os.id(), os.name(), os.groupName(), os.icon(),
                os.icon() > 0 ? rewards.stackCount(p.getId(), os.icon()) : 0L
        )).toList();

        List<OrbmentGemDto> gemDtos = catalog.allOrbmentGems().stream()
                .map(g -> toGemDto(p, g))
                .filter(g -> g.owned() > 0 || g.level() == 1 || g.level() == 10)
                .toList();

        List<CostDto> starCost = (nextStar != null && curStar != null) ? toCostDtos(p, curStar.cost()) : List.of();

        return new OrbmentDto(
                equipped != null,
                equipped != null ? equipped.id() : 0,
                equipped != null ? equipped.name() : "Chưa trang bị Máy Dẫn Lực",
                equipped != null ? equipped.groupName() : "",
                equipped != null ? equipped.icon() : 0,
                star, maxStar,
                toAttrDtos(totalAttrs),
                starCost,
                equipped != null && nextStar != null,
                holeDtos, choices, gemDtos
        );
    }

    private OrbmentGemDto toGemDto(PlayerProfile p, OrbmentGem g) {
        Map<Integer, Long> am = new LinkedHashMap<>();
        addPairs(am, g.attributes());
        int targetId = 0;
        if (!g.composeResult().isEmpty()) {
            OrbmentGem target = catalog.orbmentGemByItem(g.composeResult().get(0).id());
            if (target != null) targetId = target.id();
        }
        return new OrbmentGemDto(
                g.id(), g.name(), g.itemId(), g.type(), g.level(),
                g.itemId() > 0 ? rewards.stackCount(p.getId(), g.itemId()) : 0L,
                toAttrDtos(am), g.composeNeed(), targetId
        );
    }

    private TotemDto buildTotemDto(PlayerProfile p, OriginalHeroExpansionState st) {
        TotemSpec equipped = st.getTotemId() > 0 ? catalog.totem(st.getTotemId()) : null;
        int level = Math.max(1, st.getTotemLevel());
        int grade = Math.max(1, st.getTotemGrade());
        List<TotemGrade> grades = equipped != null ? catalog.totemGrades(equipped.id()) : List.of();
        int maxGrade = grades.stream().mapToInt(TotemGrade::grade).max().orElse(3);
        TotemGrade curG = equipped != null ? catalog.totemGrade(equipped.id(), grade) : null;
        int maxLv = curG != null ? curG.maxLevel() : 20;

        Map<Integer, Long> am = new LinkedHashMap<>();
        TotemLevel curL = equipped != null ? catalog.totemLevel(equipped.id(), level) : null;
        if (equipped != null) {
            collectTotemAttrs(am, equipped.id(), level, grade);
        }

        List<CostDto> lvCost = (equipped != null && curL != null && level < maxLv) ? toCostDtos(p, curL.cost()) : List.of();
        List<CostDto> grCost = (equipped != null && curG != null && grade < maxGrade) ? toCostDtos(p, curG.cost()) : List.of();
        boolean canReset = equipped != null && (level > 1 || grade > 1);
        List<CostDto> refundPreview = canReset ? toCostDtos(p, computeTotemResetRefundPairs(equipped.id(), level, grade)) : List.of();

        List<TotemGradeDto> gradeDtos = grades.stream().map(g -> new TotemGradeDto(
                g.grade(), g.maxLevel(), g.qualityName(), g.desc(), grade >= g.grade()
        )).toList();

        // Luật 86 #2: Mỗi Thẻ Tarot là duy nhất trên toàn đội — tra cứu tướng đang gắn từng lá bài
        Map<Long, String> heroNameById = new HashMap<>();
        for (OriginalHeroInstance hi : heroRepo.findByPlayerIdOrderByIdAsc(p.getId())) {
            var hj = heroCatalog.getHero(hi.getOriginalHeroId().intValue());
            String nm = hj != null ? hj.path("name").asText("Anh Hùng #" + hi.getOriginalHeroId()) : "Anh Hùng #" + hi.getOriginalHeroId();
            heroNameById.put(hi.getId(), nm);
        }
        Map<Integer, OriginalHeroExpansionState> holderByTotem = new HashMap<>();
        for (OriginalHeroExpansionState os : stateRepo.findByPlayerId(p.getId())) {
            if (os.getTotemId() > 0 && heroNameById.containsKey(os.getHeroInstanceId())) {
                holderByTotem.putIfAbsent(os.getTotemId(), os);
            }
        }

        List<TotemChoiceDto> choices = catalog.allTotems().stream()
                .map(t -> {
                    OriginalHeroExpansionState holder = holderByTotem.get(t.id());
                    return new TotemChoiceDto(
                            t.id(), t.name(), t.desc(), t.icon(),
                            holder != null ? holder.getHeroInstanceId() : null,
                            holder != null ? heroNameById.get(holder.getHeroInstanceId()) : null,
                            holder != null ? Math.max(1, holder.getTotemLevel()) : 1,
                            holder != null ? Math.max(1, holder.getTotemGrade()) : 1
                    );
                })
                .toList();

        return new TotemDto(
                equipped != null,
                equipped != null ? equipped.id() : 0,
                equipped != null ? equipped.name() : "Chưa trang bị Thẻ Tarot",
                equipped != null ? equipped.desc() : "",
                equipped != null ? equipped.icon() : 0,
                level, maxLv, grade, maxGrade,
                curG != null ? curG.quality() : 3,
                curG != null ? curG.qualityName() : "",
                toAttrDtos(am), lvCost, grCost,
                equipped != null && level < maxLv && !lvCost.isEmpty(),
                equipped != null && level >= maxLv && grade < maxGrade,
                canReset,
                refundPreview,
                gradeDtos, choices
        );
    }

    // ==================== ACTIONS: E7a EXCLUSIVE ====================

    @Transactional
    public ActionResultDto activateExclusive(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        ExclusiveWeapon w = catalog.exclusiveForHero(hero.getOriginalHeroId().intValue());
        if (w == null) throw new IllegalStateException("Anh Hùng này chưa có Vũ Khí Độc Quyền trong bảng gốc.");
        if (st.isExclusiveActivated()) throw new IllegalStateException("Vũ Khí Độc Quyền đã được kích hoạt.");
        consumePairs(p, w.activateCost());
        st.setExclusiveActivated(true);
        st.setExclusiveLevel(1);
        st.setExclusiveGrade(0);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã kích hoạt Vũ Khí Độc Quyền [" + w.name() + "]!", Map.of("weaponId", w.id()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto levelUpExclusive(long heroInstanceId, int times) {
        int safeTimes = Math.max(1, Math.min(10, times));
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        ExclusiveWeapon w = catalog.exclusiveForHero(hero.getOriginalHeroId().intValue());
        if (w == null || !st.isExclusiveActivated()) {
            throw new IllegalStateException("Cần kích hoạt Vũ Khí Độc Quyền trước.");
        }
        ExclusiveGrade curG = catalog.exclusiveGrade(w.id(), st.getExclusiveGrade());
        int cap = curG != null ? curG.maxLevel() : 20;
        if (st.getExclusiveLevel() >= cap) {
            throw new IllegalStateException("Đã chạm trần Lv." + cap + " của Bậc " + st.getExclusiveGrade() + ", hãy Tiến Bậc trước.");
        }
        int gained = 0;
        for (int i = 0; i < safeTimes && st.getExclusiveLevel() < cap; i++) {
            ExclusiveLevel lv = catalog.exclusiveLevel(w.lvType(), st.getExclusiveLevel());
            if (lv == null || lv.cost().isEmpty()) break;
            try {
                consumePairs(p, lv.cost());
            } catch (IllegalStateException ex) {
                if (gained == 0) throw ex;
                break;
            }
            st.setExclusiveLevel(st.getExclusiveLevel() + 1);
            gained++;
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã cường hóa [" + w.name() + "] lên Lv." + st.getExclusiveLevel() + "!",
                Map.of("gained", gained, "level", st.getExclusiveLevel()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto gradeUpExclusive(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        ExclusiveWeapon w = catalog.exclusiveForHero(hero.getOriginalHeroId().intValue());
        if (w == null || !st.isExclusiveActivated()) {
            throw new IllegalStateException("Cần kích hoạt Vũ Khí Độc Quyền trước.");
        }
        ExclusiveGrade curG = catalog.exclusiveGrade(w.id(), st.getExclusiveGrade());
        ExclusiveGrade nextG = catalog.exclusiveGrade(w.id(), st.getExclusiveGrade() + 1);
        if (curG == null || nextG == null) {
            throw new IllegalStateException("Vũ Khí Độc Quyền đã đạt bậc tối đa.");
        }
        if (st.getExclusiveLevel() < curG.maxLevel()) {
            throw new IllegalStateException("Cần đạt Lv." + curG.maxLevel() + " để Tiến Bậc.");
        }
        consumePairs(p, curG.cost());
        st.setExclusiveGrade(st.getExclusiveGrade() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Tiến bậc [" + w.name() + "] lên Bậc " + st.getExclusiveGrade() + "!",
                Map.of("grade", st.getExclusiveGrade()), buildOverview(p, hero, st));
    }

    // ==================== ACTIONS: E7b AID PROJECT ====================

    @Transactional
    public ActionResultDto selectAidTree(long heroInstanceId, int tree) {
        if (tree != 1 && tree != 2) throw new IllegalArgumentException("Nhánh Bổ Hoàn chỉ nhận 1 hoặc 2.");
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        st.setAidTree(tree);
        stateRepo.save(st);
        return new ActionResultDto("Đã chọn Nhánh Bổ Hoàn #" + tree + ".", Map.of("tree", tree), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto activateAidNode(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        Integer groupId = catalog.aidGroupForHero(hero.getOriginalHeroId().intValue());
        if (groupId == null) throw new IllegalStateException("Anh Hùng này không có bảng Bổ Hoàn.");
        List<AidNode> nodes = catalog.aidNodes(groupId, st.getAidTree());
        int nextId = st.getAidStarId() + 1;
        AidNode target = nodes.stream().filter(n -> n.starId() == nextId).findFirst()
                .orElseThrow(() -> new IllegalStateException("Đã hoàn thành 100% nhánh Bổ Hoàn hiện tại!"));
        consumePairs(p, target.itemCost());
        st.setAidStarId(target.starId());
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã thắp sáng nút [" + target.name() + "] (" + target.rate() + "%)!",
                Map.of("starId", target.starId(), "rate", target.rate()), buildOverview(p, hero, st));
    }

    // ==================== ACTIONS: E7c FOLLOWER ====================

    @Transactional
    public ActionResultDto upgradeFollower(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getFollowerGrade() >= 6) throw new IllegalStateException("Tùy Tùng đã đạt bậc tối đa (Grand Servant).");
        FollowerGrade cur = catalog.followerGrade(st.getFollowerGrade());
        if (cur == null) throw new IllegalStateException("Thiếu cấu hình bậc Tùy Tùng.");
        consumePairs(p, cur.upCost());
        int nextGrade = st.getFollowerGrade() + 1;
        st.setFollowerGrade(nextGrade);
        FollowerGrade ng = catalog.followerGrade(nextGrade);
        // Mở thêm ô dòng ngẫu nhiên mới nếu bậc mới tăng số lượng u_PvpRandom
        List<FollowerStatDto> currentStats = new ArrayList<>(readFollowerStats(st.getFollowerStatsJson()));
        if (ng != null) {
            for (int i = currentStats.size(); i < ng.randomTypes().size(); i++) {
                currentStats.add(rollFollowerSlot(i + 1, ng.randomTypes().get(i)));
            }
        }
        st.setFollowerStatsJson(writeJson(currentStats));
        st.setFollowerPendingJson("[]");
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã thăng bậc Tùy Tùng lên [" + (ng != null ? ng.name() : ("Bậc " + nextGrade)) + "]!",
                Map.of("grade", nextGrade), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto rollFollower(long heroInstanceId, List<Integer> lockedSlots) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        FollowerGrade cur = catalog.followerGrade(st.getFollowerGrade());
        if (cur == null || cur.randomTypes().isEmpty()) {
            throw new IllegalStateException("Cần nâng Tùy Tùng lên ít nhất Bậc 2 để tẩy luyện thuộc tính.");
        }
        Set<Integer> locked = new HashSet<>(lockedSlots == null ? List.of() : lockedSlots);
        locked.removeIf(s -> s < 1 || s > cur.randomTypes().size());
        if (locked.size() >= cur.randomTypes().size()) {
            throw new IllegalStateException("Không thể khóa toàn bộ các dòng thuộc tính.");
        }
        List<Pair> totalCost = new ArrayList<>(cur.refreshCost());
        if (!locked.isEmpty()) {
            FollowerLock fl = catalog.followerLock(locked.size());
            if (fl != null) totalCost.addAll(fl.cost());
        }
        consumePairs(p, totalCost);

        List<FollowerStatDto> current = readFollowerStats(st.getFollowerStatsJson());
        List<FollowerStatDto> next = new ArrayList<>();
        for (int i = 0; i < cur.randomTypes().size(); i++) {
            int slotNum = i + 1;
            if (locked.contains(slotNum) && i < current.size()) {
                next.add(current.get(i));
            } else {
                next.add(rollFollowerSlot(slotNum, cur.randomTypes().get(i)));
            }
        }
        st.setFollowerPendingJson(writeJson(next));
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã tẩy luyện thuộc tính Tùy Tùng! Bấm Lưu để áp dụng.",
                Map.of("pendingCount", next.size()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto saveFollowerRoll(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        List<FollowerStatDto> pending = readFollowerStats(st.getFollowerPendingJson());
        if (pending.isEmpty()) throw new IllegalStateException("Chưa có kết quả tẩy luyện mới để lưu.");
        st.setFollowerStatsJson(st.getFollowerPendingJson());
        st.setFollowerPendingJson("[]");
        stateRepo.save(st);
        return new ActionResultDto("Đã lưu thuộc tính Tùy Tùng mới!", Map.of(), buildOverview(p, hero, st));
    }

    private FollowerStatDto rollFollowerSlot(int slot, int randomType) {
        List<FollowerRandom> pool = catalog.followerRandoms(randomType);
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        FollowerRandom chosen = pool.get(rng.nextInt(pool.size()));
        int totalWeight = chosen.tiers().stream().mapToInt(FollowerTier::weight).sum();
        int roll = rng.nextInt(Math.max(1, totalWeight));
        FollowerTier picked = chosen.tiers().get(chosen.tiers().size() - 1);
        int acc = 0;
        for (FollowerTier t : chosen.tiers()) {
            acc += t.weight();
            if (roll < acc) { picked = t; break; }
        }
        int step = Math.max(1, chosen.step());
        int span = Math.max(0, (picked.max() - picked.min()) / step);
        int val = picked.min() + (span > 0 ? rng.nextInt(span + 1) * step : 0);
        AttrMeta am = catalog.attr(chosen.attrId());
        FollowerQuality fq = catalog.followerQuality(picked.quality());
        return new FollowerStatDto(slot, chosen.attrId(), am.name(), val, fq.quality(), fq.label(), fq.color());
    }

    // ==================== ACTIONS: E6 STAND ====================

    @Transactional
    public ActionResultDto activateStand(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        StandSpec sp = catalog.standForHero(hero.getOriginalHeroId().intValue());
        if (sp == null) throw new IllegalStateException("Anh Hùng này không có Stand (Thế Thân) trong bảng gốc.");
        if (st.isStandActivated()) throw new IllegalStateException("Stand [" + sp.name() + "] đã được kích hoạt.");
        consumePairs(p, sp.activateCost());
        st.setStandActivated(true);
        st.setStandLevel(0);
        st.setStandGrade(0);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã thức tỉnh Stand [" + sp.name() + "]!", Map.of("standId", sp.id()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto trainStand(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        StandSpec sp = catalog.standForHero(hero.getOriginalHeroId().intValue());
        if (sp == null || !st.isStandActivated()) throw new IllegalStateException("Cần kích hoạt Stand trước.");
        StandGrade curG = catalog.standGrade(sp.id(), st.getStandGrade());
        int cap = curG != null ? curG.levelLimit() : 20;
        if (st.getStandLevel() >= cap) {
            throw new IllegalStateException("Đã chạm giới hạn Lv." + cap + " của Bậc " + st.getStandGrade() + ", hãy Tiến Bậc Stand trước.");
        }
        StandLevel sl = catalog.standLevel(sp.lvType(), st.getStandLevel());
        if (sl == null || sl.cost().isEmpty()) throw new IllegalStateException("Stand đã đạt cấp tối đa.");
        consumePairs(p, sl.cost());

        // Weighted roll TAB_StandAttQuality
        List<StandAttQuality> qs = catalog.standAttQualities();
        int totalW = qs.stream().mapToInt(StandAttQuality::weight).sum();
        int r = ThreadLocalRandom.current().nextInt(Math.max(1, totalW));
        StandAttQuality picked = qs.get(0);
        int acc = 0;
        for (StandAttQuality q : qs) {
            acc += q.weight();
            if (r < acc) { picked = q; break; }
        }
        long hpMax = 0, atkMax = 0, crMax = 0;
        for (Pair pr : sp.maxAttrs()) {
            if (pr.id() == 6) hpMax = pr.val();
            else if (pr.id() == 7) atkMax = pr.val();
            else if (pr.id() == 120) crMax = pr.val();
        }
        long addHp = 0, addAtk = 0, addCr = 0;
        for (Pair a : picked.attributes()) {
            if (a.id() == 6) addHp = a.val();
            else if (a.id() == 7) addAtk = a.val();
            else if (a.id() == 120) addCr = a.val();
        }
        st.setStandLevel(st.getStandLevel() + 1);
        st.setStandHpBonus(hpMax > 0 ? Math.min(hpMax, st.getStandHpBonus() + addHp) : st.getStandHpBonus() + addHp);
        st.setStandAtkBonus(atkMax > 0 ? Math.min(atkMax, st.getStandAtkBonus() + addAtk) : st.getStandAtkBonus() + addAtk);
        st.setStandCritResBonus(crMax > 0 ? Math.min(crMax, st.getStandCritResBonus() + addCr) : st.getStandCritResBonus() + addCr);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Bồi dưỡng Stand (" + picked.label() + ") → Lv." + st.getStandLevel() + " (+" + addHp + " HP, +" + addAtk + " Công)!",
                Map.of("quality", picked.label(), "level", st.getStandLevel()),
                buildOverview(p, hero, st)
        );
    }

    @Transactional
    public ActionResultDto gradeUpStand(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        StandSpec sp = catalog.standForHero(hero.getOriginalHeroId().intValue());
        if (sp == null || !st.isStandActivated()) throw new IllegalStateException("Cần kích hoạt Stand trước.");
        StandGrade curG = catalog.standGrade(sp.id(), st.getStandGrade());
        StandGrade nextG = catalog.standGrade(sp.id(), st.getStandGrade() + 1);
        if (curG == null || nextG == null) throw new IllegalStateException("Stand đã đạt bậc tối đa.");
        if (st.getStandLevel() < curG.levelLimit()) {
            throw new IllegalStateException("Cần đạt Lv." + curG.levelLimit() + " để Tiến Bậc Stand.");
        }
        consumePairs(p, curG.cost());
        st.setStandGrade(st.getStandGrade() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Tiến bậc Stand [" + sp.name() + "] lên Bậc " + st.getStandGrade() + "!",
                Map.of("grade", st.getStandGrade()), buildOverview(p, hero, st));
    }

    // ==================== ACTIONS: E5 ORBMENT ====================

    @Transactional
    public ActionResultDto equipOrbment(long heroInstanceId, int orbmentId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (orbmentId <= 0) {
            st.setOrbmentId(0);
            st.setOrbmentStar(1);
            st.setOrbmentGemsJson("{}");
            stateRepo.save(st);
            return new ActionResultDto("Đã tháo Máy Dẫn Lực.", Map.of(), buildOverview(p, hero, st));
        }
        OrbmentSpec os = catalog.orbment(orbmentId);
        if (os == null) throw new IllegalArgumentException("Không tìm thấy Máy Dẫn Lực #" + orbmentId);
        if (st.getOrbmentId() != orbmentId) {
            if (os.icon() > 0 && rewards.stackCount(p.getId(), os.icon()) <= 0) {
                throw new IllegalStateException("Bạn chưa sở hữu " + os.name() + ".");
            }
            st.setOrbmentId(orbmentId);
            st.setOrbmentStar(1);
            st.setOrbmentGemsJson("{}");
            stateRepo.save(st);
        }
        return new ActionResultDto("Đã trang bị [" + os.name() + "]!", Map.of("orbmentId", orbmentId), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto starUpOrbment(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getOrbmentId() <= 0) throw new IllegalStateException("Chưa trang bị Máy Dẫn Lực.");
        OrbmentSpec os = catalog.orbment(st.getOrbmentId());
        OrbmentStar cur = catalog.orbmentStar(os.starId(), Math.max(1, st.getOrbmentStar()));
        OrbmentStar next = catalog.orbmentStar(os.starId(), st.getOrbmentStar() + 1);
        if (next == null) throw new IllegalStateException("Máy Dẫn Lực đã đạt sao tối đa.");
        if (cur != null && !cur.cost().isEmpty()) {
            consumePairs(p, cur.cost());
        } else if (!next.cost().isEmpty()) {
            consumePairs(p, next.cost());
        }
        st.setOrbmentStar(st.getOrbmentStar() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã nâng [" + os.name() + "] lên " + st.getOrbmentStar() + "★!",
                Map.of("star", st.getOrbmentStar()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto socketGem(long heroInstanceId, int holePos, int gemId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getOrbmentId() <= 0) throw new IllegalStateException("Chưa trang bị Máy Dẫn Lực.");
        OrbmentSpec os = catalog.orbment(st.getOrbmentId());
        OrbmentStar curStar = catalog.orbmentStar(os.starId(), Math.max(1, st.getOrbmentStar()));
        if (curStar == null || !curStar.holes().contains(holePos)) {
            throw new IllegalStateException("Ô mạch #" + holePos + " chưa mở ở " + st.getOrbmentStar() + "★.");
        }
        Map<Integer, Integer> map = new LinkedHashMap<>(readIntMap(st.getOrbmentGemsJson()));
        Integer prevGemId = map.remove(holePos);
        if (prevGemId != null) {
            OrbmentGem prev = catalog.orbmentGem(prevGemId);
            if (prev != null && prev.itemId() > 0) rewards.addStack(p.getId(), prev.itemId(), 1);
        }
        if (gemId <= 0) {
            st.setOrbmentGemsJson(writeJson(map));
            stateRepo.save(st);
            return new ActionResultDto("Đã tháo Bảo Thạch khỏi ô #" + holePos + ".", Map.of(), buildOverview(p, hero, st));
        }
        OrbmentGem gem = catalog.orbmentGem(gemId);
        if (gem == null) throw new IllegalArgumentException("Không tìm thấy Bảo Thạch #" + gemId);
        OrbmentHole hole = catalog.orbmentHole(holePos);
        if (hole != null && !hole.gemTypes().isEmpty() && !hole.gemTypes().contains(gem.type())) {
            throw new IllegalStateException("Ô mạch #" + holePos + " không tương thích với loại Bảo Thạch này.");
        }
        if (gem.itemId() > 0) {
            if (rewards.stackCount(p.getId(), gem.itemId()) <= 0) {
                throw new IllegalStateException("Bạn không còn [" + gem.name() + "] trong túi.");
            }
            rewards.addStack(p.getId(), gem.itemId(), -1);
        }
        map.put(holePos, gem.id());
        st.setOrbmentGemsJson(writeJson(map));
        stateRepo.save(st);
        return new ActionResultDto("Đã khảm [" + gem.name() + "] vào ô #" + holePos + "!",
                Map.of("hole", holePos, "gemId", gem.id()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto composeGem(long heroInstanceId, int gemId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        OrbmentGem gem = catalog.orbmentGem(gemId);
        if (gem == null || gem.composeResult().isEmpty()) {
            throw new IllegalStateException("Bảo Thạch này đã đạt cấp tối đa.");
        }
        int need = Math.max(2, gem.composeNeed());
        if (rewards.stackCount(p.getId(), gem.itemId()) < need) {
            throw new IllegalStateException("Cần " + need + " viên [" + gem.name() + "] để ghép lên cấp kế.");
        }
        rewards.addStack(p.getId(), gem.itemId(), -need);
        Pair res = gem.composeResult().get(0);
        rewards.addStack(p.getId(), res.id(), res.val());
        OrbmentGem target = catalog.orbmentGemByItem(res.id());
        return new ActionResultDto("Ghép thành công [" + (target != null ? target.name() : itemCatalog.name(res.id())) + "]!",
                Map.of("resultItemId", res.id()), buildOverview(p, hero, st));
    }

    // ==================== ACTIONS: E3 TOTEM ====================

    @Transactional
    public ActionResultDto equipTotem(long heroInstanceId, int totemId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (totemId <= 0) {
            List<GrantedItem> refunded = List.of();
            if (st.getTotemId() > 0 && (st.getTotemLevel() > 1 || st.getTotemGrade() > 1)) {
                refunded = grantRefundPairs(p, computeTotemResetRefundPairs(st.getTotemId(), st.getTotemLevel(), st.getTotemGrade()));
                playerRepo.save(p);
            }
            st.setTotemId(0);
            st.setTotemLevel(1);
            st.setTotemGrade(1);
            stateRepo.save(st);
            Map<String, Object> extra = new LinkedHashMap<>();
            if (!refunded.isEmpty()) extra.put("rewards", refunded);
            String msg = refunded.isEmpty()
                    ? "Đã tháo Thẻ Tarot."
                    : "Đã tháo Thẻ Tarot và hoàn trả 100% vật liệu đã cường hóa!";
            return new ActionResultDto(msg, extra, buildOverview(p, hero, st));
        }
        TotemSpec ts = catalog.totem(totemId);
        if (ts == null) throw new IllegalArgumentException("Không tìm thấy Totem #" + totemId);
        if (st.getTotemId() == totemId) {
            return new ActionResultDto("Anh Hùng đang trang bị Thẻ Tarot [" + ts.name() + "].",
                    Map.of("totemId", totemId), buildOverview(p, hero, st));
        }

        // 1. Nếu tướng hiện tại đang gắn một Thẻ Tarot khác đã nâng cấp/bậc -> hoàn trả 100% vật liệu (tránh mất trắng)
        List<GrantedItem> refunded = List.of();
        if (st.getTotemId() > 0 && (st.getTotemLevel() > 1 || st.getTotemGrade() > 1)) {
            refunded = grantRefundPairs(p, computeTotemResetRefundPairs(st.getTotemId(), st.getTotemLevel(), st.getTotemGrade()));
            playerRepo.save(p);
        }

        // 2. Luật 86 #2 & UICardSelect:wear — Thẻ Tarot là duy nhất: nếu tướng khác đang gắn thì chuyển sang (giữ nguyên Lv & Bậc)
        int targetLevel = 1;
        int targetGrade = 1;
        Long transferredFromHeroId = null;
        for (OriginalHeroExpansionState other : stateRepo.findByPlayerId(p.getId())) {
            if (!Objects.equals(other.getHeroInstanceId(), heroInstanceId) && other.getTotemId() == totemId) {
                targetLevel = Math.max(1, other.getTotemLevel());
                targetGrade = Math.max(1, other.getTotemGrade());
                transferredFromHeroId = other.getHeroInstanceId();
                other.setTotemId(0);
                other.setTotemLevel(1);
                other.setTotemGrade(1);
                stateRepo.save(other);
                break;
            }
        }

        st.setTotemId(totemId);
        st.setTotemLevel(targetLevel);
        st.setTotemGrade(targetGrade);
        stateRepo.save(st);

        Map<String, Object> extra = new LinkedHashMap<>();
        extra.put("totemId", totemId);
        extra.put("level", targetLevel);
        extra.put("grade", targetGrade);
        if (transferredFromHeroId != null) extra.put("transferredFromHeroId", transferredFromHeroId);
        if (!refunded.isEmpty()) extra.put("rewards", refunded);

        String msg = transferredFromHeroId != null
                ? "Đã chuyển Thẻ Tarot [" + ts.name() + "] (Lv." + targetLevel + ") sang Anh Hùng này!"
                : "Đã trang bị Thẻ Tarot [" + ts.name() + "]!";
        if (!refunded.isEmpty()) {
            msg += " (Đã hoàn trả 100% vật liệu của thẻ cũ.)";
        }
        return new ActionResultDto(msg, extra, buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto resetTotem(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getTotemId() <= 0) {
            throw new IllegalStateException("Chưa trang bị Thẻ Tarot.");
        }
        if (st.getTotemLevel() <= 1 && st.getTotemGrade() <= 1) {
            throw new IllegalStateException("Thẻ Tarot đang ở Lv.1 bậc khởi đầu, chưa có vật liệu để cài lại.");
        }
        TotemSpec ts = catalog.totem(st.getTotemId());
        List<Pair> refundPairs = computeTotemResetRefundPairs(st.getTotemId(), st.getTotemLevel(), st.getTotemGrade());
        List<GrantedItem> granted = grantRefundPairs(p, refundPairs);
        st.setTotemLevel(1);
        st.setTotemGrade(1);
        playerRepo.save(p);
        stateRepo.save(st);
        String name = ts != null ? ts.name() : ("#" + st.getTotemId());
        return new ActionResultDto(
                "Đã cài lại Thẻ Tarot [" + name + "] về Lv.1 và hoàn trả 100% vật liệu!",
                Map.of("totemId", st.getTotemId(), "rewards", granted),
                buildOverview(p, hero, st)
        );
    }

    @Transactional
    public ActionResultDto levelUpTotem(long heroInstanceId, int times) {
        int safeTimes = Math.max(1, Math.min(10, times));
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getTotemId() <= 0) throw new IllegalStateException("Chưa trang bị Totem.");
        TotemGrade curG = catalog.totemGrade(st.getTotemId(), st.getTotemGrade());
        int cap = curG != null ? curG.maxLevel() : 20;
        if (st.getTotemLevel() >= cap) {
            throw new IllegalStateException("Totem đã chạm trần Lv." + cap + ", hãy Tiến Bậc trước.");
        }
        int gained = 0;
        for (int i = 0; i < safeTimes && st.getTotemLevel() < cap; i++) {
            TotemLevel tl = catalog.totemLevel(st.getTotemId(), st.getTotemLevel());
            if (tl == null || tl.cost().isEmpty()) break;
            try {
                consumePairs(p, tl.cost());
            } catch (IllegalStateException ex) {
                if (gained == 0) throw ex;
                break;
            }
            st.setTotemLevel(st.getTotemLevel() + 1);
            gained++;
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã cường hóa Totem lên Lv." + st.getTotemLevel() + "!",
                Map.of("gained", gained, "level", st.getTotemLevel()), buildOverview(p, hero, st));
    }

    @Transactional
    public ActionResultDto gradeUpTotem(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        if (st.getTotemId() <= 0) throw new IllegalStateException("Chưa trang bị Totem.");
        TotemGrade curG = catalog.totemGrade(st.getTotemId(), st.getTotemGrade());
        TotemGrade nextG = catalog.totemGrade(st.getTotemId(), st.getTotemGrade() + 1);
        if (curG == null || nextG == null) throw new IllegalStateException("Totem đã đạt phẩm chất tối đa.");
        if (st.getTotemLevel() < curG.maxLevel()) {
            throw new IllegalStateException("Cần cường hóa Totem lên Lv." + curG.maxLevel() + " để Tiến Bậc.");
        }
        consumePairs(p, curG.cost());
        st.setTotemGrade(st.getTotemGrade() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Tiến bậc Totem lên phẩm [" + nextG.qualityName() + "]!",
                Map.of("grade", st.getTotemGrade(), "qualityName", nextG.qualityName()), buildOverview(p, hero, st));
    }

    // ==================== JSON HELPERS ====================

    private List<FollowerStatDto> readFollowerStats(String json) {
        if (json == null || json.isBlank()) return List.of();
        try {
            return mapper.readValue(json, new TypeReference<List<FollowerStatDto>>() {});
        } catch (Exception e) {
            return List.of();
        }
    }

    private Map<Integer, Integer> readIntMap(String json) {
        if (json == null || json.isBlank()) return Map.of();
        try {
            return mapper.readValue(json, new TypeReference<Map<Integer, Integer>>() {});
        } catch (Exception e) {
            return Map.of();
        }
    }

    private String writeJson(Object obj) {
        try {
            return mapper.writeValueAsString(obj);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }
}
