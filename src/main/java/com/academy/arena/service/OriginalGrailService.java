package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalC10Catalog;
import com.academy.arena.domain.catalog.OriginalGrailCatalog;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.Box;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.Goods;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.Level;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.LotteryType;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.Prize;
import com.academy.arena.domain.catalog.OriginalGrailCatalog.Stage;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalGrailState;
import com.academy.arena.domain.entity.OriginalTreasureDrawLog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ConditionDto;
import com.academy.arena.dto.OriginalGrailDtos.DrawBoxDto;
import com.academy.arena.dto.OriginalGrailDtos.DrawCostDto;
import com.academy.arena.dto.OriginalGrailDtos.DrawLogDto;
import com.academy.arena.dto.OriginalGrailDtos.DrawResultDto;
import com.academy.arena.dto.OriginalGrailDtos.FeteDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.OriginalGrailDtos.LevelDto;
import com.academy.arena.dto.OriginalGrailDtos.ShopBuyDto;
import com.academy.arena.dto.OriginalGrailDtos.ShopDto;
import com.academy.arena.dto.OriginalGrailDtos.ShopGoodsDto;
import com.academy.arena.dto.OriginalGrailDtos.StageDto;
import com.academy.arena.dto.OriginalGrailDtos.StarBoxDto;
import com.academy.arena.dto.OriginalGrailDtos.WarAwardDto;
import com.academy.arena.dto.OriginalGrailDtos.WarBattleDto;
import com.academy.arena.dto.OriginalGrailDtos.WarDto;
import com.academy.arena.repository.OriginalGrailStateRepository;
import com.academy.arena.repository.OriginalTreasureDrawLogRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.temporal.IsoFields;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.TreeMap;

/**
 * Ba nguồn Bảo Khí của bản gốc (TAB_Describe 2619): Trận Chiến Chén Thánh (UIWar*), Kho Báu Đế Vương (UITreasureFete)
 * và Cửa Hàng Bảo Khí (UITreasureShop). Phần server gốc không có trong APK ghi ở QUY ƯỚC Q44.
 */
@Service
public class OriginalGrailService {

    /** TAB_Adventure[9] / TAB_SecretTreasure[1]: Lv.110, hoặc Lv.105 khi cấp thế giới đạt 110. */
    static final int OPEN_LEVEL = 110;
    static final int OPEN_LEVEL_2 = 105;
    static final int OPEN_WORLD_LEVEL = 110;
    private static final String OPEN_TEXT = "Lv105 và cấp Thế Giới đạt Lv110 hoặc Lv110 sẽ mở";
    private static final int SHARD = 1058;

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalGrailStateRepository stateRepo;
    private final OriginalTreasureDrawLogRepository logRepo;
    private final OriginalGrailCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalC10Catalog treasures;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final OriginalMonsterBattleService battles;
    private final OriginalPveService pve;
    private final OriginalStrongerService stronger;
    private final ObjectMapper mapper;

