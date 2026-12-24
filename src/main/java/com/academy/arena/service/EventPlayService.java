package com.academy.arena.service;

import com.academy.arena.domain.catalog.EventGoalCatalog;
import com.academy.arena.domain.catalog.EventPlayCatalog;
import com.academy.arena.domain.catalog.EventPlayCatalog.Cards;
import com.academy.arena.domain.catalog.EventPlayCatalog.Cell;
import com.academy.arena.domain.catalog.EventPlayCatalog.Egg;
import com.academy.arena.domain.catalog.EventPlayCatalog.Goods;
import com.academy.arena.domain.catalog.EventPlayCatalog.HeroChange;
import com.academy.arena.domain.catalog.EventPlayCatalog.HeroValue;
import com.academy.arena.domain.catalog.EventPlayCatalog.Times;
import com.academy.arena.domain.catalog.EventPlayCatalog.Turntable;
import com.academy.arena.domain.catalog.EventPlayCatalog.Wish;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.repository.OriginalHeroExpansionStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.TreeMap;
import java.util.stream.IntStream;

/**
 * Năm sự kiện quay thưởng: Xem Bói Vận Mệnh (1067), Luân Hồi Thứ Nguyên (1066), Lật Thẻ Tiếp Ứng (1030), Lật Trứng (6004), Cầu Nguyện (1040).
 * Luật và xác suất theo client gốc; giá, giới hạn và quà theo quy ước Q75.
 */
@Service
public class EventPlayService {

    static final String SHOP = "EVENT_SHOP";
    static final String TURNTABLE = "EVENT_TURNTABLE";
    static final String CARDS = "EVENT_CARDS";
    static final String EGG = "EVENT_EGG";
    static final String WISH = "EVENT_WISH";
    private static final int DIAMOND = 8002;
    private static final int BOARD = 9;
    private static final int EGG_SKINS = 18;
    private static final int CARD_ICONS = 10;
    /** Tám hàng của bàn 3×3, đúng thứ tự groups trong UIActivitySupportCard. */
    private static final int[][] LINES = {{0, 1, 2}, {3, 4, 5}, {6, 7, 8}, {0, 3, 6}, {1, 4, 7}, {2, 5, 8}, {0, 4, 8}, {2, 4, 6}};
    private static final long DROP_THREE = 2030L;
    private static final long DROP_FOUR = 2040L;
    private static final long DROP_FIVE = 2053L;
    private static final int RATE = 10_000;

    public static class ShopRun {
        public long day;
        public Map<Integer, Integer> bought = new HashMap<>();
    }

    public static class TurntableRun {
        public int score;
        /** Ô con trỏ đang đứng, đánh số từ 1. */
        public int pos = 1;
    }

    public static class CardsRun {
        public long day;
        public int boards;
        public int refreshes;
        public int mould = -1;
        public List<Integer> opened = new ArrayList<>();
    }

    public static class EggRun {
        public long day;
        public int rounds;
        public int round = 1;
        /** Vị trí quà lớn đã chọn trong danh sách, −1 khi chưa chọn. */
        public int grand = -1;
        /** Quà ở từng ô: −1 là quà lớn, còn lại là vị trí trong Egg.tiles. */
        public List<Integer> tiles = new ArrayList<>();
        public List<Integer> opened = new ArrayList<>();
    }

    public static class WishRun {
        public long hero;
        public int five;
        /** Số lượt đã rút kể từ lần cuối ra tướng cầu nguyện. */
        public int pity;
    }

    public record ShopDto(ItemDto item, long owned, int price, int left) { }

    /** type 1: ô quà; 2: thắp thêm times ô; 3: giải lớn. */
    public record CellDto(int type, int times, ItemDto item) { }

    public record TurntableDto(int openLevel, ShopDto shop, int score, int boxScore, int pos, List<CellDto> cells, List<ItemDto> box) { }

    /** stops: mỗi lượt quay là ô dừng rồi tới các ô được thắp thêm. */
    public record SpinDto(List<List<Integer>> stops, List<GrantedItem> award, TurntableDto turntable) { }

    public record AwardTurntableDto(List<GrantedItem> award, TurntableDto turntable) { }

