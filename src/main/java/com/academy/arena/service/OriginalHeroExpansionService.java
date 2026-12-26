package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog.*;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalTotemCard;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroExpansionDtos.*;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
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

    /** TAB_GlobleValue[10301]: Kim Cương để cài lại Vũ Khí Độc Quyền. */
    private static final long EXCLUSIVE_RESET_GEMS = 100;

    public record HeroExpansionBonus(
            long flatHp, long flatAtk, long flatDef, int flatSpd,
            double hpPct, double atkPct, double critRate, double dmgBonus, double dmgReduct, long extraPower
    ) {
        public boolean isEmpty() {
            return flatHp == 0 && flatAtk == 0 && flatDef == 0 && flatSpd == 0
                    && hpPct == 0 && atkPct == 0 && critRate == 0 && dmgBonus == 0 && dmgReduct == 0;
        }
    }

    private OriginalHeroAwakeningService awakeningService;
    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroExpansionStateRepository stateRepo;
    private final OriginalTotemCardStore totemCards;
    private final OriginalHeroExpansionCatalog catalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewards;
    private final OriginalHeroProgressionCatalog progression;
    private final ObjectMapper mapper;
    private final boolean starterTestMode;
    /** TAB_GlobleValue[10388]: số sao mở Cây Tà Ác. */
    private static final int AID_EVIL_TREE_STAR = 23;
    private final boolean devKeepResources;

    public OriginalHeroExpansionService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository heroRepo,
            OriginalHeroExpansionStateRepository stateRepo,
            OriginalTotemCardStore totemCards,
            OriginalHeroExpansionCatalog catalog,
            OriginalHeroCatalog heroCatalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewards,
            OriginalHeroProgressionCatalog progression,
            ObjectMapper mapper,
            @Value("${academy.starter.test-mode:true}") boolean starterTestMode,
            @Value("${academy.dev.keep-resources:false}") boolean devKeepResources
    ) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.stateRepo = stateRepo;
        this.totemCards = totemCards;
        this.catalog = catalog;
        this.heroCatalog = heroCatalog;
        this.itemCatalog = itemCatalog;
        this.rewards = rewards;
        this.progression = progression;
        this.mapper = mapper;
        this.starterTestMode = starterTestMode;
        this.devKeepResources = devKeepResources;
    }

    /** Lazy: OriginalHeroAwakeningService phụ thuộc vòng qua dịch vụ trang bị / chỉ số. */
    @Autowired
    public void setAwakeningService(@Lazy OriginalHeroAwakeningService awakeningService) {
        this.awakeningService = awakeningService;
    }

    private org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider;

    @Autowired(required = false)
    public void setResonanceServiceProvider(org.springframework.beans.factory.ObjectProvider<ResonanceService> resonanceServiceProvider) {
        this.resonanceServiceProvider = resonanceServiceProvider;
    }

    private ResonanceService.InheritLink inheritLink(long playerId, long heroInstanceId) {
        ResonanceService rs = resonanceServiceProvider == null ? null : resonanceServiceProvider.getIfAvailable();
        return rs == null ? null : rs.findInheritLink(playerId, heroInstanceId);
    }

    /** Thẻ Tarot và Máy Dẫn Lực của tướng nhận kế thừa lấy theo tướng Cha (Q86). Bản trả về là bản sao, không lưu xuống DB. */
    private OriginalHeroExpansionState withInheritedGear(OriginalHeroExpansionState own, long playerId, long heroInstanceId) {
        ResonanceService.InheritLink link = inheritLink(playerId, heroInstanceId);
        if (link == null) return own;
        OriginalHeroExpansionState parent = stateRepo.findByHeroInstanceId(link.parentHeroId()).orElse(null);
        OriginalHeroExpansionState copy = new OriginalHeroExpansionState(playerId, heroInstanceId);
        if (own != null) org.springframework.beans.BeanUtils.copyProperties(own, copy);
        copy.setTotemId(parent == null ? 0 : parent.getTotemId());
        copy.setTotemLevel(parent == null ? 1 : parent.getTotemLevel());
        copy.setTotemGrade(parent == null ? 1 : parent.getTotemGrade());
        copy.setOrbmentId(parent == null ? 0 : parent.getOrbmentId());
        copy.setOrbmentStar(parent == null ? 1 : parent.getOrbmentStar());
        copy.setOrbmentGemsJson(parent == null ? "{}" : parent.getOrbmentGemsJson());
        return copy;
    }

    private void assertGearNotInherited(PlayerProfile p, long heroInstanceId) {
        if (inheritLink(p.getId(), heroInstanceId) != null) {
            throw new IllegalStateException("Đang kế thừa Cộng Hưởng, không thể thao tác.");
        }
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

    /** UIMyHeroFollower.getPvPbasic: u_Pvpbasic cộng dồn từ bậc 1 tới bậc hiện tại. */
    private Map<Integer, Long> followerBaseAttrs(int grade) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        for (int g = 0; g <= grade; g++) {
            FollowerGrade fg = catalog.followerGrade(g);
            if (fg != null) addPairs(sum, fg.baseAttrs());
        }
        return sum;
    }

    /** Phần tăng thêm giữa hai mức thuộc tính. */
    private List<AttrDto> gainOf(List<Pair> next, List<Pair> cur) {
        Map<Integer, Long> gain = new LinkedHashMap<>();
        addPairs(gain, next);
        for (Pair c : cur) gain.computeIfPresent(c.id(), (id, val) -> val - c.val());
        return toAttrDtos(gain);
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

    /** Cấp và bậc Vũ Khí Độc Quyền được một chế độ tăng tạm thời, chỉ dùng khi dựng đội trong {@link #withExclusives}. */
    public record ExclusiveBoost(int level, int grade) { }

    private final ThreadLocal<Map<Long, ExclusiveBoost>> exclusiveBoosts = new ThreadLocal<>();

    /** Dựng đội với Vũ Khí Độc Quyền của các tướng trong boosts (theo id tướng) ở mức đã cho, không đổi dữ liệu đã lưu. */
    public <T> T withExclusives(Map<Long, ExclusiveBoost> boosts, java.util.function.Supplier<T> body) {
        exclusiveBoosts.set(boosts);
        try {
            return body.get();
        } finally {
            exclusiveBoosts.remove();
        }
    }

    private OriginalHeroExpansionState combatState(Long heroInstanceId) {
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(heroInstanceId).orElse(null);
        Long owner = heroRepo.findById(heroInstanceId).map(OriginalHeroInstance::getPlayerId).orElse(null);
        if (owner != null) st = withInheritedGear(st, owner, heroInstanceId);
        Map<Long, ExclusiveBoost> boosts = exclusiveBoosts.get();
        ExclusiveBoost b = boosts == null ? null : boosts.get(heroInstanceId);
        if (b == null) return st;
        OriginalHeroExpansionState copy = new OriginalHeroExpansionState();
        if (st != null) org.springframework.beans.BeanUtils.copyProperties(st, copy);
        copy.setExclusiveActivated(true);
        copy.setExclusiveLevel(Math.max(b.level(), copy.getExclusiveLevel()));
        copy.setExclusiveGrade(Math.max(b.grade(), copy.getExclusiveGrade()));
        return copy;
    }

    /** Cấp và bậc vũ khí độc quyền hiện có; null nếu chưa kích hoạt. */
    public ExclusiveBoost exclusiveOf(Long heroInstanceId) {
        return stateRepo.findByHeroInstanceId(heroInstanceId).filter(OriginalHeroExpansionState::isExclusiveActivated)
                .map(s -> new ExclusiveBoost(s.getExclusiveLevel(), s.getExclusiveGrade())).orElse(null);
    }

    /** UIChessHeroSure: mức cao nhất vũ khí đạt được khi tướng hơn hiện tại 1 sao (tối đa 13 sao); null nếu tướng không có vũ khí độc quyền. */
    public ExclusiveBoost exclusiveAtNextStar(int originalHeroId, int stars) {
        ExclusiveWeapon w = catalog.exclusiveForHero(originalHeroId);
        if (w == null) return null;
        int star = Math.min(stars + 1, 13);
        int level = 0;
        int grade = 0;
        for (ExclusiveGrade g : catalog.exclusiveGrades(w.id())) {
            if (g.heroStar() != star) continue;
            level = Math.max(level, g.maxLevel());
            grade = Math.max(grade, g.grade());
        }
        return new ExclusiveBoost(level, grade);
    }

    public Map<Integer, Long> computeHeroAttrMap(Long heroInstanceId) {
        if (heroInstanceId == null) {
            return Map.of();
        }
        OriginalHeroExpansionState st = combatState(heroInstanceId);
        if (st == null) {
            return Map.of();
        }
        OriginalHeroInstance hero = heroRepo.findById(heroInstanceId).orElse(null);
        return hero == null ? Map.of() : collectAttrsFromState(st, hero);
    }

    public HeroExpansionBonus computeHeroBonus(Long heroInstanceId) {
        if (heroInstanceId == null) {
            return new HeroExpansionBonus(0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        }
        OriginalHeroExpansionState st = combatState(heroInstanceId);
        if (st == null) {
            return new HeroExpansionBonus(0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        }
        OriginalHeroInstance hero = heroRepo.findById(heroInstanceId).orElse(null);
        return hero == null ? new HeroExpansionBonus(0, 0, 0, 0, 0, 0, 0, 0, 0, 0) : computeBonusFromState(st, hero);
    }

    /** Phần kỹ năng của các hệ mở rộng cần chạy trong trận (phần thuộc tính đã nằm trong computeHeroAttrMap). */
    public record CombatExtras(Map<Integer, Integer> aidSkillLevels, double skill1ExtraCurseChance,
                               List<Integer> exclusiveSkills, List<Integer> battleSkills, int aidRound) {
        public CombatExtras(Map<Integer, Integer> aidSkillLevels, double skill1ExtraCurseChance,
                            List<Integer> exclusiveSkills, List<Integer> battleSkills) {
            this(aidSkillLevels, skill1ExtraCurseChance, exclusiveSkills, battleSkills, 0);
        }

        public CombatExtras(Map<Integer, Integer> aidSkillLevels, double skill1ExtraCurseChance) {
            this(aidSkillLevels, skill1ExtraCurseChance, List.of(), List.of());
        }

        public CombatExtras(Map<Integer, Integer> aidSkillLevels, double skill1ExtraCurseChance, List<Integer> exclusiveSkills) {
            this(aidSkillLevels, skill1ExtraCurseChance, exclusiveSkills, List.of());
        }
    }

    /** Kỹ năng Vũ Khí Độc Quyền đang mở: mọi bậc đã đạt, khi vũ khí đủ cấp ghi trong u_Skill. */
    private List<Integer> activeExclusiveSkills(OriginalHeroExpansionState st, int origHeroId) {
        ExclusiveWeapon weapon = catalog.exclusiveForHero(origHeroId);
        if (weapon == null || !st.isExclusiveActivated()) {
            return List.of();
        }
        return catalog.exclusiveGrades(weapon.id()).stream()
                .filter(g -> g.grade() <= st.getExclusiveGrade())
                .flatMap(g -> g.skills().stream())
                .filter(skill -> st.getExclusiveLevel() >= skill.val())
                .map(Pair::id)
                .toList();
    }

    /** Thor / Asuka Bậc 4: Thiên Phú Chậm Chạp không còn trừ tốc độ. */
    public boolean ignoresSluggishSlow(Long heroInstanceId) {
        return ExclusiveSkillCatalog.passives(computeCombatExtras(heroInstanceId).exclusiveSkills())
                .contains(ExclusiveSkillCatalog.Passive.SLUGGISH_IMMUNE);
    }

    public CombatExtras computeCombatExtras(Long heroInstanceId) {
        OriginalHeroExpansionState st = heroInstanceId == null ? null
                : combatState(heroInstanceId);
        OriginalHeroInstance hero = st == null ? null : heroRepo.findById(heroInstanceId).orElse(null);
        if (hero == null) {
            return new CombatExtras(Map.of(), 0.0);
        }
        int origHeroId = hero.getOriginalHeroId().intValue();
        Map<Integer, Integer> aid = new HashMap<>();
        Integer aidGroup = catalog.aidGroupForHero(origHeroId);
        if (aidGroup != null) {
            for (AidSkill skill : activeAidSkills(st, aidGroup)) {
                aid.put(skill.groupId(), skill.level());
            }
        }
        List<Integer> exclusive = activeExclusiveSkills(st, origHeroId);
        double extraCurse = exclusive.stream().mapToDouble(OriginalHeroExpansionService::exclusiveExtraCurseChance)
                .max().orElse(0.0);
        AidNode star = aidGroup == null || st.getAidStarId() <= 0 ? null : catalog.aidNode(aidGroup, st.getAidStarId());
        return new CombatExtras(aid, extraCurse, exclusive, activeBattleSkills(st, origHeroId), star == null ? 0 : star.round());
    }

    /** Kỹ năng trận của Thẻ Tarot (TAB_TotemGrade), Thế Thân (TAB_StandGrade) và Máy Dẫn Lực (TAB_OrbmentSkill). */
    private List<Integer> activeBattleSkills(OriginalHeroExpansionState st, int origHeroId) {
        List<Integer> out = new ArrayList<>();
        if (st.getTotemId() > 0) {
            TotemGrade grade = catalog.totemGrade(st.getTotemId(), Math.max(1, st.getTotemGrade()));
            if (grade != null) out.addAll(grade.skills());
        }
        StandSpec stand = catalog.standForHero(origHeroId);
        if (stand != null && st.isStandActivated()) {
            // u_Skill của bậc đang đạt thay hẳn bậc trước (11151401 → 11151404)
            catalog.standGrades(stand.id()).stream().filter(g -> g.grade() <= st.getStandGrade() && !g.skills().isEmpty())
                    .max(Comparator.comparingInt(StandGrade::grade)).ifPresent(g -> out.addAll(g.skills()));
        }
        OrbmentSpec orbment = st.getOrbmentId() > 0 ? catalog.orbment(st.getOrbmentId()) : null;
        if (orbment != null) {
            int total = readIntMap(st.getOrbmentGemsJson()).values().stream().map(catalog::orbmentGem)
                    .filter(java.util.Objects::nonNull).mapToInt(OrbmentGem::level).sum();
            CombatScript.Skill skill = CombatScript.orbmentSkill(orbment.skillGroup(), total);
            if (skill != null) out.add(skill.id());
        }
        return out;
    }

    /** TAB_Skill Vũ Khí Độc Quyền Bậc 2: tỉ lệ kèm thêm 1 tầng Lời nguyền ở chiêu 1. */
    private static double exclusiveExtraCurseChance(int skillId) {
        return switch (skillId) {
            case 15150221 -> 0.50; // Songoku: Kamehameha / Kaioken Kamehameha
            case 15250121 -> 0.25; // Meliodas: Thần Thiên Trảm
            case 15251321 -> 0.50; // Orochi: Trụ Linh Khí
            default -> 0.0;
        };
    }

    /**
     * Mỗi nhóm kỹ năng hoàn thiện chỉ dùng 1 kỹ năng (UIAidProjectSkill.lua): mốc 5/19, 10/24, 14/28.
     * Mốc Cây Tà Ác đã chọn thay cho mốc Cây Sự Sống cùng nhóm.
     */
    private List<AidSkill> activeAidSkills(OriginalHeroExpansionState st, int aidGroup) {
        Map<Integer, Integer> chosen = readIntMap(st.getAidSkillsJson());
        List<AidSkill> out = new ArrayList<>();
        for (int[] pair : new int[][]{{19, 5}, {24, 10}, {28, 14}}) {
            for (int starId : pair) {
                AidNode node = aidSkillNode(aidGroup, starId);
                int index = chosen.getOrDefault(starId, 0);
                if (node == null || starId > st.getAidStarId() || index < 1 || index > node.skills().size()) continue;
                AidSkill skill = catalog.aidSkill(node.skills().get(index - 1));
                if (skill != null) out.add(skill);
                break;
            }
        }
        return out;
    }

    private AidNode aidSkillNode(int aidGroup, int starId) {
        for (int tree = 1; tree <= 2; tree++) {
            for (AidNode n : catalog.aidNodes(aidGroup, tree)) {
                if (n.starId() == starId && !n.skills().isEmpty()) return n;
            }
        }
        return null;
    }

    /**
     * Thuộc tính 22–25 của Bổ Hoàn là "Tăng trưởng HP/Công/Thủ/Tốc", không phải điểm cộng thẳng.
     * Quy đổi theo UIAidProject.lua: tăng trưởng × hệ số sao × hệ số đột phá × cấp (Thủ/Tốc chỉ nhân cấp).
     */
    private void addGrowthAttrs(Map<Integer, Long> sum, Map<Integer, Long> growth, OriginalHeroInstance hero) {
        if (growth.isEmpty()) return;
        List<Double> factors = growthFactors(hero);
        double hp = factors.get(0);
        double atk = factors.get(1);
        double level = factors.get(2);
        growth.forEach((attr, value) -> {
            switch (attr) {
                case 22 -> sum.merge(6, (long) (value * hp), Long::sum);
                case 23 -> sum.merge(7, (long) (value * atk), Long::sum);
                case 24 -> sum.merge(8, (long) (value * level), Long::sum);
                case 25 -> sum.merge(9, (long) (value * level), Long::sum);
                default -> sum.merge(attr, value, Long::sum);
            }
        });
    }

    private List<Double> growthFactors(OriginalHeroInstance hero) {
        long id = hero.getOriginalHeroId();
        var star = progression.getStarProgression(id, hero.getStars());
        var brk = progression.getBreakthrough(id, hero.getBreakthrough());
        double level = hero.getLevel() / 10000.0;
        return List.of(level * star.racialLifeMultiple() / 10000.0 * brk.lifeMultiple() / 10000.0,
                level * star.racialAttackMultiple() / 10000.0 * brk.attackMultiple() / 10000.0, level, level);
    }

    private Map<Integer, Long> collectAttrsFromState(OriginalHeroExpansionState st, OriginalHeroInstance hero) {
        int origHeroId = hero.getOriginalHeroId().intValue();
        Map<Integer, Long> sum = new LinkedHashMap<>();

        // 1. Exclusive Weapon
        ExclusiveWeapon ew = catalog.exclusiveForHero(origHeroId);
        if (ew != null && st.isExclusiveActivated()) {
            ExclusiveLevel lv = catalog.exclusiveLevel(ew.lvType(), Math.max(1, st.getExclusiveLevel()));
            if (lv != null) addPairs(sum, lv.attributes());
            ExclusiveGrade gr = catalog.exclusiveGrade(ew.id(), st.getExclusiveGrade());
            if (gr != null) addPairs(sum, gr.attributes());
            for (int skillId : activeExclusiveSkills(st, origHeroId)) {
                addPairs(sum, catalog.exclusiveSkills().getOrDefault(skillId, List.of()));
            }
        }

        // 2. AidProject
        Integer aidGroup = catalog.aidGroupForHero(origHeroId);
        if (aidGroup != null && st.getAidStarId() > 0) {
            Map<Integer, Long> growth = new LinkedHashMap<>();
            for (AidNode n : catalog.aidNodes(aidGroup)) {
                if (n.starId() <= st.getAidStarId()) {
                    addPairs(growth, n.attributes());
                }
            }
            addGrowthAttrs(sum, growth, hero);
            for (AidSkill skill : activeAidSkills(st, aidGroup)) {
                addPairs(sum, skill.attributes());
            }
        }

        // 3. Follower
        if (st.getFollowerGrade() > 0) {
            followerBaseAttrs(st.getFollowerGrade()).forEach((id, val) -> sum.merge(id, val, Long::sum));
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

    private HeroExpansionBonus computeBonusFromState(OriginalHeroExpansionState st, OriginalHeroInstance hero) {
        Map<Integer, Long> sum = collectAttrsFromState(st, hero);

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

    /** Hệ thống mở rộng của tướng thuộc người chơi khác: chỉ đọc, không tạo trạng thái mới. */
    @Transactional(readOnly = true)
    public OverviewDto viewOverview(PlayerProfile owner, OriginalHeroInstance hero) {
        OriginalHeroExpansionState st = stateRepo.findByHeroInstanceId(hero.getId())
                .orElseGet(() -> new OriginalHeroExpansionState(owner.getId(), hero.getId()));
        return buildOverview(owner, hero, st);
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalHeroInstance hero, OriginalHeroExpansionState st) {
        int origHeroId = hero.getOriginalHeroId().intValue();
        var heroJson = heroCatalog.getHero(origHeroId);
        String heroName = heroJson != null ? heroJson.path("originalName").asText(heroJson.path("name").asText("Anh Hùng #" + origHeroId)) : "Anh Hùng #" + origHeroId;

        ExclusiveDto exclusiveDto = buildExclusiveDto(p, origHeroId, st);
        AidProjectDto aidDto = buildAidDto(p, origHeroId, hero, st);
        FollowerDto followerDto = buildFollowerDto(p, st);
        StandDto standDto = buildStandDto(p, origHeroId, st);
        OriginalHeroExpansionState eff = withInheritedGear(st, p.getId(), hero.getId());
        OrbmentDto orbmentDto = buildOrbmentDto(p, eff);
        TotemDto totemDto = buildTotemDto(p, eff);
        HeroExpansionBonus b = computeBonusFromState(eff, hero);
        BonusSummaryDto bonusDto = new BonusSummaryDto(
                b.flatHp(), b.flatAtk(), b.flatDef(), b.flatSpd(),
                b.hpPct(), b.atkPct(), b.critRate(), b.dmgBonus(), b.dmgReduct(), b.extraPower());

        return new OverviewDto(
                hero.getId(), origHeroId, heroName, hero.getStars(), p.getPlayerLevel(),
                exclusiveDto, aidDto, followerDto, standDto, orbmentDto, totemDto, bonusDto, eff != st);
    }

    private ExclusiveDto buildExclusiveDto(PlayerProfile p, int origHeroId, OriginalHeroExpansionState st) {
        ExclusiveWeapon w = catalog.exclusiveForHero(origHeroId);
        if (w == null) {
            return new ExclusiveDto(false, 0, 0, "", "", false, 0, 0, 0, 0,
                    List.of(), List.of(), List.of(), List.of(), false, false, List.of(),
                    List.of(), List.of(), List.of(), List.of(), List.of(), 0);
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
                toAttrDtos(attrMap), actCost, lvCost, grCost, canLv, canGr, gradeDtos,
                toAttrDtos(exclusiveAttrs(w, 1, 0)), toAttrDtos(exclusiveAttrs(w, exclusiveLevelCap(w), maxGrade)),
                canLv ? gainOf(catalog.exclusiveLevel(w.lvType(), st.getExclusiveLevel() + 1).attributes(), lvSpec.attributes()) : List.of(),
                canGr ? gainOf(catalog.exclusiveGrade(w.id(), st.getExclusiveGrade() + 1).attributes(), curG.attributes()) : List.of(),
                st.isExclusiveActivated() ? toCostDtos(p, exclusiveRefundPairs(w, st)) : List.of(), EXCLUSIVE_RESET_GEMS);
    }

    private Map<Integer, Long> exclusiveAttrs(ExclusiveWeapon w, int level, int grade) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        ExclusiveLevel lv = catalog.exclusiveLevel(w.lvType(), level);
        if (lv != null) addPairs(sum, lv.attributes());
        ExclusiveGrade g = catalog.exclusiveGrade(w.id(), grade);
        if (g != null) addPairs(sum, g.attributes());
        return sum;
    }

    /** Cấp cuối cùng có trong TAB_ExclusiveLevel của loại vũ khí này. */
    private int exclusiveLevelCap(ExclusiveWeapon w) {
        return catalog.exclusiveGrades(w.id()).stream().mapToInt(ExclusiveGrade::maxLevel).max().orElse(1);
    }

    /** UIHeroUniqueSell: hoàn vật liệu kích hoạt, mọi cấp và mọi bậc đã lên. */
    private List<Pair> exclusiveRefundPairs(ExclusiveWeapon w, OriginalHeroExpansionState st) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        addPairs(sum, w.activateCost());
        for (int lv = 1; lv < st.getExclusiveLevel(); lv++) {
            ExclusiveLevel spec = catalog.exclusiveLevel(w.lvType(), lv);
            if (spec != null) addPairs(sum, spec.cost());
        }
        for (ExclusiveGrade g : catalog.exclusiveGrades(w.id())) {
            if (g.grade() < st.getExclusiveGrade()) addPairs(sum, g.cost());
        }
        return sum.entrySet().stream().map(e -> new Pair(e.getKey(), e.getValue())).toList();
    }

    private AidProjectDto buildAidDto(PlayerProfile p, int origHeroId, OriginalHeroInstance hero, OriginalHeroExpansionState st) {
        int heroStars = hero.getStars();
        Integer groupId = catalog.aidGroupForHero(origHeroId);
        if (groupId == null) {
            return new AidProjectDto(false, 0, catalog.aidUnlockStar(), heroStars >= catalog.aidUnlockStar(),
                    st.getAidTree(), 0, 0, 0, List.of(), List.of(), AID_EVIL_TREE_STAR, 0, List.of(), List.of());
        }
        int tree = st.getAidTree() == 2 ? 2 : 1;
        int maxStar = catalog.aidNodes(groupId).stream().mapToInt(AidNode::starId).max().orElse(0);
        int rate = 0;
        Map<Integer, Long> totalAttrs = new LinkedHashMap<>();
        for (AidNode n : catalog.aidNodes(groupId)) {
            if (n.starId() <= st.getAidStarId()) {
                rate = Math.max(rate, n.rate());
                addPairs(totalAttrs, n.attributes());
            }
        }
        List<AidNodeDto> nodeDtos = new ArrayList<>();
        Map<Integer, Integer> chosen = readIntMap(st.getAidSkillsJson());
        for (AidNode n : catalog.aidNodes(groupId)) {
            boolean unlocked = n.starId() <= st.getAidStarId();
            boolean isNext = n.starId() == st.getAidStarId() + 1;
            Map<Integer, Long> na = new LinkedHashMap<>();
            addPairs(na, n.attributes());
            List<AidSkillDto> skillDtos = new ArrayList<>();
            for (int i = 0; i < n.skills().size(); i++) {
                AidSkill s = catalog.aidSkill(n.skills().get(i));
                if (s != null) {
                    skillDtos.add(new AidSkillDto(i + 1, s.id(), s.icon(), s.name(), s.desc(),
                            chosen.getOrDefault(n.starId(), 0) == i + 1));
                }
            }
            nodeDtos.add(new AidNodeDto(
                    n.starId(), n.lineId(), n.round(), n.rate(), n.name(), n.iconId(), n.desc(),
                    unlocked, isNext, toAttrDtos(na), toCostDtos(p, n.itemCost()), skillDtos,
                    n.tree(), n.heroCostStar(), n.heroCostCount()
            ));
        }
        return new AidProjectDto(true, groupId, catalog.aidUnlockStar(), heroStars >= catalog.aidUnlockStar(),
                tree, st.getAidStarId(), maxStar, rate, toAttrDtos(totalAttrs),
                nodeDtos.stream().filter(n -> n.tree() == tree).toList(),
                AID_EVIL_TREE_STAR, nodeDtos.stream().filter(AidNodeDto::unlocked).mapToInt(AidNodeDto::round).max().orElse(0),
                growthFactors(hero), nodeDtos);
    }

    private FollowerDto buildFollowerDto(PlayerProfile p, OriginalHeroExpansionState st) {
        int grade = Math.max(0, Math.min(6, st.getFollowerGrade()));
        FollowerGrade cur = catalog.followerGrade(grade);
        FollowerGrade next = catalog.followerGrade(grade + 1);
        List<FollowerStatDto> activeStats = readFollowerStats(st.getFollowerStatsJson());
        List<FollowerStatDto> pendingStats = readFollowerStats(st.getFollowerPendingJson());
        List<CostDto> upCost = (cur != null && grade < 6) ? toCostDtos(p, cur.upCost()) : List.of();
        List<CostDto> refCost = (cur != null && grade >= 2) ? toCostDtos(p, cur.refreshCost()) : List.of();
        List<List<CostDto>> lockCosts = new ArrayList<>();
        for (int n = 1; catalog.followerLock(n) != null; n++) lockCosts.add(toCostDtos(p, catalog.followerLock(n).cost()));

        return new FollowerDto(true, grade, 6,
                cur != null ? cur.name() : "Servant Frame",
                next != null ? next.name() : "Đạt tối đa",
                toAttrDtos(followerBaseAttrs(grade)), activeStats, pendingStats,
                upCost, refCost, lockCosts.isEmpty() ? List.of() : lockCosts.get(0), grade < 6, grade >= 2,
                next != null ? toAttrDtos(followerBaseAttrs(grade + 1)) : List.of(),
                followerMeta(cur, activeStats), followerMeta(cur, pendingStats), lockCosts,
                grade > 0 ? toCostDtos(p, cur.returnItems()) : List.of(), grade > 0 ? recycleCost(cur) : 0);
    }

    private static long recycleCost(FollowerGrade grade) {
        return grade.returnCost().stream().filter(c -> c.id() == OriginalRewardService.DIAMOND).mapToLong(Pair::val).sum();
    }

    private List<FollowerStatMetaDto> followerMeta(FollowerGrade grade, List<FollowerStatDto> stats) {
        List<FollowerStatMetaDto> out = new ArrayList<>();
        for (int i = 0; i < stats.size(); i++) {
            FollowerStatDto s = stats.get(i);
            int type = grade != null && i < grade.randomTypes().size() ? grade.randomTypes().get(i) : i + 1;
            int max = catalog.followerRandoms(type).stream().filter(r -> r.attrId() == s.attrId())
                    .flatMap(r -> r.tiers().stream()).mapToInt(FollowerTier::max).max().orElse(s.value());
            AttrMeta m = catalog.attr(s.attrId());
            out.add(new FollowerStatMetaDto(m.icon(), m.percent(), max));
        }
        return out;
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
                g.grade(), g.maxLevel(), g.qualityName(), g.desc(), grade >= g.grade(), g.quality()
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

        Map<Integer, OriginalTotemCard> stored = totemCards.byTotem(p.getId());
        List<TotemChoiceDto> choices = catalog.allTotems().stream()
                .map(t -> {
                    OriginalHeroExpansionState holder = holderByTotem.get(t.id());
                    OriginalTotemCard card = stored.get(t.id());
                    return new TotemChoiceDto(
                            t.id(), t.name(), t.desc(), t.icon(),
                            holder != null ? holder.getHeroInstanceId() : null,
                            holder != null ? heroNameById.get(holder.getHeroInstanceId()) : null,
                            holder != null ? Math.max(1, holder.getTotemLevel()) : card != null ? card.getLevel() : 1,
                            holder != null ? Math.max(1, holder.getTotemGrade()) : card != null ? card.getGrade() : 1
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
                gradeDtos, choices, equipped != null ? totemGain(equipped.id(), level, grade, maxLv) : List.of()
        );
    }

    /** UICardRaise.drawUI: số xanh = thuộc tính của cấp kế tiếp, hoặc của bậc kế tiếp khi đã chạm trần cấp. */
    private List<AttrDto> totemGain(int totemId, int level, int grade, int maxLevel) {
        Map<Integer, Long> gain = new LinkedHashMap<>();
        if (level >= maxLevel) {
            TotemGrade next = catalog.totemGrade(totemId, grade + 1);
            if (next != null) addPairs(gain, next.attributes());
        } else {
            TotemLevel next = catalog.totemLevel(totemId, level + 1);
            if (next != null) addPairs(gain, next.attributes());
        }
        return toAttrDtos(gain);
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
        if (hero.getStars() < curG.heroStar()) {
            throw new IllegalStateException("Cần anh hùng đạt " + curG.heroStar() + " sao"); // TAB_Describe[3558]
        }
        consumePairs(p, curG.cost());
        st.setExclusiveGrade(st.getExclusiveGrade() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Tiến bậc [" + w.name() + "] lên Bậc " + st.getExclusiveGrade() + "!",
                Map.of("grade", st.getExclusiveGrade()), buildOverview(p, hero, st));
    }

    /** MSG_EXCLUSIVE_RESOLVE (UIHeroUniqueSell): tốn Kim Cương, vũ khí về chưa kích hoạt, hoàn 100% vật liệu. */
    @Transactional
    public ActionResultDto resetExclusive(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        ExclusiveWeapon w = catalog.exclusiveForHero(hero.getOriginalHeroId().intValue());
        if (w == null || !st.isExclusiveActivated()) {
            throw new IllegalStateException("Cần kích hoạt Vũ Khí Độc Quyền trước.");
        }
        consumePairs(p, List.of(new Pair(OriginalRewardService.DIAMOND, EXCLUSIVE_RESET_GEMS)));
        List<GrantedItem> granted = grantRefundPairs(p, exclusiveRefundPairs(w, st));
        st.setExclusiveActivated(false);
        st.setExclusiveLevel(1);
        st.setExclusiveGrade(0);
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã cài lại [" + w.name() + "], hoàn trả 100% vật liệu!",
                Map.of("rewards", granted), buildOverview(p, hero, st));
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
        return new ActionResultDto("Đã chuyển sang " + (tree == 2 ? "Cây Tà Ác" : "Cây Sự Sống") + ".", Map.of("tree", tree), buildOverview(p, hero, st));
    }

    /** MSG_HERO_AID_REQ: thắp nút kế tiếp. Nút có u_Consume1 cần thêm bản thể (heroIds) của chính tướng này. */
    @Transactional
    public ActionResultDto activateAidNode(long heroInstanceId, List<Long> heroIds) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        Integer groupId = catalog.aidGroupForHero(hero.getOriginalHeroId().intValue());
        if (groupId == null) throw new IllegalStateException("Anh Hùng này không có bảng Bổ Hoàn.");
        int nextId = st.getAidStarId() + 1;
        AidNode target = catalog.aidNodes(groupId).stream().filter(n -> n.starId() == nextId).findFirst()
                .orElseThrow(() -> new IllegalStateException("Đã hoàn thành toàn bộ Kế Hoạch Bổ Hoàn!"));
        int needStar = target.tree() == 2 ? AID_EVIL_TREE_STAR : catalog.aidUnlockStar();
        if (hero.getStars() < needStar) {
            throw new IllegalStateException("Anh Hùng cần đạt " + needStar + " sao để thắp sáng nút này.");
        }
        List<Long> copies = heroIds == null ? List.of() : heroIds;
        if (copies.size() != target.heroCostCount()) {
            throw new IllegalArgumentException(target.heroCostCount() == 0
                    ? "Nút này không cần bản thể Anh Hùng."
                    : "Cần chọn đúng " + target.heroCostCount() + " bản thể " + target.heroCostStar() + " sao của Anh Hùng này.");
        }
        consumePairs(p, target.itemCost());
        if (!copies.isEmpty()) {
            awakeningService.consumeOwnCopies(p, hero, target.heroCostStar(), copies);
        }
        st.setAidStarId(target.starId());
        st.setAidTree(target.tree());
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã thắp sáng nút [" + target.name() + "] (" + target.rate() + "%)!",
                Map.of("starId", target.starId(), "rate", target.rate()), buildOverview(p, hero, st));
    }

    /** MSG_HERO_AID_SLEECT_SKILL_REQ: chọn 1 kỹ năng hoàn thiện ở mốc đã thắp sáng, đổi lại miễn phí. */
    @Transactional
    public ActionResultDto selectAidSkill(long heroInstanceId, int starId, int index) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        Integer groupId = catalog.aidGroupForHero(hero.getOriginalHeroId().intValue());
        AidNode node = groupId == null ? null : aidSkillNode(groupId, starId);
        if (node == null) throw new IllegalArgumentException("Nút này không có kỹ năng hoàn thiện.");
        if (starId > st.getAidStarId()) throw new IllegalStateException("Nút này chưa được thắp sáng.");
        if (index < 1 || index > node.skills().size()) throw new IllegalArgumentException("Kỹ năng hoàn thiện không hợp lệ.");
        Map<Integer, Integer> chosen = new java.util.TreeMap<>(readIntMap(st.getAidSkillsJson()));
        chosen.put(starId, index);
        try {
            st.setAidSkillsJson(mapper.writeValueAsString(chosen));
        } catch (com.fasterxml.jackson.core.JsonProcessingException ex) {
            throw new IllegalStateException(ex);
        }
        stateRepo.save(st);
        // TAB_Describe[3322]
        return new ActionResultDto("Kỹ năng hoàn thiện đã cài lại", Map.of("starId", starId, "index", index),
                buildOverview(p, hero, st));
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

    /** MSG_HERO_ATTENDANT_RECYCLE (UIMyHeroFollowerResolve): về chưa kích hoạt, hoàn u_Return, không hoàn phần xây dựng khế ước. */
    @Transactional
    public ActionResultDto recycleFollower(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        FollowerGrade cur = catalog.followerGrade(st.getFollowerGrade());
        if (st.getFollowerGrade() <= 0 || cur == null) throw new IllegalStateException("Tùy Tùng chưa kích hoạt.");
        consumePairs(p, cur.returnCost());
        List<GrantedItem> granted = grantRefundPairs(p, cur.returnItems());
        st.setFollowerGrade(0);
        st.setFollowerStatsJson("[]");
        st.setFollowerPendingJson("[]");
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto("Đã thu hồi thứ hạng Tùy Tùng!", Map.of("rewards", granted), buildOverview(p, hero, st));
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
        assertGearNotInherited(p, heroInstanceId);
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
        assertGearNotInherited(p, heroInstanceId);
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
        assertGearNotInherited(p, heroInstanceId);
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
        assertGearNotInherited(p, heroInstanceId);
        OriginalHeroExpansionState st = ensureState(p, hero);
        // TOTEM_DETTACH: chỉ tháo, thẻ giữ nguyên Lv & Bậc. Hoàn vật liệu chỉ có ở TOTEM_RESOLVE (resetTotem).
        if (totemId <= 0) {
            detachTotem(st);
            return new ActionResultDto("Đã tháo Thẻ Tarot.", Map.of(), buildOverview(p, hero, st));
        }
        TotemSpec ts = catalog.totem(totemId);
        if (ts == null) throw new IllegalArgumentException("Không tìm thấy Totem #" + totemId);
        if (st.getTotemId() == totemId) {
            return new ActionResultDto("Anh Hùng đang trang bị Thẻ Tarot [" + ts.name() + "].",
                    Map.of("totemId", totemId), buildOverview(p, hero, st));
        }

        // UICardSelect:wear — tháo thẻ cũ của tướng này, tháo thẻ mới khỏi tướng đang giữ (Luật 86 #2), rồi gắn
        detachTotem(st);
        Long transferredFromHeroId = null;
        for (OriginalHeroExpansionState other : stateRepo.findByPlayerId(p.getId())) {
            if (!Objects.equals(other.getHeroInstanceId(), heroInstanceId) && other.getTotemId() == totemId) {
                transferredFromHeroId = other.getHeroInstanceId();
                detachTotem(other);
                break;
            }
        }
        var card = totemCards.find(p.getId(), totemId);
        int targetLevel = card.map(OriginalTotemCard::getLevel).orElse(1);
        int targetGrade = card.map(OriginalTotemCard::getGrade).orElse(1);

        st.setTotemId(totemId);
        st.setTotemLevel(targetLevel);
        st.setTotemGrade(targetGrade);
        stateRepo.save(st);

        Map<String, Object> extra = new LinkedHashMap<>();
        extra.put("totemId", totemId);
        extra.put("level", targetLevel);
        extra.put("grade", targetGrade);
        if (transferredFromHeroId != null) extra.put("transferredFromHeroId", transferredFromHeroId);

        String msg = transferredFromHeroId != null
                ? "Đã chuyển Thẻ Tarot [" + ts.name() + "] (Lv." + targetLevel + ") sang Anh Hùng này!"
                : "Đã trang bị Thẻ Tarot [" + ts.name() + "]!";
        return new ActionResultDto(msg, extra, buildOverview(p, hero, st));
    }

    /** Tháo thẻ khỏi tướng, cất Lv & Bậc vào kho thẻ. */
    private void detachTotem(OriginalHeroExpansionState st) {
        totemCards.keep(st);
        st.setTotemId(0);
        st.setTotemLevel(1);
        st.setTotemGrade(1);
        stateRepo.save(st);
    }

    @Transactional
    public ActionResultDto resetTotem(long heroInstanceId) {
        PlayerProfile p = lockedPlayer();
        OriginalHeroInstance hero = requireOwnedHero(p, heroInstanceId);
        assertGearNotInherited(p, heroInstanceId);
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
        assertGearNotInherited(p, heroInstanceId);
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
        assertGearNotInherited(p, heroInstanceId);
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