    public OriginalGrailService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo,
                                OriginalGrailStateRepository stateRepo, OriginalTreasureDrawLogRepository logRepo,
                                OriginalGrailCatalog catalog, OriginalItemCatalog items, OriginalC10Catalog treasures,
                                OriginalDropService drops, OriginalRewardService rewards, OriginalMonsterBattleService battles,
                                OriginalPveService pve, OriginalStrongerService stronger, ObjectMapper mapper) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.logRepo = logRepo;
        this.catalog = catalog;
        this.items = items;
        this.treasures = treasures;
        this.drops = drops;
        this.rewards = rewards;
        this.battles = battles;
        this.pve = pve;
        this.stronger = stronger;
        this.mapper = mapper;
    }

    // ------------------------------------------------------------------ dùng chung

    private OriginalGrailState stateOf(Long playerId) {
        OriginalGrailState st = stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalGrailState s = new OriginalGrailState();
            s.setPlayerId(playerId);
            return s;
        });
        LocalDate today = GameTime.today();
        if (!today.equals(st.getResetDate())) {
            st.setResetDate(today);
            st.setFightCount(catalog.freeCount());
            st.setFightBought(0);
            st.setDrawFreeUsed(0);
            st.setDrawGemUsed(0);
        }
        return st;
    }

    private boolean isOpen(PlayerProfile p) {
        return p.getPlayerLevel() >= OPEN_LEVEL
                || (p.getPlayerLevel() >= OPEN_LEVEL_2 && stronger.getWorldLevel().worldLevel() >= OPEN_WORLD_LEVEL);
    }

    private void requireOpen(PlayerProfile p) {
        if (!isOpen(p)) throw new IllegalStateException(OPEN_TEXT);
    }

    private <T> T read(String json, TypeReference<T> type) {
        try {
            return mapper.readValue(json, type);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Dữ liệu Chén Thánh hỏng", e);
        }
    }

    private String write(Object o) {
        try {
            return mapper.writeValueAsString(o);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }

    private ItemDto item(int id, long count) {
        var it = items.get(id);
        return new ItemDto(id, itemName(id), it == null ? 1 : it.quality(), it == null ? id : it.icon(), count);
    }

    /** g_setBaoWuName: Bảo Khí hiện kèm phẩm. */
    private String itemName(int id) {
        OriginalC10Catalog.TreasureDef t = treasures.getTreasure(id);
        return t == null ? items.name(id) : "[" + t.gradeName() + "] " + t.name();
    }

    private List<ItemDto> preview(int dropId) {
        return drops.preview(dropId).stream().map(s -> item(s.itemId(), s.count())).toList();
    }

    private void payGems(PlayerProfile p, long cost) {
        if (p.getGems() < cost) throw new IllegalStateException("Kim Cương không đủ (cần " + cost + ").");
        p.setGems(p.getGems() - cost);
    }

    private static List<ItemStack> stacks(List<int[]> pairs) {
        return pairs.stream().map(a -> new ItemStack(a[0], a[1])).toList();
    }

    // ------------------------------------------------------------------ Trận Chiến Chén Thánh

    private Map<Integer, Set<Integer>> starsOf(OriginalGrailState st) {
        return read(st.getStarsJson(), new TypeReference<TreeMap<Integer, Set<Integer>>>() { });
    }

    private Map<Integer, Integer> boxesOf(OriginalGrailState st) {
        return read(st.getBoxesJson(), new TypeReference<TreeMap<Integer, Integer>>() { });
    }

    private static int total(Map<Integer, Set<Integer>> stars) {
        return stars.values().stream().mapToInt(Set::size).sum();
    }

    private boolean stageCleared(int stage, Map<Integer, Set<Integer>> stars) {
        return catalog.levels(stage).stream().allMatch(l -> stars.containsKey(l.id()));
    }

    /** Luật 72: vượt hết ải chương trước và đủ tổng sao. */
    private boolean stageUnlocked(Stage s, Map<Integer, Set<Integer>> stars) {
        return (s.id() == 1 || stageCleared(s.id() - 1, stars)) && total(stars) >= s.progress();
    }

    private int stageStars(int stage, Map<Integer, Set<Integer>> stars) {
        return catalog.levels(stage).stream().mapToInt(l -> stars.getOrDefault(l.id(), Set.of()).size()).sum();
    }

    @Transactional
    public WarDto war() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return warDto(p, stateOf(p.getId()));
    }

    private WarDto warDto(PlayerProfile p, OriginalGrailState st) {
        Map<Integer, Set<Integer>> stars = starsOf(st);
        Map<Integer, Integer> boxes = boxesOf(st);
        List<StageDto> out = new ArrayList<>();
        for (Stage s : catalog.allStages()) {
            boolean unlocked = stageUnlocked(s, stars);
            if (!unlocked && !s.show()) {
                // các chương sau chương Show = 1 chỉ hiện khi đã mở; thêm đúng một chương kế tiếp để biết điều kiện
                if (stageUnlocked(catalog.stage(s.id() - 1), stars)) out.add(stageDto(s, false, stars, boxes));
                break;
            }
            out.add(stageDto(s, unlocked, stars, boxes));
        }
        int buyLeft = Math.max(0, catalog.buyCount() - st.getFightBought());
        return new WarDto(isOpen(p), OPEN_TEXT, st.getFightCount(), catalog.freeCount(), buyLeft,
                buyLeft > 0 ? catalog.buyPrice(st.getFightBought()) : 0, total(stars), out);
    }

    private StageDto stageDto(Stage s, boolean unlocked, Map<Integer, Set<Integer>> stars, Map<Integer, Integer> boxes) {
        int have = stageStars(s.id(), stars);
        int mask = boxes.getOrDefault(s.id(), 0);
        List<StarBoxDto> bx = new ArrayList<>();
        for (int i = 0; i < s.starReward().size(); i++) {
            int[] r = s.starReward().get(i);
            boolean claimed = (mask & 1 << i) != 0;
            bx.add(new StarBoxDto(i + 1, r[0], claimed, !claimed && have >= r[0], preview(r[1])));
        }
        List<LevelDto> lv = new ArrayList<>();
        boolean previous = true;
        for (Level l : unlocked ? catalog.levels(s.id()) : List.<Level>of()) {
            Set<Integer> done = stars.get(l.id());
            lv.add(new LevelDto(l.level(), l.name(), l.boss(), l.picture(), l.recommend(), done != null, previous,
                    done == null ? 0 : done.size(), conditions(l, done == null ? Set.of() : done),
                    preview(l.firstDrop()), preview(l.resDrop())));
            previous = done != null;
        }
        return new StageDto(s.id(), s.name(), s.progress(), s.banner(), s.background(), unlocked,
                s.id() == 1 || stageCleared(s.id() - 1, stars), have,
                catalog.levels(s.id()).stream().mapToInt(l -> l.starTasks().size()).sum(), bx, lv);
    }

    private List<ConditionDto> conditions(Level l, Set<Integer> done) {
        return l.starTasks().stream().map(t -> new ConditionDto(pve.starTaskText(t), done.contains(t))).toList();
    }

    private Level requireLevel(int stage, int level, Map<Integer, Set<Integer>> stars) {
        Stage s = catalog.stage(stage);
        Level l = catalog.level(stage, level);
        if (s == null || l == null) throw new IllegalArgumentException("Không có ải " + stage + "-" + level + ".");
        if (!stageUnlocked(s, stars)) {
            throw new IllegalStateException("Mở khóa khi vượt toàn bộ ải chương trước và tổng cấp sao đạt " + s.progress());
        }
        if (level > 1 && !stars.containsKey(catalog.level(stage, level - 1).id())) throw new IllegalStateException("Cần vượt ải trước.");
        return l;
    }

    /** TREASURE_CHALLENGE: thắng mới trừ lượt; ải Boss đánh lần lượt 2 đội, mục tiêu sao phải đạt ở mọi trận. */
    @Transactional
    public WarBattleDto challenge(int stage, int level) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        Map<Integer, Set<Integer>> stars = starsOf(st);
        Level l = requireLevel(stage, level, stars);
        Set<Integer> done = stars.get(l.id());
        if (done != null && done.size() >= l.starTasks().size()) throw new IllegalStateException("Đã vượt ải hoàn mỹ");
        if (st.getFightCount() <= 0) throw new IllegalStateException("Lượt khiêu chiến không đủ");

        long seed = System.nanoTime() ^ ((long) l.id() << 24);
        List<BattleReportDto> reports = new ArrayList<>();
        Set<Integer> met = new LinkedHashSet<>(l.starTasks());
        boolean victory = true;
        for (int i = 0; i < l.waves().size() && victory; i++) {
            String title = "Chén Thánh " + (l.waves().size() > 1 ? stage + "-" + level + " (đội " + (i + 1) + "/" + l.waves().size() + ")" : "• " + l.name());
            BattleReportDto sim = battles.fight(p, l.waves().get(i), catalog::monster, catalog::skill, l.id(),
                    "W" + stage + "-" + level, title, l.fightGround(), l.boss(), seed + i);
            reports.add(sim);
            victory = sim.victory();
            met.removeIf(t -> !pve.starTaskMet(t, sim, p));
        }
        List<GrantedItem> award = List.of();
        boolean first = victory && done == null;
        if (victory) {
            st.setFightCount(st.getFightCount() - 1);
            Set<Integer> all = new LinkedHashSet<>(done == null ? Set.of() : done);
            all.addAll(met);
            stars.put(l.id(), all);
            st.setStarsJson(write(stars));
            award = rewards.grant(p, drops.roll(first ? l.firstDrop() : l.resDrop(), new Random(seed))).items();
            playerRepo.save(p);
        }
        stateRepo.save(st);
        return new WarBattleDto(victory, stage, level, first, conditions(l, victory ? met : Set.of()), reports, award, warDto(p, st));
    }

    /** TREASURE_AUTO: càn quét ải đã đủ 3 sao. */
    @Transactional
    public WarAwardDto sweep(int stage, int level) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        Map<Integer, Set<Integer>> stars = starsOf(st);
        Level l = requireLevel(stage, level, stars);
        if (stars.getOrDefault(l.id(), Set.of()).size() < l.starTasks().size()) {
            throw new IllegalStateException("Cần hoàn thành mục tiêu 3 sao để càn quét.");
        }
        if (st.getFightCount() <= 0) throw new IllegalStateException("Lượt khiêu chiến không đủ");
        st.setFightCount(st.getFightCount() - 1);
        List<GrantedItem> award = rewards.grant(p, drops.roll(l.resDrop(), new Random())).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new WarAwardDto(award, warDto(p, st));
    }

    /** TREASURE_BUY: mua 1 lượt. */
    @Transactional
    public WarDto buyCount() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        if (st.getFightCount() >= catalog.freeCount()) throw new IllegalStateException("Lượt khiêu chiến hiện tại đã đầy");
        if (st.getFightBought() >= catalog.buyCount()) throw new IllegalStateException("Lượt mua không đủ");
        payGems(p, catalog.buyPrice(st.getFightBought()));
        st.setFightBought(st.getFightBought() + 1);
        st.setFightCount(st.getFightCount() + 1);
        playerRepo.save(p);
        stateRepo.save(st);
        return warDto(p, st);
    }

    /** TREASURE_GETBOXREWARD: rương sao của chương. */
    @Transactional
    public WarAwardDto claimStarBox(int stage, int pos) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        Stage s = catalog.stage(stage);
        if (s == null || pos < 1 || pos > s.starReward().size()) throw new IllegalArgumentException("Không có rương sao này.");
        Map<Integer, Integer> boxes = boxesOf(st);
        int mask = boxes.getOrDefault(stage, 0);
        int[] r = s.starReward().get(pos - 1);
        if ((mask & 1 << pos - 1) != 0) throw new IllegalStateException("Đã nhận thưởng này.");
        int have = stageStars(stage, starsOf(st));
        if (have < r[0]) throw new IllegalStateException("Đạt " + r[0] + " mục tiêu cấp sao (" + have + "/" + r[0] + ")");
        boxes.put(stage, mask | 1 << pos - 1);
        st.setBoxesJson(write(boxes));
        List<GrantedItem> award = rewards.grant(p, drops.roll(r[1], new Random())).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new WarAwardDto(award, warDto(p, st));
    }

    /** Tổng sao của một bản ghi, dùng cho BXH (UIWarRank). */
    public int totalStars(OriginalGrailState st) {
        return st == null ? 0 : total(starsOf(st));
    }

    // ------------------------------------------------------------------ Kho Báu Đế Vương

    @Transactional
    public FeteDto fete() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return feteDto(p, stateOf(p.getId()));
    }

    private boolean payWithKeys(PlayerProfile p, LotteryType t) {
        return rewards.stackCount(p.getId(), t.item()[0]) >= t.item()[1];
    }

    private DrawCostDto drawCost(PlayerProfile p, LotteryType t) {
        boolean keys = payWithKeys(p, t);
        int[] c = keys ? t.item() : t.cost();
        ItemDto it = item(c[0], c[1]);
        return new DrawCostDto(it.itemId(), it.icon(), it.name(), it.count(), !keys);
    }

    private FeteDto feteDto(PlayerProfile p, OriginalGrailState st) {
        LotteryType one = catalog.lotteryType(1);
        List<DrawBoxDto> boxes = new ArrayList<>();
        for (int i = 0; i < catalog.boxes().size(); i++) {
            Box b = catalog.boxes().get(i);
            boolean claimed = (st.getDrawBoxMask() & 1 << i) != 0;
            boxes.add(new DrawBoxDto(i + 1, b.num(), claimed, !claimed && st.getDrawTotal() >= b.num(),
                    b.reward().stream().map(a -> item(a[0], a[1])).toList()));
        }
        double all = catalog.prizeGroup(1).stream().mapToInt(Prize::weight).sum();
        List<Integer> rates = new ArrayList<>();
        for (int show = 1; show <= 6; show++) {
            int s = show;
            rates.add((int) Math.floor(catalog.prizeGroup(1).stream().filter(x -> x.show() == s).mapToInt(Prize::weight).sum() / all * 100 + 0.5));
        }
        return new FeteDto(isOpen(p), OPEN_TEXT, st.getDrawTotal(), catalog.purpleMust() - st.getDrawLucky(),
                st.getDrawFreeUsed() < one.free(), rewards.stackCount(p.getId(), one.item()[0]), p.getGems(),
                st.getDrawGemUsed(), catalog.gemDailyLimit(), drawCost(p, one), drawCost(p, catalog.lotteryType(10)), boxes,
                catalog.showItems().stream().map(i -> item(i, 1)).toList(), rates,
                logs(logRepo.findByPlayerIdOrderByIdDesc(p.getId())),
                logs(logRepo.findByValuableTrueOrderByIdDesc(Limit.of(catalog.serverLog()))));
    }

    private List<DrawLogDto> logs(List<OriginalTreasureDrawLog> rows) {
        return rows.stream().filter(r -> catalog.prize(r.getRewardId()) != null).map(r -> {
            Prize z = catalog.prize(r.getRewardId());
            ItemDto it = item(z.itemId(), z.num());
            return new DrawLogDto(r.getPlayerName(), it.name(), it.quality(), it.count());
        }).toList();
    }

    /** TREASURE_LUCKDRAW: miễn phí 1 lượt/ngày, sau đó ưu tiên Chìa Khóa Bảo Khố rồi tới Kim Cương (tối đa 20 lượt/ngày). */
    @Transactional
    public DrawResultDto draw(int count) {
        LotteryType t = catalog.lotteryType(count);
        if (t == null) throw new IllegalArgumentException("Chỉ có thám hiểm 1 lần hoặc 10 lần.");
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        if (st.getDrawFreeUsed() < t.free()) {
            st.setDrawFreeUsed(st.getDrawFreeUsed() + 1);
        } else if (payWithKeys(p, t)) {
            rewards.addStack(p.getId(), t.item()[0], -t.item()[1]);
        } else {
            int left = catalog.gemDailyLimit() - st.getDrawGemUsed();
            if (left <= 0) throw new IllegalStateException("Thám hiểm Kim Cương hôm nay đã đạt giới hạn");
            if (left < count) throw new IllegalStateException("Dùng Kim Cương có 10 lần vượt giới hạn hôm nay, hãy chọn thám hiểm 1 lần");
            payGems(p, t.cost()[1]);
            st.setDrawGemUsed(st.getDrawGemUsed() + count);
        }

        Random rng = new Random();
        List<GrantedItem> award = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            Prize z = drawOne(st, rng);
            award.addAll(rewards.grant(p, List.of(new ItemStack(z.itemId(), z.num()))).items());
            logRepo.save(new OriginalTreasureDrawLog(p.getId(), p.getUsername(), z.id(), z.valuable()));
        }
        List<OriginalTreasureDrawLog> mine = logRepo.findByPlayerIdOrderByIdDesc(p.getId());
        if (mine.size() > catalog.personalLog()) logRepo.deleteAll(mine.subList(catalog.personalLog(), mine.size()));
        rewards.grant(p, List.of(new ItemStack(t.ret()[0], t.ret()[1])));
        st.setDrawTotal(st.getDrawTotal() + count);
        playerRepo.save(p);
        stateRepo.save(st);
        return new DrawResultDto(count, award, t.ret()[1], feteDto(p, st));
    }

    /** Bảo hiểm: lượt thứ 15 không có Ưu Tú trở lên rút nhóm 2, lượt thứ 25 không có Hoàn Mỹ rút nhóm 3. */
    Prize drawOne(OriginalGrailState st, Random rng) {
        st.setDrawLucky(st.getDrawLucky() + 1);
        st.setDrawOrange(st.getDrawOrange() + 1);
        List<Prize> pool = catalog.prizeGroup(st.getDrawOrange() >= catalog.orangeMust() ? 3
                : st.getDrawLucky() >= catalog.purpleMust() ? 2 : 1);
        int roll = rng.nextInt(pool.stream().mapToInt(Prize::weight).sum());
        Prize hit = pool.get(pool.size() - 1);
        for (Prize z : pool) {
            roll -= z.weight();
            if (roll < 0) {
                hit = z;
                break;
            }
        }
        if (hit.type() >= 2) st.setDrawLucky(0);
        if (hit.type() >= 3) st.setDrawOrange(0);
        return hit;
    }

    /** TREASURE_LUCKDRAW_BOX: nhận đủ 4 rương thì trừ mốc lớn nhất và bắt đầu vòng mới (TreasureCache.lua). */
    @Transactional
    public DrawResultDto claimDrawBox(int pos) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        if (pos < 1 || pos > catalog.boxes().size()) throw new IllegalArgumentException("Không có rương này.");
        Box b = catalog.boxes().get(pos - 1);
        if ((st.getDrawBoxMask() & 1 << pos - 1) != 0) throw new IllegalStateException("Đã nhận thưởng này.");
        if (st.getDrawTotal() < b.num()) throw new IllegalStateException("Cần tích lũy " + b.num() + " lượt thám hiểm.");
        st.setDrawBoxMask(st.getDrawBoxMask() | 1 << pos - 1);
        if (st.getDrawBoxMask() == (1 << catalog.boxes().size()) - 1) {
            st.setDrawBoxMask(0);
            st.setDrawTotal(st.getDrawTotal() - catalog.boxes().get(catalog.boxes().size() - 1).num());
        }
        List<GrantedItem> award = rewards.grant(p, stacks(b.reward())).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new DrawResultDto(0, award, 0, feteDto(p, st));
    }

    // ------------------------------------------------------------------ Cửa Hàng Bảo Khí

    @Transactional
    public ShopDto shop(int suit) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return shopDto(p, stateOf(p.getId()), suit);
    }

    /** LimitType 1 ngày, 2 tuần, 3 tháng (UITreasureShop.lua: limits). */
    private static String period(int limitType) {
        LocalDate d = GameTime.today();
        return switch (limitType) {
            case 1 -> d.toString();
            case 2 -> d.get(IsoFields.WEEK_BASED_YEAR) + "W" + d.get(IsoFields.WEEK_OF_WEEK_BASED_YEAR);
            case 3 -> d.getYear() + "-" + d.getMonthValue();
            default -> "";
        };
    }

    private static int bought(Map<Integer, List<String>> all, Goods g) {
        List<String> v = all.get(g.id());
        return v != null && v.get(1).equals(period(g.limitType())) ? Integer.parseInt(v.get(0)) : 0;
    }

    private ShopDto shopDto(PlayerProfile p, OriginalGrailState st, int suit) {
        var set = treasures.getTreasureSets().stream().filter(s -> s.setType() == suit).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Không có Cửa Hàng Bảo Khí " + suit + "."));
        Map<Integer, List<String>> all = read(st.getShopJson(), new TypeReference<TreeMap<Integer, List<String>>>() { });
        List<ShopGoodsDto> goods = catalog.goodsOfSuit(suit).stream().map(g -> new ShopGoodsDto(g.id(),
                item(g.drop() > 0 ? g.showId() : g.itemId(), Math.max(1, g.num())), g.drop() > 0, g.price(), g.limitType(),
                g.buyLimit(), bought(all, g))).toList();
        return new ShopDto(suit, set.name(), rewards.stackCount(p.getId(), SHARD), goods);
    }

    @Transactional
    public ShopBuyDto buyGoods(int goodsId, int count) {
        if (count < 1 || count > 99) throw new IllegalArgumentException("Số lượng mua hợp lệ từ 1 đến 99.");
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        requireOpen(p);
        OriginalGrailState st = stateOf(p.getId());
        Goods g = catalog.goods(goodsId);
        if (g == null) throw new IllegalArgumentException("Không có mặt hàng này.");
        Map<Integer, List<String>> all = read(st.getShopJson(), new TypeReference<TreeMap<Integer, List<String>>>() { });
        int had = bought(all, g);
        if (g.buyLimit() > 0 && had + count > g.buyLimit()) throw new IllegalStateException("Bán hết");
        long cost = g.price() * count;
        if (rewards.stackCount(p.getId(), g.priceItemId()) < cost) {
            throw new IllegalStateException(items.name(g.priceItemId()) + " không đủ (cần " + cost + ").");
        }
        rewards.addStack(p.getId(), g.priceItemId(), -cost);
        List<ItemStack> loot = g.drop() > 0 ? drops.roll(g.drop(), count, new Random())
                : List.of(new ItemStack(g.itemId(), (long) g.num() * count));
        List<GrantedItem> award = rewards.grant(p, loot).items();
        if (g.buyLimit() > 0) {
            all.put(g.id(), List.of(String.valueOf(had + count), period(g.limitType())));
            st.setShopJson(write(all));
        }
        playerRepo.save(p);
        stateRepo.save(st);
        return new ShopBuyDto(award, shopDto(p, st, g.suit()));
    }
}