    public record HeroDto(long originalHeroId, String name, int race, int type, String typeInfo, String modelId) { }

    public record SourceDto(long instanceId, HeroDto hero, int level, int stars) { }

    /** cost[i]: số vật phẩm để đổi sang targets[i], 0 khi không đổi được. */
    public record SourceCostDto(SourceDto source, List<Integer> cost) { }

    public record HeroChangeDto(int openLevel, long endMs, ShopDto shop, List<HeroDto> targets, List<SourceCostDto> sources) { }

    /** faces: 1–3 là mặt thẻ đã lật, 0 là chưa lật. */
    public record CardsDto(int openLevel, long endMs, int price, int boardsLeft, int refreshPrice, int refreshesLeft, List<Integer> icons, List<Integer> faces,
                           Map<Integer, List<List<Integer>>> combos, List<List<ItemDto>> prizes) { }

    public record LineDto(List<Integer> cells, List<Integer> team, int prize) { }

    /** faces: bàn ngay sau khi lật, trước khi tự đổi bàn mới. */
    public record FlipDto(List<Integer> faces, List<LineDto> lines, List<GrantedItem> award, CardsDto cards) { }

    /** tiles: null là ô chưa lật. grandOpened: vị trí ô quà lớn, −1 khi chưa ra. */
    public record EggDto(int openLevel, long endMs, int skin, int price, int round, int roundsLeft, int grand, List<ItemDto> grands, List<ItemDto> tiles, List<ItemDto> pool) { }

    public record EggAwardDto(int pos, boolean grand, List<GrantedItem> award, EggDto egg) { }

    public record WishDto(int openLevel, long endMs, int price, HeroDto hero, List<HeroDto> heroes, int fiveLeft, int heroLeft, double fiveRate, double heroRate) { }

