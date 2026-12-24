package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.AttrPair;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.CardSpec;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.CostPair;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.GradeSpec;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.HoleSpec;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.LevelSpec;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.PackSpec;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalDuelDiskState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.DuelMonsterCode;
import com.academy.arena.dto.OriginalDuelDiskDtos.ActionResultDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.CardPreviewDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.CardViewDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.CostItemDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.GradeTierDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.HandbookFamilyDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.HoleDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.IdentifySeatDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.OverviewDto;
import com.academy.arena.dto.OriginalDuelDiskDtos.PackStockDto;
import com.academy.arena.repository.OriginalDuelDiskStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;

/**
 * E4 — Duel Disk + Thẻ Quyết Đấu gốc ({@code dueldisk_pb} + {@code card_pb}):
 * <ul>
 *   <li>8 bậc {@code TAB_DueldiskGrade} (MaxLevel 30..240, {@code AttRatio} 20%..50%), 240 cấp {@code TAB_DueldiskLevel}.</li>
 *   <li>4 ô thẻ {@code TAB_DueldiskHole} mở ở Bậc 1..4, kích hoạt đầu hiệp theo vòng {@code u_SkillRound} (1/5/9, 2/6/10, 3/7/11, 4/8/12).</li>
 *   <li>145 cấu hình thẻ thuộc 19 dòng quái gốc trong {@code TAB_DuelCard}: Giám định gói thẻ (3501/3502/3503), Gắn ô (không trùng Type), Sắp xếp thứ tự kỹ năng, Nâng Sao ({@code u_StarCost}), Tiến Hóa Kính Toái ({@code u_EvoCost}), Phân Giải ({@code u_Resolve}).</li>
 * </ul>
 * QUY ƯỚC Q13: mở tự do Duel Disk và cả 4 ghế giám định ngay (không chờ timer giờ thực; khi không có sẵn gói thẻ 3501/3502/3503 có thể giám định nhanh bằng Kim Cương: 100 / 250 / 500 KC).
 */
@Service
public class OriginalDuelDiskService {

    public static final int ITEM_MILLENNIUM_EYE = 1105;   // Thiên Niên Nhãn
    public static final int ITEM_MILLENNIUM_ROD = 1017;   // Thiên Niên Tích Mộc
    public static final int ITEM_MILLENNIUM_KEY = 1144;   // Chìa Khóa Ngàn Năm
    public static final int PACK_RELIC = 3501;            // Thẻ Di Tích
    public static final int PACK_ABYSS = 3502;            // Thẻ Vực Sâu
    public static final int PACK_ATEM = 3503;             // Thẻ Atem Thất Truyền
    public static final long RELIC_PACK_GOLD_PRICE = 1_800_000L; // TAB_SimpleShop[3501]: {8001, 1800000}
    public static final int RELIC_PACK_DAILY_LIMIT = 12;         // TAB_SimpleShop[3501]: LimitNum = 12

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalDuelDiskStateRepository stateRepo;
    private final OriginalDuelDiskCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalRewardService rewards;
    private final ObjectMapper mapper;
    private final boolean starterTestMode;
    private final boolean devKeepResources;
    private ObjectProvider<CombatTeamBuilderService> teamBuilderProvider;

    @Autowired(required = false)
    public void setTeamBuilderProvider(ObjectProvider<CombatTeamBuilderService> teamBuilderProvider) {
        this.teamBuilderProvider = teamBuilderProvider;
    }