    public record WishAwardDto(List<OriginalSummonPullDto> pulls, WishDto wish) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final EventPlayCatalog catalog;
    private final OriginalHeroCatalog heroes;
    private final OriginalHeroSummonCatalog summons;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroExpansionStateRepository expansionRepo;
    private final OriginalMissionService missions;
    private final ModeRunStore store;
    private final ModeItemService items;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public EventPlayService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, EventPlayCatalog catalog, OriginalHeroCatalog heroes, OriginalHeroSummonCatalog summons,
                            OriginalHeroInstanceRepository heroRepo, OriginalHeroExpansionStateRepository expansionRepo, OriginalMissionService missions, ModeRunStore store, ModeItemService items) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.catalog = catalog;
        this.heroes = heroes;
        this.summons = summons;
        this.heroRepo = heroRepo;
        this.expansionRepo = expansionRepo;
        this.missions = missions;
        this.store = store;
        this.items = items;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private LocalDate today() { return LocalDate.now(clock.withZone(GameTime.zone())); }

    private long until(LocalDate day) { return Math.max(0, day.atStartOfDay(GameTime.zone()).toInstant().toEpochMilli() - clock.millis()); }

    private long weekEnd() { return until(today().with(DayOfWeek.MONDAY).plusWeeks(1)); }

    private int week() { return (int) EventGoalCatalog.week(today()); }

    private PlayerProfile player(int level) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < level) throw new IllegalStateException("Cấp " + level + " mở.");
        return p;
    }

    private static void count(int n) {
        if (n != 1 && n != 10) throw new IllegalArgumentException("Chỉ hỗ trợ x1 hoặc x10.");
    }

    private void room(PlayerProfile p, int n) {
        if (heroRepo.countByPlayerId(p.getId()) + n > OriginalHeroSummonService.MAX_HERO_SLOTS) throw new IllegalStateException("Kho tướng đã đầy, hãy dọn bớt.");
    }

    private HeroDto hero(long id) {
        JsonNode h = heroes.getHero(id);
        return new HeroDto(id, h.path("name").asText(), h.path("race").asInt(), h.path("type").asInt(), h.path("typeInfo").asText(), h.path("modelId").asText());
    }

    /** Sự kiện nào đang mở và có việc miễn phí để làm (chấm đỏ). */
    public Map<String, Boolean> open(PlayerProfile p) {
        int lv = p.getPlayerLevel();
        Map<String, Boolean> out = new HashMap<>();
        if (lv >= catalog.turntable().level()) out.put("turntable", turntableRun(store.row(p.getId(), TURNTABLE)).score >= catalog.turntable().boxScore());
        if (lv >= catalog.heroChange().level()) out.put("heroChange", false);
        if (lv >= catalog.cards().level()) out.put("cards", false);
        if (lv >= catalog.egg().level()) out.put("egg", false);
        if (lv >= catalog.wish().level()) out.put("wish", false);
        return out;
    }

    // ------------------------------------------------------------------ Vật phẩm chơi sự kiện

    private ShopRun shopRun(OriginalModeRun row) {
        ShopRun run = store.read(row, ShopRun.class);
        long day = today().toEpochDay();
        if (run == null || run.day != day) {
            run = new ShopRun();
            run.day = day;
        }
        return run;
    }

    private ShopDto shop(PlayerProfile p, int item) {
        Goods g = catalog.shop().get(item);
        return new ShopDto(items.item(new ItemStack(item, 1)), items.owned(p, item), g.price(), g.limit() - shopRun(store.row(p.getId(), SHOP)).bought.getOrDefault(item, 0));
    }

    @Transactional
    public ShopDto buy(int item, int n) {
        Goods g = catalog.shop().get(item);
        if (g == null || n < 1) throw new IllegalArgumentException("Không bán món này.");
        PlayerProfile p = player(g.level());
        OriginalModeRun row = store.row(p.getId(), SHOP);
        ShopRun run = shopRun(row);
        int left = g.limit() - run.bought.getOrDefault(item, 0);
        if (n > left) throw new IllegalStateException("Hôm nay chỉ còn mua được " + left + ".");
        items.pay(p, DIAMOND, (long) g.price() * n);
        run.bought.merge(item, n, Integer::sum);
        store.save(row, 0, run);
        items.grant(p, List.of(new ItemStack(item, n)));
        return shop(p, item);
    }

    // ------------------------------------------------------------------ Xem Bói Vận Mệnh

    private TurntableRun turntableRun(OriginalModeRun row) {
        TurntableRun run = store.read(row, TurntableRun.class);
        return run == null ? new TurntableRun() : run;
    }

    @Transactional
    public TurntableDto turntable() {
        PlayerProfile p = player(catalog.turntable().level());
        return turntableView(p, turntableRun(store.row(p.getId(), TURNTABLE)));
    }

    private TurntableDto turntableView(PlayerProfile p, TurntableRun run) {
        Turntable t = catalog.turntable();
        List<CellDto> cells = IntStream.rangeClosed(1, t.cells().size()).mapToObj(i -> {
            Cell c = t.cells().get(i - 1);
            int times = c.type() == 2 ? t.times().stream().filter(x -> x.cell() == i).findFirst().orElseThrow().times() : 0;
            return new CellDto(c.type(), times, c.type() == 1 ? items.preview(c.drop()).get(0) : null);
        }).toList();
        return new TurntableDto(t.level(), shop(p, t.item()), run.score, t.boxScore(), run.pos, cells, items.preview(t.box()));
    }

    /** Dừng ở ô quà thì nhận ô đó; ô nhân hoặc giải lớn thì thắp thêm N ô quà ngẫu nhiên và cộng điểm của mức N. */
    @Transactional
    public SpinDto spin(int n) {
        count(n);
        Turntable t = catalog.turntable();
        PlayerProfile p = player(t.level());
        items.pay(p, t.item(), n);
        OriginalModeRun row = store.row(p.getId(), TURNTABLE);
        TurntableRun run = turntableRun(row);
        List<Integer> all = IntStream.rangeClosed(1, t.cells().size()).boxed().toList();
        List<Integer> gifts = all.stream().filter(i -> t.cells().get(i - 1).type() == 1).toList();
        List<List<Integer>> stops = new ArrayList<>();
        List<ItemStack> loot = new ArrayList<>();
        for (int k = 0; k < n; k++) {
            int stop = ModeItemService.weighted(all, i -> t.cells().get(i - 1).weight(), rng);
            List<Integer> path = new ArrayList<>(List.of(stop));
            if (t.cells().get(stop - 1).type() == 1) {
                run.score += t.step();
            } else {
                Times times = ModeItemService.weighted(t.times().stream().filter(x -> x.cell() == stop).toList(), Times::weight, rng);
                run.score += times.score();
                for (int i = 0; i < times.times(); i++) path.add(ModeItemService.weighted(gifts, g -> t.cells().get(g - 1).weight(), rng));
            }
            path.stream().map(i -> t.cells().get(i - 1)).filter(c -> c.type() == 1).forEach(c -> loot.addAll(items.roll(c.drop(), rng)));
            run.pos = path.get(path.size() - 1);
            stops.add(path);
        }
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, loot);
        return new SpinDto(stops, award, turntableView(p, run));
    }

    @Transactional
    public AwardTurntableDto turntableBox() {
        Turntable t = catalog.turntable();
        PlayerProfile p = player(t.level());
        OriginalModeRun row = store.row(p.getId(), TURNTABLE);
        TurntableRun run = turntableRun(row);
        if (run.score < t.boxScore()) throw new IllegalStateException("Chưa đủ điểm mở rương.");
        run.score -= t.boxScore();
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, items.roll(t.box(), rng));
        return new AwardTurntableDto(award, turntableView(p, run));
    }

    // ------------------------------------------------------------------ Luân Hồi Thứ Nguyên

    /** Mỗi tháng một nhóm tướng đích, xoay vòng hết danh sách rồi quay lại. */
    private List<Long> targets() {
        HeroChange c = catalog.heroChange();
        int month = today().getYear() * 12 + today().getMonthValue();
        return IntStream.range(0, Math.min(c.targets(), c.pool().size())).mapToObj(i -> c.pool().get((month * c.targets() + i) % c.pool().size())).toList();
    }

    private static int changeCost(HeroChange c, OriginalHeroInstance h, long target) {
        HeroValue from = c.heroes().get(h.getOriginalHeroId());
        HeroValue to = c.heroes().get(target);
        if (h.getOriginalHeroId() == target || from.value() > to.value()) return 0;
        return Math.max(c.min(), to.worth(h.getStars()) - from.worth(h.getStars()));
    }

    private boolean changeable(HeroChange c, OriginalHeroInstance h) {
        return c.heroes().containsKey(h.getOriginalHeroId()) && !h.isLocked() && h.getStars() >= 5 && h.getStars() <= c.maxStar()
                && expansionRepo.findByHeroInstanceId(h.getId()).map(s -> s.getAidStarId() <= 0).orElse(true);
    }

    @Transactional
    public HeroChangeDto heroChange() { return heroChangeView(player(catalog.heroChange().level())); }

    private HeroChangeDto heroChangeView(PlayerProfile p) {
        HeroChange c = catalog.heroChange();
        List<Long> targets = targets();
        List<SourceCostDto> sources = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream().filter(h -> changeable(c, h))
                .map(h -> new SourceCostDto(new SourceDto(h.getId(), hero(h.getOriginalHeroId()), h.getLevel(), h.getStars()), targets.stream().map(t -> changeCost(c, h, t)).toList()))
                .filter(s -> s.cost().stream().anyMatch(n -> n > 0))
                .sorted((a, b) -> b.source().stars() - a.source().stars()).toList();
        return new HeroChangeDto(c.level(), until(today().withDayOfMonth(1).plusMonths(1)), shop(p, c.item()), targets.stream().map(this::hero).toList(), sources);
    }

    /** Đổi loài tướng, giữ nguyên sao, cấp, tiến bậc và trang bị; bỏ ngoại hình của tướng cũ. */
    @Transactional
    public HeroChangeDto changeHero(int target, long instanceId) {
        HeroChange c = catalog.heroChange();
        PlayerProfile p = player(c.level());
        List<Long> targets = targets();
        if (target < 0 || target >= targets.size()) throw new IllegalArgumentException("Tướng này không có trong đợt.");
        OriginalHeroInstance h = heroRepo.findByIdAndPlayerId(instanceId, p.getId()).orElseThrow(() -> new IllegalArgumentException("Không có tướng này."));
        int cost = changeable(c, h) ? changeCost(c, h, targets.get(target)) : 0;
        if (cost <= 0) throw new IllegalStateException("Tướng này không đổi được.");
        items.pay(p, c.item(), cost);
        h.setOriginalHeroId(targets.get(target));
        h.setSelectedModelId(null);
        h.setSelectedLiberationShapeId(null);
        heroRepo.save(h);
        playerRepo.save(p);
        return heroChangeView(p);
    }

    // ------------------------------------------------------------------ Lật Thẻ Tiếp Ứng

    private CardsRun cardsRun(OriginalModeRun row) {
        CardsRun run = store.read(row, CardsRun.class);
        if (run == null) run = new CardsRun();
        long day = today().toEpochDay();
        if (run.day != day) {
            run.day = day;
            run.boards = 0;
            run.refreshes = 0;
        }
        if (run.mould < 0) deal(run);
        return run;
    }

    private void deal(CardsRun run) {
        run.mould = rng.nextInt(catalog.cards().moulds().size());
        run.opened = new ArrayList<>();
    }

    private List<Integer> faces(CardsRun run) {
        List<Integer> mould = catalog.cards().moulds().get(run.mould);
        return IntStream.range(0, BOARD).mapToObj(i -> run.opened.contains(i) ? mould.get(i) : 0).toList();
    }

    @Transactional
    public CardsDto cards() {
        PlayerProfile p = player(catalog.cards().level());
        OriginalModeRun row = store.row(p.getId(), CARDS);
        CardsRun run = cardsRun(row);
        store.save(row, 0, run);
        return cardsView(run);
    }

    private CardsDto cardsView(CardsRun run) {
        Cards c = catalog.cards();
        Map<Integer, List<List<Integer>>> combos = new TreeMap<>();
        c.combos().forEach((team, prize) -> combos.computeIfAbsent(prize, k -> new ArrayList<>()).add(team));
        combos.values().forEach(l -> l.sort((a, b) -> a.toString().compareTo(b.toString())));
        List<Integer> icons = IntStream.range(0, 3).mapToObj(i -> Math.floorMod(week() * 3 + i, CARD_ICONS) + 1).toList();
        return new CardsDto(c.level(), weekEnd(), c.price(), c.boards() - run.boards, c.refreshPrice(), c.refreshes() - run.refreshes, icons, faces(run), combos, c.prizes().stream().map(items::items).toList());
    }

    /** pos −1: lật hết thẻ còn lại. Hàng ba ô vừa đủ mà đúng kiểu ghép thì nhận quà; lật hết chín thẻ thì sang bàn mới. */
    @Transactional
    public FlipDto flip(int pos) {
        Cards c = catalog.cards();
        PlayerProfile p = player(c.level());
        OriginalModeRun row = store.row(p.getId(), CARDS);
        CardsRun run = cardsRun(row);
        if (run.boards >= c.boards()) throw new IllegalStateException("Hôm nay đã lật hết " + c.boards() + " bàn.");
        if (pos < -1 || pos >= BOARD) throw new IllegalArgumentException("Thẻ không hợp lệ.");
        List<Integer> now = pos >= 0 ? List.of(pos) : IntStream.range(0, BOARD).boxed().filter(i -> !run.opened.contains(i)).toList();
        if (run.opened.contains(pos)) throw new IllegalStateException("Thẻ này đã lật.");
        items.pay(p, DIAMOND, (long) c.price() * now.size());
        Set<Integer> before = new HashSet<>(run.opened);
        run.opened.addAll(now);
        List<Integer> faces = faces(run);
        List<LineDto> lines = new ArrayList<>();
        List<ItemStack> loot = new ArrayList<>();
        for (int[] line : LINES) {
            List<Integer> cells = IntStream.of(line).boxed().toList();
            if (!run.opened.containsAll(cells) || before.containsAll(cells)) continue;
            List<Integer> team = cells.stream().map(faces::get).sorted().toList();
            int prize = c.combos().getOrDefault(team, 0);
            if (prize > 0) {
                lines.add(new LineDto(cells, team, prize));
                loot.addAll(c.prizes().get(prize - 1));
            }
        }
        if (run.opened.size() == BOARD) {
            run.boards++;
            deal(run);
        }
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, loot);
        return new FlipDto(faces, lines, award, cardsView(run));
    }

    /** Bỏ bàn đang lật dở, chia bàn mới. */
    @Transactional
    public CardsDto refreshCards() {
        Cards c = catalog.cards();
        PlayerProfile p = player(c.level());
        OriginalModeRun row = store.row(p.getId(), CARDS);
        CardsRun run = cardsRun(row);
        if (run.opened.isEmpty()) throw new IllegalStateException("Bàn này chưa lật thẻ nào.");
        if (run.refreshes >= c.refreshes()) throw new IllegalStateException("Hôm nay đã hết lượt cài lại.");
        items.pay(p, DIAMOND, c.refreshPrice());
        run.refreshes++;
        deal(run);
        store.save(row, 0, run);
        playerRepo.save(p);
        return cardsView(run);
    }

    // ------------------------------------------------------------------ Lật Trứng

    private EggRun eggRun(OriginalModeRun row) {
        EggRun run = store.read(row, EggRun.class);
        if (run == null) run = new EggRun();
        long day = today().toEpochDay();
        if (run.day != day) {
            run.day = day;
            run.rounds = 0;
        }
        return run;
    }

    @Transactional(readOnly = true)
    public EggDto egg() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return eggView(eggRun(store.row(p.getId(), EGG)));
    }

    private EggDto eggView(EggRun run) {
        Egg e = catalog.egg();
        List<ItemDto> tiles = new ArrayList<>();
        for (int i = 0; i <= e.tiles().size(); i++) {
            int t = run.opened.contains(i) ? run.tiles.get(i) : -2;
            tiles.add(t == -2 ? null : items.item(t == -1 ? e.grand().get(run.grand) : e.tiles().get(t)));
        }
        return new EggDto(e.level(), weekEnd(), Math.floorMod(week(), EGG_SKINS) + 1, e.price(), run.round, e.rounds() - run.rounds, run.grand, items.items(e.grand()), tiles, items.items(e.tiles()));
    }

    /** Chọn quà lớn của vòng, chỉ đổi được khi chưa lật ô nào. */
    @Transactional
    public EggDto chooseEgg(int index) {
        Egg e = catalog.egg();
        PlayerProfile p = player(e.level());
        OriginalModeRun row = store.row(p.getId(), EGG);
        EggRun run = eggRun(row);
        if (index < 0 || index >= e.grand().size()) throw new IllegalArgumentException("Quà không hợp lệ.");
        if (!run.opened.isEmpty()) throw new IllegalStateException("Đã lật ô, vòng sau mới đổi được quà lớn.");
        run.grand = index;
        run.tiles = new ArrayList<>(IntStream.rangeClosed(-1, e.tiles().size() - 1).boxed().toList());
        Collections.shuffle(run.tiles, rng);
        store.save(row, 0, run);
        return eggView(run);
    }

    @Transactional
    public EggAwardDto flipEgg(int pos) {
        Egg e = catalog.egg();
        PlayerProfile p = player(e.level());
        OriginalModeRun row = store.row(p.getId(), EGG);
        EggRun run = eggRun(row);
        if (run.grand < 0) throw new IllegalStateException("Hãy chọn thưởng vòng này trước.");
        if (run.rounds >= e.rounds()) throw new IllegalStateException("Hôm nay đã hết " + e.rounds() + " vòng.");
        if (pos < 0 || pos >= run.tiles.size() || run.opened.contains(pos)) throw new IllegalArgumentException("Ô này không lật được.");
        items.pay(p, DIAMOND, e.price());
        int tile = run.tiles.get(pos);
        boolean grand = tile == -1;
        run.opened.add(pos);
        List<GrantedItem> award = items.grant(p, List.of(grand ? e.grand().get(run.grand) : e.tiles().get(tile)));
        if (grand) {
            run.rounds++;
            run.round++;
            run.grand = -1;
            run.tiles = new ArrayList<>();
            run.opened = new ArrayList<>();
        }
        store.save(row, 0, run);
        return new EggAwardDto(pos, grand, award, eggView(run));
    }

    // ------------------------------------------------------------------ Cầu Nguyện

    /** Tuần nào mở sáu tướng của tuần đó. */
    private List<Long> wishHeroes() {
        Wish w = catalog.wish();
        return IntStream.range(0, w.featured()).mapToObj(i -> w.heroes().get(Math.floorMod(week() * w.featured() + i, w.heroes().size()))).toList();
    }

    private WishRun wishRun(OriginalModeRun row) {
        WishRun run = store.read(row, WishRun.class);
        if (run == null) run = new WishRun();
        List<Long> open = wishHeroes();
        if (!open.contains(run.hero)) run.hero = open.get(0);
        return run;
    }

    @Transactional(readOnly = true)
    public WishDto wish() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return wishView(wishRun(store.row(p.getId(), WISH)));
    }

    private WishDto wishView(WishRun run) {
        Wish w = catalog.wish();
        return new WishDto(w.level(), weekEnd(), w.price(), hero(run.hero), wishHeroes().stream().map(this::hero).toList(), w.fiveEvery() - run.five, w.heroEvery() - run.pity,
                w.five() * 100.0 / RATE, w.five() * 100.0 / RATE * w.featuredShare() / RATE);
    }

    @Transactional
    public WishDto chooseWish(long heroId) {
        PlayerProfile p = player(catalog.wish().level());
        if (!wishHeroes().contains(heroId)) throw new IllegalArgumentException("Tướng này không mở trong tuần.");
        OriginalModeRun row = store.row(p.getId(), WISH);
        WishRun run = wishRun(row);
        run.hero = heroId;
        store.save(row, 0, run);
        return wishView(run);
    }

    private long draw(long dropId) {
        List<JsonNode> pool = summons.getDropPool(dropId).stream().filter(r -> r.path("type").asInt() == 1).toList();
        return ModeItemService.weighted(pool, r -> r.path("weight").asInt(), rng).path("itemId").asLong();
    }

    /** Mỗi 10 lượt chắc chắn có tướng 5★, mỗi 100 lượt chắc chắn ra tướng cầu nguyện. */
    @Transactional
    public WishAwardDto pullWish(int n) {
        count(n);
        Wish w = catalog.wish();
        PlayerProfile p = player(w.level());
        room(p, n);
        items.pay(p, DIAMOND, (long) w.price() * n);
        OriginalModeRun row = store.row(p.getId(), WISH);
        WishRun run = wishRun(row);
        Set<Long> owned = new HashSet<>();
        heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).forEach(h -> owned.add(h.getOriginalHeroId()));
        List<OriginalSummonPullDto> pulls = new ArrayList<>();
        for (int i = 0; i < n; i++) {
            run.five++;
            run.pity++;
            boolean sure = run.pity >= w.heroEvery();
            boolean forced = sure || run.five >= w.fiveEvery();
            int roll = rng.nextInt(RATE);
            boolean five = forced || roll < w.five();
            boolean featured = sure || five && rng.nextInt(RATE) < w.featuredShare();
            long drop = five ? DROP_FIVE : roll < w.five() + w.four() ? DROP_FOUR : DROP_THREE;
            long id = featured ? run.hero : draw(drop);
            if (five) run.five = 0;
            if (id == run.hero) run.pity = 0;
            pulls.add(give(p, id, drop, forced, owned));
        }
        store.save(row, 0, run);
        playerRepo.save(p);
        missions.recordProgress(p.getId(), OriginalMissionService.TYPE_SUMMON, n);
        return new WishAwardDto(pulls, wishView(run));
    }

    private OriginalSummonPullDto give(PlayerProfile p, long id, long drop, boolean forced, Set<Long> owned) {
        JsonNode h = heroes.getHero(id);
        int stars = h.path("initialStar").asInt();
        OriginalHeroInstance x = new OriginalHeroInstance();
        x.setPlayerId(p.getId());
        x.setOriginalHeroId(id);
        x.setLevel(1);
        x.setBreakthrough(0);
        x.setStars(stars);
        x.setShards(0);
        heroRepo.save(x);
        return new OriginalSummonPullDto(x.getId(), id, h.path("name").asText(), h.path("originalName").asText(), h.path("race").asInt(), h.path("type").asInt(), h.path("quality").asInt(), stars,
                h.path("modelId").asText(), drop, owned.add(id), forced, stars >= 5 && h.path("isCoreHero").asInt() == 1);
    }
}