    public OriginalDuelDiskService(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository playerRepo,
            OriginalDuelDiskStateRepository stateRepo,
            OriginalDuelDiskCatalog catalog,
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

    private void ensureDevMaterials(PlayerProfile p) {
        if (!devKeepResources) return;
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        topUpItem(p.getId(), stacks, ITEM_MILLENNIUM_EYE, 500, 5000);
        topUpItem(p.getId(), stacks, ITEM_MILLENNIUM_ROD, 100, 500);
        topUpItem(p.getId(), stacks, ITEM_MILLENNIUM_KEY, 50, 200);
        topUpItem(p.getId(), stacks, PACK_RELIC, 3, 10);
        topUpItem(p.getId(), stacks, PACK_ABYSS, 2, 5);
        topUpItem(p.getId(), stacks, PACK_ATEM, 1, 5);
    }

    private void topUpItem(Long playerId, Map<Integer, Long> stacks, int itemId, long minThreshold, long targetAmount) {
        long have = stacks.getOrDefault(itemId, 0L);
        if (have < minThreshold) {
            rewards.addStack(playerId, itemId, targetAmount - have);
            stacks.put(itemId, targetAmount);
        }
    }

    private OriginalDuelDiskState ensureState(PlayerProfile p) {
        OriginalDuelDiskState state = stateRepo.findByPlayerId(p.getId()).orElseGet(() -> {
            OriginalDuelDiskState st = new OriginalDuelDiskState(p.getId());
            // Cấp thẻ khởi đầu Hắc Long Mắt Đỏ (1110 / item 1710101) nếu túi chưa có thẻ nào
            boolean hasAnyCard = catalog.cards().stream().anyMatch(c -> rewards.stackCount(p.getId(), c.itemId()) > 0);
            if (!hasAnyCard) {
                rewards.addStack(p.getId(), 1710101, 1);
            }
            if (starterTestMode) {
                // Cấp thêm nguyên liệu dưỡng & gói thẻ mẫu trong chế độ test/local (QUY ƯỚC Q13)
                if (rewards.stackCount(p.getId(), ITEM_MILLENNIUM_EYE) < 200) {
                    rewards.addStack(p.getId(), ITEM_MILLENNIUM_EYE, 500);
                }
                if (rewards.stackCount(p.getId(), ITEM_MILLENNIUM_ROD) < 50) {
                    rewards.addStack(p.getId(), ITEM_MILLENNIUM_ROD, 100);
                }
                if (rewards.stackCount(p.getId(), ITEM_MILLENNIUM_KEY) < 20) {
                    rewards.addStack(p.getId(), ITEM_MILLENNIUM_KEY, 50);
                }
                if (rewards.stackCount(p.getId(), PACK_RELIC) < 3) rewards.addStack(p.getId(), PACK_RELIC, 5);
                if (rewards.stackCount(p.getId(), PACK_ABYSS) < 2) rewards.addStack(p.getId(), PACK_ABYSS, 3);
                if (rewards.stackCount(p.getId(), PACK_ATEM) < 1) rewards.addStack(p.getId(), PACK_ATEM, 2);
            }
            st.setLevel(1);
            st.setGrade(1);
            // Mặc định cả 4 ô đều trống — người chơi phải chủ động gắn thẻ thì vào ải mới thi triển
            st.setSlotsJson("[0,0,0,0]");
            st.setIdentifyJson("[0,0,0,0]");
            st.setDiscoveredTypesJson("[11]");
            return stateRepo.save(st);
        });
        ensureDevMaterials(p);
        return state;
    }

    private List<Integer> readIntList(String json, int minSize) {
        List<Integer> out = new ArrayList<>();
        try {
            if (json != null && !json.isBlank()) {
                out.addAll(mapper.readValue(json, new TypeReference<List<Integer>>() { }));
            }
        } catch (Exception ignored) { }
        while (out.size() < minSize) out.add(0);
        return out;
    }

    private Set<Integer> readIntSet(String json) {
        Set<Integer> out = new LinkedHashSet<>();
        try {
            if (json != null && !json.isBlank()) {
                out.addAll(mapper.readValue(json, new TypeReference<List<Integer>>() { }));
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
            if (c.count() <= 0) continue;
            long have = ownedAmount(p, c.itemId());
            if (have < c.count()) {
                throw new IllegalStateException("Không đủ " + items.name(c.itemId())
                        + " (cần " + c.count() + ", hiện có " + have + ").");
            }
        }
        for (CostPair c : costs) {
            if (c.count() <= 0) continue;
            switch (c.itemId()) {
                case OriginalRewardService.GOLD -> p.setGold(p.getGold() - c.count());
                case OriginalRewardService.DIAMOND -> p.setGems(p.getGems() - c.count());
                case OriginalRewardService.HERO_EXP -> p.setHeroExp(p.getHeroExp() - c.count());
                case OriginalRewardService.BREAK_STONE -> p.setBreakthroughStones(p.getBreakthroughStones() - c.count());
                default -> rewards.addStack(p.getId(), c.itemId(), -c.count());
            }
        }
    }

    private List<CostItemDto> toCostDtos(PlayerProfile p, List<CostPair> costs, Map<Integer, Long> stacks) {
        List<CostItemDto> out = new ArrayList<>();
        for (CostPair c : costs) {
            var it = items.get(c.itemId());
            out.add(new CostItemDto(
                    c.itemId(),
                    items.name(c.itemId()),
                    it == null ? 2 : it.quality(),
                    it == null ? c.itemId() : it.icon(),
                    c.count(),
                    ownedAmount(p, c.itemId(), stacks)
            ));
        }
        return out;
    }

    private static long[] sumDiskStats(OriginalDuelDiskCatalog catalog, int level, int grade) {
        long hp = 0, atk = 0, def = 0, spd = 0;
        LevelSpec ls = catalog.level(level);
        if (ls != null) {
            for (AttrPair a : ls.attributes()) {
                switch (a.attrId()) {
                    case 2 -> hp += a.value();
                    case 3 -> atk += a.value();
                    case 4 -> def += a.value();
                    case 5 -> spd += a.value();
                    default -> { }
                }
            }
        }
        GradeSpec gs = catalog.grade(grade);
        if (gs != null) {
            for (AttrPair a : gs.attributes()) {
                switch (a.attrId()) {
                    case 2 -> hp += a.value();
                    case 3 -> atk += a.value();
                    case 4 -> def += a.value();
                    case 5 -> spd += a.value();
                    default -> { }
                }
            }
        }
        return new long[]{hp, atk, def, spd};
    }

    private static long packQuickBuyGems(int packItemId) {
        return switch (packItemId) {
            case PACK_RELIC -> 100L;
            case PACK_ABYSS -> 250L;
            case PACK_ATEM -> 500L;
            default -> 200L;
        };
    }

    private static CardPreviewDto toPreviewDto(CardSpec c) {
        if (c == null) return null;
        var sec = c.secondarySkill();
        return new CardPreviewDto(
                c.id(),
                c.name(),
                c.quality(),
                c.star(),
                c.evoLevel(),
                c.evoNeedLevel(),
                c.icon(),
                c.primarySkillName(),
                c.skills().isEmpty() ? 1 : c.skills().get(0).level(),
                c.primarySkillIcon(),
                c.primarySkillDesc(),
                sec != null ? sec.name() : "",
                sec != null ? sec.level() : 0,
                sec != null ? sec.icon() : 0,
                sec != null ? sec.description() : ""
        );
    }

    private CardViewDto toCardDto(PlayerProfile p, OriginalDuelDiskState st, CardSpec c, Map<Integer, Integer> holeByCardId) {
        return toCardDto(p, st, c, holeByCardId, rewards.stackMap(p.getId()), readIntSet(st.getLockedCardsJson()));
    }

    private CardViewDto toCardDto(PlayerProfile p, OriginalDuelDiskState st, CardSpec c, Map<Integer, Integer> holeByCardId, Map<Integer, Long> stacks) {
        return toCardDto(p, st, c, holeByCardId, stacks, readIntSet(st.getLockedCardsJson()));
    }

    private CardViewDto toCardDto(PlayerProfile p, OriginalDuelDiskState st, CardSpec c, Map<Integer, Integer> holeByCardId, Map<Integer, Long> stacks, Set<Integer> lockedIds) {
        long owned = stacks.getOrDefault(c.itemId(), 0L);
        int equippedHole = holeByCardId.getOrDefault(c.id(), 0);
        boolean locked = lockedIds != null && lockedIds.contains(c.id());
        CardSpec nextStar = catalog.nextStarCard(c);
        boolean canStarUp = nextStar != null && !c.starCost().isEmpty() && owned > 0;
        CardSpec nextEvo = catalog.nextEvoCard(c);
        boolean canEvolve = nextEvo != null && !c.evoCost().isEmpty() && owned > 0 && st.getLevel() >= nextEvo.evoNeedLevel();
        var sec = c.secondarySkill();
        return new CardViewDto(
                c.id(),
                c.type(),
                c.quality(),
                c.star(),
                c.evoLevel(),
                c.evoNeedLevel(),
                c.itemId(),
                c.name(),
                c.icon(),
                c.features(),
                c.lore(),
                c.primarySkillName(),
                c.skills().isEmpty() ? 1 : c.skills().get(0).level(),
                c.primarySkillIcon(),
                c.primarySkillDesc(),
                sec != null ? sec.name() : "",
                sec != null ? sec.level() : 0,
                sec != null ? sec.icon() : 0,
                sec != null ? sec.description() : "",
                c.needConfirm(),
                owned,
                equippedHole,
                canStarUp,
                nextStar != null ? nextStar.id() : null,
                toPreviewDto(nextStar),
                toCostDtos(p, c.starCost(), stacks),
                canEvolve,
                nextEvo != null ? nextEvo.id() : null,
                toPreviewDto(nextEvo),
                toCostDtos(p, c.evoCost(), stacks),
                toCostDtos(p, c.resolveReward(), stacks),
                locked
        );
    }

    private OverviewDto buildOverview(PlayerProfile p, OriginalDuelDiskState st) {
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        int lv = Math.max(1, Math.min(catalog.maxLevel(), st.getLevel()));
        int gr = Math.max(1, Math.min(catalog.maxGrade(), st.getGrade()));
        GradeSpec gs = catalog.grade(gr);
        int maxLvForGrade = gs != null ? gs.maxLevel() : catalog.maxLevel();
        int inheritPct = gs != null ? gs.attRatio() / 100 : 20;

        long[] stats = sumDiskStats(catalog, lv, gr);
        long combatPower = Math.round(stats[0] * 0.2 + stats[1] * 3.0 + stats[2] * 4.0 + stats[3] * 8.0);

        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        Map<Integer, Integer> holeByCardId = new HashMap<>();
        boolean slotsDirty = false;
        for (int i = 0; i < 4; i++) {
            int cid = slots.get(i);
            if (cid > 0) {
                HoleSpec hs = catalog.hole(i + 1);
                boolean holeUnlocked = hs == null || gr >= hs.clearGrade();
                CardSpec cs = catalog.card(cid);
                if (holeUnlocked && cs != null && stacks.getOrDefault(cs.itemId(), 0L) > 0) {
                    holeByCardId.put(cid, i + 1);
                } else {
                    slots.set(i, 0);
                    slotsDirty = true;
                }
            }
        }
        if (slotsDirty) {
            st.setSlotsJson(writeJson(slots));
            stateRepo.save(st);
        }

        List<HoleDto> holeDtos = new ArrayList<>(4);
        for (int i = 0; i < 4; i++) {
            HoleSpec hs = catalog.hole(i + 1);
            int clearGrade = hs != null ? hs.clearGrade() : (i + 1);
            boolean unlocked = gr >= clearGrade;
            int cid = slots.get(i);
            CardSpec cs = cid > 0 ? catalog.card(cid) : null;
            holeDtos.add(new HoleDto(
                    i + 1,
                    clearGrade,
                    unlocked,
                    hs != null ? hs.skillRounds() : List.of(i + 1),
                    cs != null ? toCardDto(p, st, cs, holeByCardId, stacks) : null
            ));
        }

        Set<Integer> discovered = readIntSet(st.getDiscoveredTypesJson());
        List<CardViewDto> ownedCards = new ArrayList<>();
        Map<Integer, List<CardViewDto>> ownedByType = new HashMap<>();
        for (CardSpec c : catalog.cards()) {
            long cnt = stacks.getOrDefault(c.itemId(), 0L);
            if (cnt > 0) {
                discovered.add(c.type());
                CardViewDto dto = toCardDto(p, st, c, holeByCardId, stacks);
                ownedCards.add(dto);
                ownedByType.computeIfAbsent(c.type(), k -> new ArrayList<>()).add(dto);
            }
        }
        ownedCards.sort(Comparator.comparingInt(CardViewDto::quality).reversed()
                .thenComparing(Comparator.comparingInt(CardViewDto::evoLevel).reversed())
                .thenComparing(Comparator.comparingInt(CardViewDto::star).reversed())
                .thenComparingInt(CardViewDto::type));

        List<Integer> seats = readIntList(st.getIdentifyJson(), 4);
        List<IdentifySeatDto> seatDtos = new ArrayList<>(4);
        for (int i = 0; i < 4; i++) {
            int pid = seats.get(i);
            PackSpec ps = pid > 0 ? catalog.pack(pid) : null;
            seatDtos.add(new IdentifySeatDto(
                    i + 1,
                    true,
                    ps != null ? ps.itemId() : 0,
                    ps != null ? ps.name() : "",
                    ps != null ? ps.quality() : 0,
                    ps != null
            ));
        }

        List<PackStockDto> packDtos = catalog.packs().stream()
                .map(ps -> new PackStockDto(
                        ps.itemId(),
                        ps.name(),
                        ps.quality(),
                        ps.icon(),
                        ps.description(),
                        stacks.getOrDefault(ps.itemId(), 0L),
                        packQuickBuyGems(ps.itemId())
                )).toList();

        // Tổng chỉ số đội hình đang ra trận để tính thuộc tính kế thừa cho từng bậc (UIDuelDiskAtt.lua:68-82)
        long teamHp = 0, teamAtk = 0, teamDef = 0, teamSpd = 0;
        if (teamBuilderProvider != null) {
            try {
                CombatTeamBuilderService tb = teamBuilderProvider.getIfAvailable();
                if (tb != null) {
                    CombatTeamBuilderService.TeamBuild teamBuild = tb.buildActiveFormationTeam(p);
                    List<CombatUnit> team = teamBuild != null ? teamBuild.units() : null;
                    if (team != null) {
                        for (CombatUnit u : team) {
                            teamHp += u.getMaxHp();
                            teamAtk += u.getEffectiveAtk();
                            teamDef += u.getEffectiveDef();
                            teamSpd += u.getEffectiveSpd();
                        }
                    }
                }
            } catch (Exception ignored) { }
        }

        List<GradeTierDto> gradeDtos = new ArrayList<>();
        for (GradeSpec g : catalog.grades()) {
            // Khớp UIDuelDiskAtt.lua:38-49: bậc hiện tại dùng chỉ số hiện tại, các bậc khác dùng tổng ở MaxLevel của bậc đó
            long[] gStats = (gr == g.grade())
                    ? stats
                    : sumDiskStats(catalog, g.maxLevel(), g.grade());
            double ratio = g.attRatio() / 10000.0;
            gradeDtos.add(new GradeTierDto(
                    g.grade(),
                    g.maxLevel(),
                    g.attRatio() / 100,
                    gStats[0], gStats[1], gStats[2], gStats[3],
                    Math.round(teamHp * ratio),
                    Math.round(teamAtk * ratio),
                    Math.round(teamDef * ratio),
                    Math.round(teamSpd * ratio),
                    gr >= g.grade(),
                    gr == g.grade()
            ));
        }

        List<HandbookFamilyDto> handbook = new ArrayList<>();
        for (var e : catalog.families().entrySet()) {
            List<CardSpec> fam = e.getValue();
            if (fam.isEmpty()) continue;
            CardSpec base = fam.get(0);
            CardSpec top = fam.get(fam.size() - 1);
            // Khớp UIMyHeroBag.lua:2342: Sổ Tay hiển thị bản 5★ (EvoLevel == 0) hoặc cấp cao nhất nếu không có
            CardSpec showcase = fam.stream()
                    .filter(c -> c.evoLevel() == 0)
                    .max(Comparator.comparingInt(CardSpec::star))
                    .orElse(top);
            List<CardViewDto> mine = ownedByType.getOrDefault(e.getKey(), List.of());
            long totalCnt = mine.stream().mapToLong(CardViewDto::ownedCount).sum();
            CardViewDto bestMine = mine.stream()
                    .max(Comparator.comparingInt(CardViewDto::evoLevel).thenComparingInt(CardViewDto::star))
                    .orElse(null);
            handbook.add(new HandbookFamilyDto(
                    e.getKey(),
                    base.quality(),
                    top.quality(),
                    base.name(),
                    base.icon(),
                    base.features(),
                    showcase.lore() != null && !showcase.lore().isBlank() ? showcase.lore() : "",
                    showcase.primarySkillName(),
                    showcase.skills().isEmpty() ? 1 : showcase.skills().get(0).level(),
                    showcase.primarySkillIcon(),
                    showcase.primarySkillDesc(),
                    discovered.contains(e.getKey()) || totalCnt > 0,
                    bestMine != null ? bestMine.id() : showcase.id(),
                    bestMine != null ? bestMine.star() : showcase.star(),
                    bestMine != null ? bestMine.evoLevel() : 0,
                    totalCnt
            ));
        }
        handbook.sort(Comparator.comparingInt(HandbookFamilyDto::maxQuality).reversed()
                .thenComparingInt(HandbookFamilyDto::type));

        boolean canLevelUp = lv < maxLvForGrade && lv < catalog.maxLevel();
        boolean canBreakthrough = !canLevelUp && gr < catalog.maxGrade();
        List<CostPair> actionRaw = canLevelUp
                ? (catalog.level(lv) != null ? catalog.level(lv).cost() : List.of())
                : (canBreakthrough && gs != null ? gs.cost() : List.of());

        int boughtToday = resolveRelicPackBoughtToday(st);
        return new OverviewDto(
                lv,
                maxLvForGrade,
                catalog.maxLevel(),
                gr,
                catalog.maxGrade(),
                inheritPct,
                combatPower,
                stats[0], stats[1], stats[2], stats[3],
                canLevelUp,
                canBreakthrough,
                toCostDtos(p, actionRaw, stacks),
                holeDtos,
                ownedCards,
                seatDtos,
                packDtos,
                gradeDtos,
                handbook,
                st.getAtemPityCount(),
                RELIC_PACK_GOLD_PRICE,
                boughtToday,
                RELIC_PACK_DAILY_LIMIT
        );
    }

    private int resolveRelicPackBoughtToday(OriginalDuelDiskState st) {
        String today = GameTime.today().toString();
        if (!today.equals(st.getRelicPackBuyDate())) {
            return 0;
        }
        return st.getRelicPackBoughtToday();
    }

    /** Hào quang cộng chỉ số đội hình từ Duel Disk gốc (TAB_DueldiskLevel + TAB_DueldiskGrade). */
    public DuelDiskService.DuelDiskFlatAura computeTeamAura(Long playerId) {
        OriginalDuelDiskState st = stateRepo.findByPlayerId(playerId).orElse(null);
        if (st == null) return null;
        long[] stats = sumDiskStats(catalog, st.getLevel(), st.getGrade());
        // Chia nhẹ theo tỉ lệ cân bằng giống hệ thống aura hiện có (5% chỉ số nền mỗi tướng + lực chiến)
        return new DuelDiskService.DuelDiskFlatAura(
                Math.round(stats[0] * 0.05),
                Math.round(stats[1] * 0.05),
                Math.round(stats[2] * 0.12),
                stats[3] > 0 ? Math.max(1, (int) Math.round(stats[3] * 0.08)) : 0,
                Math.round((stats[0] * 0.04 + stats[1] * 0.4 + stats[2] * 0.8 + stats[3] * 1.5))
        );
    }

    /** Cấp, tiến bậc và 4 ô bài để người khác xem (UIChatAdd:drawDueldisk). */
    public com.academy.arena.dto.OriginalPlayerViewDtos.DuelDiskDto publicView(Long playerId) {
        OriginalDuelDiskState st = stateRepo.findByPlayerId(playerId).orElse(null);
        List<Integer> slots = st == null ? List.of(0, 0, 0, 0) : readIntList(st.getSlotsJson(), 4);
        List<com.academy.arena.dto.OriginalPlayerViewDtos.DuelCardDto> cards = new ArrayList<>();
        for (int i = 0; i < 4; i++) {
            CardSpec c = slots.get(i) > 0 ? catalog.card(slots.get(i)) : null;
            cards.add(c == null ? null : new com.academy.arena.dto.OriginalPlayerViewDtos.DuelCardDto(
                    c.id(), c.name(), c.icon(), c.quality(), c.star(), c.evoLevel(),
                    c.primarySkillName(), c.primarySkillIcon(), c.primarySkillDesc()));
        }
        return new com.academy.arena.dto.OriginalPlayerViewDtos.DuelDiskDto(
                st == null ? 0 : st.getLevel(), st == null ? 0 : st.getGrade(), cards);
    }

    /** Dựng DuelDiskCombatSpec từ các thẻ TAB_DuelCard đã gắn vào 4 ô Hole 1..4 cho CombatEngineService. */
    public CombatEngineService.DuelDiskCombatSpec buildCombatSpec(PlayerProfile profile, List<CombatUnit> units) {
        if (profile == null) return null;
        OriginalDuelDiskState st = stateRepo.findByPlayerId(profile.getId()).orElse(null);
        if (st == null) return null;
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        GradeSpec gs = catalog.grade(st.getGrade());
        double ratio = (gs != null ? gs.attRatio() : 2000) / 10000.0;
        long[] base = sumDiskStats(catalog, st.getLevel(), st.getGrade());

        long sumTeamHp = 0, sumTeamAtk = 0, sumTeamSpd = 0;
        if (units != null) {
            for (CombatUnit u : units) {
                sumTeamHp += u.getMaxHp();
                sumTeamAtk += u.getEffectiveAtk();
                sumTeamSpd += u.getEffectiveSpd();
            }
        }
        long duelHp = base[0] + Math.round(sumTeamHp * ratio);
        long duelAtk = base[1] + Math.round(sumTeamAtk * ratio);
        long duelSpd = base[3] + Math.round(sumTeamSpd * ratio);

        List<CombatEngineService.DuelMonsterCombatSlot> combatSlots = new ArrayList<>();
        for (int i = 0; i < 4; i++) {
            HoleSpec hs = catalog.hole(i + 1);
            if (hs != null && st.getGrade() < hs.clearGrade()) continue;
            int cid = slots.get(i);
            if (cid <= 0) continue;
            CardSpec card = catalog.card(cid);
            if (card == null || rewards.stackCount(profile.getId(), card.itemId()) <= 0) continue;
            combatSlots.add(slotOf(card, i));
        }
        if (combatSlots.isEmpty()) return null;
        return new CombatEngineService.DuelDiskCombatSpec(st.getLevel(), st.getGrade(), duelHp, duelAtk, duelSpd, combatSlots);
    }

    /** Đĩa bài với các thẻ chế độ cho mượn (theo id vật phẩm); chỉ số đĩa là bình quân của các tướng ra trận (UIDuelKingdomChoose.Text_tips). */
    public CombatEngineService.DuelDiskCombatSpec loanedSpec(List<Integer> itemIds, List<CombatUnit> units) {
        if (itemIds.isEmpty() || units.isEmpty()) return null;
        List<CombatEngineService.DuelMonsterCombatSlot> slots = new ArrayList<>();
        for (int id : itemIds) {
            CardSpec card = catalog.cardByItemId(id);
            if (card != null) slots.add(slotOf(card, slots.size()));
        }
        return new CombatEngineService.DuelDiskCombatSpec(1, 1, units.stream().mapToLong(CombatUnit::getMaxHp).sum() / units.size(),
                units.stream().mapToLong(CombatUnit::getEffectiveAtk).sum() / units.size(), slots);
    }

    private static CombatEngineService.DuelMonsterCombatSlot slotOf(CardSpec card, int slot) {
        return new CombatEngineService.DuelMonsterCombatSlot(mapLegacyFallbackCode(card.type()), card.name(), card.primarySkillName(),
                qualityColorHex(card.quality()), Math.min(10, card.star() + card.evoLevel()), card.id(), card.type(), card.quality(), slot, card.primarySkillIcon());
    }

    private static DuelMonsterCode mapLegacyFallbackCode(int cardType) {
        return switch (cardType) {
            case 14, 24, 35 -> DuelMonsterCode.WINGED_KURIBOH;
            case 31 -> DuelMonsterCode.BLUE_EYES_DRAGON;
            case 32, 38 -> DuelMonsterCode.OBELISK_TITAN;
            case 33, 21, 22 -> DuelMonsterCode.DARK_MAGICIAN;
            case 36, 39 -> DuelMonsterCode.SLIFER_SKY;
            case 37, 40, 23 -> DuelMonsterCode.RA_PHOENIX;
            default -> DuelMonsterCode.RED_EYES_DRAGON;
        };
    }

    private static String qualityColorHex(int q) {
        return switch (q) {
            case 5 -> "#ff5252";
            case 4 -> "#ffb74d";
            case 3 -> "#c084fc";
            default -> "#60a5fa";
        };
    }

    // ==================== API OPERATIONS ====================

    @Transactional
    public OverviewDto overview() {
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        return buildOverview(p, st);
    }

    @Transactional
    public ActionResultDto levelUp(int times) {
        int safeTimes = Math.max(1, Math.min(10, times));
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        GradeSpec gs = catalog.grade(st.getGrade());
        int cap = gs != null ? gs.maxLevel() : catalog.maxLevel();
        if (st.getLevel() >= catalog.maxLevel()) {
            throw new IllegalStateException("Duel Disk đã đạt cấp tối đa (" + catalog.maxLevel() + ").");
        }
        if (st.getLevel() >= cap) {
            throw new IllegalStateException("Duel Disk đã chạm trần cấp bậc " + st.getGrade() + " (" + cap + "), hãy Tiến Bậc trước.");
        }
        int gained = 0;
        for (int i = 0; i < safeTimes; i++) {
            if (st.getLevel() >= cap || st.getLevel() >= catalog.maxLevel()) break;
            LevelSpec ls = catalog.level(st.getLevel());
            if (ls == null || ls.cost().isEmpty()) break;
            try {
                consumeCosts(p, ls.cost());
            } catch (IllegalStateException ex) {
                if (gained == 0) throw ex;
                break;
            }
            st.setLevel(st.getLevel() + 1);
            gained++;
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã tăng cấp Duel Disk lên Lv." + st.getLevel() + " (+" + gained + " cấp)!",
                List.of(), null, buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto breakthrough() {
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        if (st.getGrade() >= catalog.maxGrade()) {
            throw new IllegalStateException("Duel Disk đã đạt bậc tối đa (Bậc " + catalog.maxGrade() + ").");
        }
        GradeSpec gs = catalog.grade(st.getGrade());
        if (gs == null) throw new IllegalStateException("Thiếu cấu hình bậc Duel Disk.");
        if (st.getLevel() < gs.maxLevel()) {
            throw new IllegalStateException("Cần đạt Lv." + gs.maxLevel() + " mới có thể Tiến Bậc.");
        }
        consumeCosts(p, gs.cost());
        st.setGrade(st.getGrade() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        GradeSpec next = catalog.grade(st.getGrade());
        return new ActionResultDto(
                "Tiến Bậc thành công lên Bậc " + st.getGrade()
                        + (next != null ? " (Trần Lv." + next.maxLevel() + ", Kế thừa " + (next.attRatio() / 100) + "%)" : "") + "!",
                List.of(), null, buildOverview(p, st)
        );
    }

    @Transactional
    public ActionResultDto equipSlot(int holeIndex, int cardConfigId) {
        if (holeIndex < 1 || holeIndex > 4) {
            throw new IllegalArgumentException("Ô Duel Disk không hợp lệ: " + holeIndex + " (chỉ từ 1 đến 4).");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        HoleSpec hs = catalog.hole(holeIndex);
        if (hs != null && st.getGrade() < hs.clearGrade()) {
            throw new IllegalStateException("Ô thẻ " + holeIndex + " mở khóa ở Bậc " + hs.clearGrade() + ".");
        }
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        if (cardConfigId <= 0) {
            slots.set(holeIndex - 1, 0);
            st.setSlotsJson(writeJson(slots));
            stateRepo.save(st);
            return new ActionResultDto("Đã tháo thẻ ở ô " + holeIndex + ".", List.of(), null, buildOverview(p, st));
        }
        CardSpec card = catalog.card(cardConfigId);
        if (card == null) {
            throw new IllegalArgumentException("Không tìm thấy thẻ Quyết Đấu #" + cardConfigId);
        }
        if (rewards.stackCount(p.getId(), card.itemId()) <= 0) {
            throw new IllegalStateException("Bạn chưa sở hữu thẻ " + card.name() + ".");
        }
        // Không gắn 2 thẻ cùng Type trên 4 ô (nếu đã gắn Type đó ở ô khác thì hoán đổi/chuyển sang ô mới)
        for (int i = 0; i < 4; i++) {
            if (i == holeIndex - 1) continue;
            int otherId = slots.get(i);
            if (otherId > 0) {
                CardSpec other = catalog.card(otherId);
                if (other != null && other.type() == card.type()) {
                    slots.set(i, 0);
                }
            }
        }
        slots.set(holeIndex - 1, card.id());
        st.setSlotsJson(writeJson(slots));
        stateRepo.save(st);
        return new ActionResultDto("Đã gắn " + card.name() + " vào ô " + holeIndex + "!", List.of(), null, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto reorderSlots(List<Integer> order) {
        if (order == null || order.size() != 4) {
            throw new IllegalArgumentException("Thứ tự kỹ năng phải gồm đúng 4 vị trí [1..4].");
        }
        Set<Integer> uniq = new HashSet<>(order);
        if (uniq.size() != 4 || !uniq.containsAll(List.of(1, 2, 3, 4))) {
            throw new IllegalArgumentException("Thứ tự kỹ năng phải là hoán vị của [1, 2, 3, 4].");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        List<Integer> cur = readIntList(st.getSlotsJson(), 4);
        List<Integer> next = new ArrayList<>(4);
        for (int idx : order) {
            next.add(cur.get(idx - 1));
        }
        for (int i = 0; i < 4; i++) {
            if (next.get(i) > 0) {
                HoleSpec hs = catalog.hole(i + 1);
                if (hs != null && st.getGrade() < hs.clearGrade()) {
                    throw new IllegalStateException("Không thể đặt thẻ vào ô " + (i + 1)
                            + " khi chưa mở khóa (cần Duel Disk Bậc " + hs.clearGrade() + ").");
                }
            }
        }
        st.setSlotsJson(writeJson(next));
        stateRepo.save(st);
        return new ActionResultDto("Đã lưu thứ tự tung kỹ năng Duel Disk!", List.of(), null, buildOverview(p, st));
    }

    /** Cập nhật nguyên bộ 4 ô thẻ Duel Disk trong 1 giao dịch nguyên tử (dùng từ UIDuelCardSkill — tránh gọi 8 POST lẻ). */
    @Transactional
    public ActionResultDto setSlotsBatch(List<Integer> rawSlots) {
        if (rawSlots == null || rawSlots.size() != 4) {
            throw new IllegalArgumentException("Danh sách ô Duel Disk phải gồm đúng 4 vị trí.");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        Map<Integer, Long> stacks = rewards.stackMap(p.getId());
        List<Integer> next = new ArrayList<>(4);
        Set<Integer> usedTypes = new HashSet<>();
        for (int i = 0; i < 4; i++) {
            int cid = rawSlots.get(i) != null ? rawSlots.get(i) : 0;
            if (cid <= 0) {
                next.add(0);
                continue;
            }
            HoleSpec hs = catalog.hole(i + 1);
            if (hs != null && st.getGrade() < hs.clearGrade()) {
                throw new IllegalStateException("Ô thẻ " + (i + 1) + " mở khóa ở Bậc " + hs.clearGrade() + ".");
            }
            CardSpec card = catalog.card(cid);
            if (card == null) {
                throw new IllegalArgumentException("Không tìm thấy thẻ Quyết Đấu #" + cid);
            }
            if (stacks.getOrDefault(card.itemId(), 0L) <= 0) {
                throw new IllegalStateException("Bạn chưa sở hữu thẻ " + card.name() + ".");
            }
            if (!usedTypes.add(card.type())) {
                throw new IllegalStateException("Không thể khảm trùng thẻ " + card.name() + " ở 2 ô.");
            }
            next.add(card.id());
        }
        st.setSlotsJson(writeJson(next));
        stateRepo.save(st);
        return new ActionResultDto("Đã lưu thứ tự kỹ năng Duel Disk!", List.of(), null, buildOverview(p, st));
    }

    @Transactional
    public ActionResultDto identifyPack(int seatIndex, int packItemId) {
        if (seatIndex < 1 || seatIndex > 4) {
            throw new IllegalArgumentException("Ô Giám Định không hợp lệ: " + seatIndex);
        }
        PackSpec pack = catalog.pack(packItemId);
        if (pack == null) {
            throw new IllegalArgumentException("Gói thẻ không hợp lệ: " + packItemId);
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        long havePack = rewards.stackCount(p.getId(), packItemId);
        if (havePack > 0) {
            rewards.addStack(p.getId(), packItemId, -1);
        } else {
            long gemCost = packQuickBuyGems(packItemId);
            if (p.getGems() < gemCost) {
                throw new IllegalStateException("Không đủ " + pack.name() + " hoặc Kim Cương (" + gemCost + " KC).");
            }
            p.setGems(p.getGems() - gemCost);
        }

        CardSpec rolled = rollCardForPack(st, packItemId);
        List<GrantedItem> granted = rewards.grant(p, List.of(new ItemStack(rolled.itemId(), 1))).items();
        Set<Integer> disc = readIntSet(st.getDiscoveredTypesJson());
        disc.add(rolled.type());
        st.setDiscoveredTypesJson(writeJson(disc));

        playerRepo.save(p);
        stateRepo.save(st);
        OverviewDto ov = buildOverview(p, st);
        CardViewDto cardDto = toCardDto(p, st, rolled, Map.of());
        return new ActionResultDto(
                "Giám định " + pack.name() + " nhận được thẻ [" + rolled.name() + "]!",
                granted, cardDto, ov
        );
    }

    /**
     * Tung thẻ giám định chuẩn 100% TAB_DuelcardEntrust_1.lua + TAB_DuelcardEntrustGroup_1.lua:
     * - 3501 (Thẻ Di Tích): 8750/10000 Ưu Tú (87.5%) • 1250/10000 Sử Thi (12.5%) • 0% Truyền Thuyết.
     * - 3502 (Thẻ Vực Sâu): 6300/9700 Ưu Tú (64.9%) • 2850/9700 Sử Thi (29.4%) • 550/9700 Truyền Thuyết (5.7%).
     * - 3503 (Thẻ Atem Thất Truyền): 9722/10000 Sử Thi (97.22%) • 278/10000 Truyền Thuyết (2.78%) + Bảo hiểm FloorNum=10 (lần 10 chắc chắn ra Truyền Thuyết).
     */
    private CardSpec rollCardForPack(OriginalDuelDiskState st, int packItemId) {
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        int quality;
        if (packItemId == PACK_ATEM) {
            int nextCount = st.getAtemPityCount() + 1;
            if (nextCount >= 10 || rng.nextInt(10_000) < 278) {
                quality = 4;
                st.setAtemPityCount(0);
            } else {
                quality = 3;
                st.setAtemPityCount(nextCount);
            }
        } else if (packItemId == PACK_ABYSS) {
            int r = rng.nextInt(9_700);
            quality = r < 550 ? 4 : (r < 550 + 2_850 ? 3 : 2);
        } else {
            int r = rng.nextInt(10_000);
            quality = r < 1_250 ? 3 : 2;
        }
        List<CardSpec> pool = catalog.baseCardsByQuality(quality);
        if (pool.isEmpty()) pool = catalog.baseCardsByQuality(2);
        // Trọng số chuẩn TAB_DuelcardEntrustGroup_1.lua: Thần Ra (3710) & thẻ cực hiếm >3610 trọng số 50, các thẻ còn lại trọng số 100
        int totalWeight = 0;
        int[] weights = new int[pool.size()];
        for (int i = 0; i < pool.size(); i++) {
            int w = (quality == 4 && pool.get(i).id() >= 3710) ? 50 : 100;
            weights[i] = w;
            totalWeight += w;
        }
        int pick = rng.nextInt(Math.max(1, totalWeight));
        int acc = 0;
        for (int i = 0; i < pool.size(); i++) {
            acc += weights[i];
            if (pick < acc) return pool.get(i);
        }
        return pool.get(pool.size() - 1);
    }

    @Transactional
    public ActionResultDto starUpCard(int cardConfigId) {
        CardSpec cur = catalog.card(cardConfigId);
        if (cur == null) throw new IllegalArgumentException("Không tìm thấy thẻ #" + cardConfigId);
        CardSpec next = catalog.nextStarCard(cur);
        if (next == null || cur.starCost().isEmpty()) {
            throw new IllegalStateException("Thẻ " + cur.name() + " đã đạt sao tối đa (5★).");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        if (rewards.stackCount(p.getId(), cur.itemId()) <= 0) {
            throw new IllegalStateException("Bạn chưa sở hữu thẻ " + cur.name() + ".");
        }
        // Chi phí nâng sao gồm thẻ chính (1 bản thể) + nguyên liệu TAB_DuelCard.u_StarCost
        Map<Integer, Long> merged = new LinkedHashMap<>();
        merged.put(cur.itemId(), 1L);
        for (CostPair c : cur.starCost()) {
            merged.merge(c.itemId(), c.count(), Long::sum);
        }
        List<CostPair> totalCosts = merged.entrySet().stream().map(e -> new CostPair(e.getKey(), e.getValue())).toList();
        consumeCosts(p, totalCosts);

        List<GrantedItem> granted = rewards.grant(p, List.of(new ItemStack(next.itemId(), 1))).items();
        // Nếu thẻ cũ đang gắn trong ô Duel Disk thì tự động cập nhật sang thẻ mới vừa nâng sao
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        for (int i = 0; i < 4; i++) {
            if (slots.get(i) == cur.id()) {
                slots.set(i, next.id());
            }
        }
        st.setSlotsJson(writeJson(slots));
        transferLockIfNeeded(st, cur.id(), next.id());
        playerRepo.save(p);
        stateRepo.save(st);
        Map<Integer, Integer> holeByCardId = new HashMap<>();
        for (int i = 0; i < 4; i++) {
            if (slots.get(i) > 0) holeByCardId.put(slots.get(i), i + 1);
        }
        OverviewDto ov = buildOverview(p, st);
        return new ActionResultDto(
                "Nâng sao thành công " + next.name() + " lên " + next.star() + "★!",
                granted, toCardDto(p, st, next, holeByCardId), ov
        );
    }

    @Transactional
    public ActionResultDto evolveCard(int cardConfigId) {
        CardSpec cur = catalog.card(cardConfigId);
        if (cur == null) throw new IllegalArgumentException("Không tìm thấy thẻ #" + cardConfigId);
        CardSpec next = catalog.nextEvoCard(cur);
        if (next == null || cur.evoCost().isEmpty()) {
            throw new IllegalStateException("Thẻ " + cur.name() + " không thể tiến hóa thêm.");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        if (st.getLevel() < next.evoNeedLevel()) {
            throw new IllegalStateException("Cần Duel Disk đạt Lv." + next.evoNeedLevel() + " để tiến hóa thẻ này.");
        }
        if (rewards.stackCount(p.getId(), cur.itemId()) <= 0) {
            throw new IllegalStateException("Bạn chưa sở hữu thẻ " + cur.name() + ".");
        }
        Map<Integer, Long> merged = new LinkedHashMap<>();
        merged.put(cur.itemId(), 1L);
        for (CostPair c : cur.evoCost()) {
            merged.merge(c.itemId(), c.count(), Long::sum);
        }
        List<CostPair> totalCosts = merged.entrySet().stream().map(e -> new CostPair(e.getKey(), e.getValue())).toList();
        consumeCosts(p, totalCosts);

        List<GrantedItem> granted = rewards.grant(p, List.of(new ItemStack(next.itemId(), 1))).items();
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        for (int i = 0; i < 4; i++) {
            if (slots.get(i) == cur.id()) {
                slots.set(i, next.id());
            }
        }
        st.setSlotsJson(writeJson(slots));
        transferLockIfNeeded(st, cur.id(), next.id());
        playerRepo.save(p);
        stateRepo.save(st);
        Map<Integer, Integer> holeByCardId = new HashMap<>();
        for (int i = 0; i < 4; i++) {
            if (slots.get(i) > 0) holeByCardId.put(slots.get(i), i + 1);
        }
        OverviewDto ov = buildOverview(p, st);
        return new ActionResultDto(
                "Tiến hóa Kính Toái thành công " + next.name() + " (Bậc " + next.evoLevel() + ")!",
                granted, toCardDto(p, st, next, holeByCardId), ov
        );
    }

    /** CARD_LOCK: khóa / mở khóa thẻ Quyết Đấu để bảo vệ khỏi phân giải lẻ & phân tách hàng loạt. */
    @Transactional
    public ActionResultDto toggleLockCard(int cardConfigId) {
        CardSpec cur = catalog.card(cardConfigId);
        if (cur == null) throw new IllegalArgumentException("Không tìm thấy thẻ #" + cardConfigId);
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        if (rewards.stackCount(p.getId(), cur.itemId()) <= 0) {
            throw new IllegalStateException("Bạn chưa sở hữu thẻ " + cur.name() + ".");
        }
        Set<Integer> locked = readIntSet(st.getLockedCardsJson());
        boolean nowLocked;
        if (locked.contains(cur.id())) {
            locked.remove(cur.id());
            nowLocked = false;
        } else {
            locked.add(cur.id());
            nowLocked = true;
        }
        st.setLockedCardsJson(writeJson(new ArrayList<>(locked)));
        stateRepo.save(st);
        Map<Integer, Integer> holeByCardId = new HashMap<>();
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        for (int i = 0; i < 4; i++) {
            if (slots.get(i) > 0) holeByCardId.put(slots.get(i), i + 1);
        }
        return new ActionResultDto(
                nowLocked ? ("Đã khóa thẻ " + cur.name() + "!") : ("Đã mở khóa thẻ " + cur.name() + "!"),
                List.of(),
                toCardDto(p, st, cur, holeByCardId),
                buildOverview(p, st)
        );
    }

    /**
     * SHOP_SIMPLE_BUY (TAB_SimpleShop[3501] & UIDuelCardIdentify.lua:87, Luật 89 #6):
     * mua Thẻ Di Tích (3501) bằng Vàng (1.800.000 Vàng/gói, tối đa 12 gói/ngày, reset 0h I7).
     */
    @Transactional
    public ActionResultDto buyRelicPackWithGold(int count) {
        int qty = Math.max(1, Math.min(RELIC_PACK_DAILY_LIMIT, count));
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        String today = GameTime.today().toString();
        int bought = today.equals(st.getRelicPackBuyDate()) ? st.getRelicPackBoughtToday() : 0;
        int remaining = Math.max(0, RELIC_PACK_DAILY_LIMIT - bought);
        if (remaining <= 0) {
            throw new IllegalStateException("Hôm nay đã mua tối đa " + RELIC_PACK_DAILY_LIMIT + " gói Thẻ Di Tích.");
        }
        if (qty > remaining) {
            throw new IllegalStateException("Hôm nay chỉ còn có thể mua tối đa " + remaining + " gói Thẻ Di Tích.");
        }
        long totalGold = RELIC_PACK_GOLD_PRICE * qty;
        if (p.getGold() < totalGold) {
            throw new IllegalStateException("Không đủ Vàng (cần " + totalGold + ", hiện có " + p.getGold() + ").");
        }
        p.setGold(p.getGold() - totalGold);
        st.setRelicPackBuyDate(today);
        st.setRelicPackBoughtToday(bought + qty);
        List<GrantedItem> granted = rewards.grant(p, List.of(new ItemStack(PACK_RELIC, qty))).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new ActionResultDto(
                "Đã mua " + qty + "× Thẻ Di Tích bằng Vàng!",
                granted,
                null,
                buildOverview(p, st)
        );
    }

    private void transferLockIfNeeded(OriginalDuelDiskState st, int fromId, int toId) {
        Set<Integer> locked = readIntSet(st.getLockedCardsJson());
        if (locked.contains(fromId)) {
            locked.add(toId);
            st.setLockedCardsJson(writeJson(new ArrayList<>(locked)));
        }
    }

    @Transactional
    public ActionResultDto resolveCard(int cardConfigId, int count) {
        int safeCount = Math.max(1, Math.min(99, count));
        CardSpec cur = catalog.card(cardConfigId);
        if (cur == null) throw new IllegalArgumentException("Không tìm thấy thẻ #" + cardConfigId);
        if (cur.resolveReward().isEmpty()) {
            throw new IllegalStateException("Thẻ này không thể phân giải.");
        }
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        Set<Integer> lockedIds = readIntSet(st.getLockedCardsJson());
        if (lockedIds.contains(cur.id())) {
            throw new IllegalStateException("Thẻ " + cur.name() + " đang bị khóa — hãy mở khóa trước khi phân giải.");
        }
        long owned = rewards.stackCount(p.getId(), cur.itemId());
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        boolean equipped = slots.contains(cur.id());
        long maxAllowed = equipped ? Math.max(0, owned - 1) : owned;
        if (safeCount > maxAllowed) {
            throw new IllegalStateException(equipped
                    ? "Thẻ đang được gắn trên Duel Disk — hãy tháo ra trước khi phân giải bản thể cuối cùng."
                    : "Không đủ thẻ để phân giải.");
        }
        rewards.addStack(p.getId(), cur.itemId(), -safeCount);
        List<ItemStack> grantList = cur.resolveReward().stream()
                .map(c -> new ItemStack(c.itemId(), c.count() * safeCount))
                .toList();
        List<GrantedItem> granted = rewards.grant(p, grantList).items();
        playerRepo.save(p);
        return new ActionResultDto(
                "Đã phân giải " + safeCount + "× " + cur.name() + "!",
                granted, null, buildOverview(p, st)
        );
    }

    /** Phân tách nhanh toàn bộ thẻ dư theo phẩm chất chọn (UIBagSellDuelCard.lua:21-57 — giữ nguyên bản thể đang gắn trên Duel Disk). */
    @Transactional
    public ActionResultDto resolveCardsBulk(List<Integer> qualities) {
        if (qualities == null || qualities.isEmpty()) {
            throw new IllegalArgumentException("Vui lòng chọn ít nhất 1 phẩm chất thẻ để phân tách.");
        }
        Set<Integer> allowedQualities = new HashSet<>(qualities);
        PlayerProfile p = lockedPlayer();
        OriginalDuelDiskState st = ensureState(p);
        List<Integer> slots = readIntList(st.getSlotsJson(), 4);
        Set<Integer> equippedIds = new HashSet<>();
        for (int sid : slots) {
            if (sid > 0) equippedIds.add(sid);
        }

        Set<Integer> lockedIds = readIntSet(st.getLockedCardsJson());
        long totalResolved = 0L;
        Map<Integer, Long> rewardTotals = new LinkedHashMap<>();
        for (CardSpec c : catalog.cards()) {
            if (!allowedQualities.contains(c.quality()) || c.resolveReward().isEmpty()) continue;
            if (lockedIds.contains(c.id())) continue;
            long owned = rewards.stackCount(p.getId(), c.itemId());
            if (owned <= 0) continue;
            long resolvable = equippedIds.contains(c.id()) ? Math.max(0L, owned - 1L) : owned;
            if (resolvable <= 0) continue;
            rewards.addStack(p.getId(), c.itemId(), -resolvable);
            totalResolved += resolvable;
            for (CostPair cp : c.resolveReward()) {
                rewardTotals.merge(cp.itemId(), cp.count() * resolvable, Long::sum);
            }
        }
        if (totalResolved <= 0) {
            throw new IllegalStateException("Không có thẻ dư nào thuộc phẩm chất đã chọn để phân tách.");
        }
        List<ItemStack> grantList = rewardTotals.entrySet().stream()
                .map(e -> new ItemStack(e.getKey(), e.getValue()))
                .toList();
        List<GrantedItem> granted = rewards.grant(p, grantList).items();
        playerRepo.save(p);
        return new ActionResultDto(
                "Đã phân tách nhanh " + totalResolved + " Thẻ Quyết Đấu!",
                granted, null, buildOverview(p, st)
        );
    }
}
