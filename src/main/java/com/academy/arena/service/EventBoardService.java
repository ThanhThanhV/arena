package com.academy.arena.service;

import com.academy.arena.domain.catalog.EventBoardCatalog;
import com.academy.arena.domain.catalog.EventBoardCatalog.ChessKing;
import com.academy.arena.domain.catalog.EventBoardCatalog.Divine;
import com.academy.arena.domain.catalog.EventBoardCatalog.Ladder;
import com.academy.arena.domain.catalog.EventBoardCatalog.Slot;
import com.academy.arena.domain.catalog.EventBoardCatalog.Wishlist;
import com.academy.arena.domain.catalog.EventGoalCatalog;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.IntStream;

/** Đơn Ước Nguyện (UIActivityNewYear), Quẻ (UIActivityDivine), Quà Mừng (UIActivityNewTen), Game Quốc Vương (UIActivityChessKing). Quy ước Q76. */
@Service
public class EventBoardService {

    static final String WISHLIST = "EVENT_WISHLIST";
    static final String DIVINE = "EVENT_DIVINE";
    static final String LADDER = "EVENT_LADDER";
    static final String CHESS_KING = "EVENT_CHESS_KING";
    private static final int DIAMOND = 8002;
    private static final int PIECES = 8;
    private static final int KING = 5;
    private static final int TOP = 4;
    private static final int RARE = 3;

    public static class WishlistRun {
        public long week;
        public Map<Integer, Integer> base = new HashMap<>();
        public int logins;
        public long loginDay;
        public int bought;
        /** Lựa chọn của từng ô, −1 khi chưa chọn. */
        public List<Integer> picks = new ArrayList<>();
        public boolean locked;
        public List<Integer> claimed = new ArrayList<>();
    }

    public static class DivineRun {
        public long day;
        public int refreshes;
        public int since;
        /** Vị trí món trong pool của từng quẻ. */
        public List<Integer> items = new ArrayList<>();
        public List<Integer> done = new ArrayList<>();
    }

    public static class LadderRun {
        public long week;
        public List<Integer> got = new ArrayList<>();
    }

    public static class KingRun {
        public long day;
        public int games;
        public int refreshes;
        /** Tám quân 1–5, 5 là Quốc Vương; rỗng khi chưa bắt đầu ván. */
        public List<Integer> pieces = new ArrayList<>();
    }

    public record SlotDto(int need, int pick, List<ItemDto> choices, boolean claimable, boolean claimed) { }

    /** buyMax: số điểm còn mua được, 0 khi chưa tới ngày cuối tuần. */
    public record WishlistDto(int openLevel, long endMs, int skin, boolean locked, int points, int pointPrice, int buyMax, List<SlotDto> slots) { }

    public record WishlistAwardDto(List<GrantedItem> award, WishlistDto wishlist) { }

    public record PlateDto(int tier, ItemDto item, boolean done) { }

    public record DivineDto(int openLevel, long endMs, int price, int sureLeft, int freeLeft, int refreshesLeft, int refreshPrice, List<PlateDto> plates, Map<Integer, Double> rates) { }

    /** hits: quẻ trúng của từng lượt, tính trên bàn đang có lúc rút. */
    public record DivineAwardDto(List<Integer> hits, List<GrantedItem> award, DivineDto divine) { }

    /** cost: giá lượt kế tiếp, −1 khi đã rút hết. */
    public record LadderDto(int openLevel, long endMs, int cost, List<ItemDto> prizes, List<Integer> got) { }

    public record LadderAwardDto(int index, List<GrantedItem> award, LadderDto ladder) { }

    public record KingDto(int openLevel, long endMs, int gamesLeft, int games, int freeLeft, int free, int price, List<Integer> pieces, int kings, List<List<ItemDto>> awards) { }

    public record KingAwardDto(List<GrantedItem> award, KingDto king) { }

    private final PlayerBootstrapService bootstrap;
    private final EventBoardCatalog catalog;
    private final OriginalMissionService missions;
    private final ModeRunStore store;
    private final ModeItemService items;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public EventBoardService(PlayerBootstrapService bootstrap, EventBoardCatalog catalog, OriginalMissionService missions, ModeRunStore store, ModeItemService items) {
        this.bootstrap = bootstrap;
        this.catalog = catalog;
        this.missions = missions;
        this.store = store;
        this.items = items;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private LocalDate today() { return LocalDate.now(clock.withZone(GameTime.zone())); }

    private long until(LocalDate day) { return Math.max(0, day.atStartOfDay(GameTime.zone()).toInstant().toEpochMilli() - clock.millis()); }

    private long weekEnd() { return until(today().with(DayOfWeek.MONDAY).plusWeeks(1)); }

    private long week() { return EventGoalCatalog.week(today()); }

    private PlayerProfile player(int level) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < level) throw new IllegalStateException("Cấp " + level + " mở.");
        return p;
    }

    /** Sự kiện đang mở và chấm đỏ. Gọi mỗi lần vào Thành Chính nên cũng là lúc ghi mốc điểm và ngày đăng nhập của Đơn Ước Nguyện. */
    public Map<String, Boolean> open(PlayerProfile p) {
        int lv = p.getPlayerLevel();
        Map<String, Boolean> out = new HashMap<>();
        if (lv >= catalog.wishlist().level()) {
            WishlistDto w = wishlistView(p, wishlistRun(p, store.row(p.getId(), WISHLIST)));
            out.put("wishlist", !w.locked() || w.slots().stream().anyMatch(SlotDto::claimable));
        }
        if (lv >= catalog.divine().level()) out.put("divine", false);
        if (lv >= catalog.ladder().level()) out.put("ladder", ladderRun(store.row(p.getId(), LADDER)).got.isEmpty());
        if (lv >= catalog.chessKing().level()) out.put("chessKing", kingRun(store.row(p.getId(), CHESS_KING)).games < catalog.chessKing().games());
        return out;
    }

    // ------------------------------------------------------------------ Đơn Ước Nguyện

    private WishlistRun wishlistRun(PlayerProfile p, OriginalModeRun row) {
        Wishlist w = catalog.wishlist();
        WishlistRun run = store.read(row, WishlistRun.class);
        boolean dirty = false;
        if (run == null || run.week != week()) {
            run = new WishlistRun();
            run.week = week();
            run.picks = new ArrayList<>(Collections.nCopies(w.slots().size(), -1));
            Map<Integer, Integer> now = missions.lifetimeCounters(p.getId());
            for (int type : w.points().keySet()) run.base.put(type, now.getOrDefault(type, 0));
            dirty = true;
        }
        long day = today().toEpochDay();
        if (run.loginDay != day) {
            run.loginDay = day;
            run.logins++;
            dirty = true;
        }
        if (dirty) store.save(row, 0, run);
        return run;
    }

    private int points(PlayerProfile p, WishlistRun run) {
        Map<Integer, Integer> now = missions.lifetimeCounters(p.getId());
        long done = catalog.wishlist().points().entrySet().stream()
                .mapToLong(e -> (long) Math.max(0, now.getOrDefault(e.getKey(), 0) - run.base.getOrDefault(e.getKey(), 0)) * e.getValue()).sum();
        return (int) Math.min(1_000_000, done + (long) run.logins * catalog.wishlist().login() + run.bought);
    }

    private WishlistDto wishlistView(PlayerProfile p, WishlistRun run) {
        Wishlist w = catalog.wishlist();
        int points = points(p, run);
        int max = w.slots().get(w.slots().size() - 1).need();
        boolean lastDay = today().getDayOfWeek() == DayOfWeek.SUNDAY;
        List<SlotDto> slots = IntStream.range(0, w.slots().size()).mapToObj(i -> {
            Slot s = w.slots().get(i);
            boolean claimed = run.claimed.contains(i);
            return new SlotDto(s.need(), run.picks.get(i), items.items(s.choices()), run.locked && !claimed && points >= s.need(), claimed);
        }).toList();
        return new WishlistDto(w.level(), weekEnd(), (int) Math.floorMod(week(), (long) w.skins()) + 1, run.locked, points, w.pointPrice(), lastDay && run.locked ? Math.max(0, max - points) : 0, slots);
    }

    @Transactional
    public WishlistDto wishlist() {
        PlayerProfile p = player(catalog.wishlist().level());
        return wishlistView(p, wishlistRun(p, store.row(p.getId(), WISHLIST)));
    }

    @Transactional
    public WishlistDto pickWish(int slot, int choice) {
        Wishlist w = catalog.wishlist();
        PlayerProfile p = player(w.level());
        OriginalModeRun row = store.row(p.getId(), WISHLIST);
        WishlistRun run = wishlistRun(p, row);
        if (slot < 0 || slot >= w.slots().size() || choice < 0 || choice >= w.slots().get(slot).choices().size()) throw new IllegalArgumentException("Lựa chọn không hợp lệ.");
        if (run.locked) throw new IllegalStateException("Đã ước nguyện, tuần sau mới đổi được.");
        run.picks.set(slot, choice);
        store.save(row, 0, run);
        return wishlistView(p, run);
    }

    @Transactional
    public WishlistDto lockWishes() {
        PlayerProfile p = player(catalog.wishlist().level());
        OriginalModeRun row = store.row(p.getId(), WISHLIST);
        WishlistRun run = wishlistRun(p, row);
        if (run.locked) throw new IllegalStateException("Đã ước nguyện rồi.");
        if (run.picks.contains(-1)) throw new IllegalStateException("Điền đủ Đơn Ước Nguyện.");
        run.locked = true;
        store.save(row, 0, run);
        return wishlistView(p, run);
    }

    @Transactional
    public WishlistAwardDto claimWish(int slot) {
        Wishlist w = catalog.wishlist();
        PlayerProfile p = player(w.level());
        OriginalModeRun row = store.row(p.getId(), WISHLIST);
        WishlistRun run = wishlistRun(p, row);
        if (slot < 0 || slot >= w.slots().size()) throw new IllegalArgumentException("Không có phần thưởng này.");
        if (run.claimed.contains(slot)) throw new IllegalStateException("Đã nhận phần thưởng này.");
        if (!run.locked || points(p, run) < w.slots().get(slot).need()) throw new IllegalStateException("Chưa đủ điểm ước nguyện.");
        run.claimed.add(slot);
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, List.of(w.slots().get(slot).choices().get(run.picks.get(slot))));
        return new WishlistAwardDto(award, wishlistView(p, run));
    }

    /** Bản gốc: ngày cuối mua bù số điểm còn thiếu. */
    @Transactional
    public WishlistDto buyWishPoints(int n) {
        Wishlist w = catalog.wishlist();
        PlayerProfile p = player(w.level());
        OriginalModeRun row = store.row(p.getId(), WISHLIST);
        WishlistRun run = wishlistRun(p, row);
        int max = wishlistView(p, run).buyMax();
        if (n < 1 || n > max) throw new IllegalStateException(max == 0 ? "Chỉ mua bù điểm vào Chủ Nhật, sau khi đã ước nguyện." : "Chỉ mua được tối đa " + max + " điểm.");
        items.pay(p, DIAMOND, (long) n * w.pointPrice());
        run.bought += n;
        store.save(row, 0, run);
        items.grant(p, List.of());
        return wishlistView(p, run);
    }

    // ------------------------------------------------------------------ Quẻ

    private DivineRun divineRun(OriginalModeRun row) {
        DivineRun run = store.read(row, DivineRun.class);
        if (run == null) run = new DivineRun();
        long day = today().toEpochDay();
        if (run.day != day) {
            run.day = day;
            run.refreshes = 0;
        }
        if (run.items.isEmpty()) deal(run);
        return run;
    }

    private void deal(DivineRun run) {
        Divine d = catalog.divine();
        run.items = new ArrayList<>(d.plates().stream().map(t -> rng.nextInt(d.pools().get(t).size())).toList());
        run.done = new ArrayList<>();
    }

    private ItemStack plate(DivineRun run, int i) { return catalog.divine().pools().get(catalog.divine().plates().get(i)).get(run.items.get(i)); }

    private DivineDto divineView(DivineRun run) {
        Divine d = catalog.divine();
        double sum = d.plates().stream().mapToInt(d.weights()::get).sum();
        Map<Integer, Double> rates = new HashMap<>();
        d.plates().forEach(t -> rates.merge(t, d.weights().get(t) * 100 / sum, Double::sum));
        return new DivineDto(d.level(), 0, d.price(), d.sure() - run.since, Math.max(0, d.freeRefresh() - run.refreshes), d.refreshes() + d.freeRefresh() - run.refreshes, d.refreshPrice(),
                IntStream.range(0, d.plates().size()).mapToObj(i -> new PlateDto(d.plates().get(i), items.item(plate(run, i)), run.done.contains(i))).toList(), rates);
    }

    @Transactional
    public DivineDto divine() {
        PlayerProfile p = player(catalog.divine().level());
        OriginalModeRun row = store.row(p.getId(), DIVINE);
        DivineRun run = divineRun(row);
        store.save(row, 0, run);
        return divineView(run);
    }

    /** Quẻ hạng 3 trở lên chỉ ra một lần mỗi bàn; ra quẻ hạng 4 thì xếp bàn mới. */
    @Transactional
    public DivineAwardDto divineDraw(int n) {
        if (n != 1 && n != 10) throw new IllegalArgumentException("Chỉ hỗ trợ x1 hoặc x10.");
        Divine d = catalog.divine();
        PlayerProfile p = player(d.level());
        items.pay(p, DIAMOND, (long) d.price() * n);
        OriginalModeRun row = store.row(p.getId(), DIVINE);
        DivineRun run = divineRun(row);
        List<Integer> hits = new ArrayList<>();
        List<ItemStack> loot = new ArrayList<>();
        for (int k = 0; k < n; k++) {
            run.since++;
            boolean sure = run.since >= d.sure();
            List<Integer> open = IntStream.range(0, d.plates().size()).boxed().filter(i -> !run.done.contains(i) && (!sure || d.plates().get(i) == TOP)).toList();
            int hit = ModeItemService.weighted(open, i -> d.weights().get(d.plates().get(i)), rng);
            hits.add(hit);
            loot.add(plate(run, hit));
            if (d.plates().get(hit) == TOP) {
                run.since = 0;
                deal(run);
            } else if (d.plates().get(hit) >= RARE) run.done.add(hit);
        }
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, loot);
        return new DivineAwardDto(hits, award, divineView(run));
    }

    @Transactional
    public DivineDto divineRefresh() {
        Divine d = catalog.divine();
        PlayerProfile p = player(d.level());
        OriginalModeRun row = store.row(p.getId(), DIVINE);
        DivineRun run = divineRun(row);
        if (run.refreshes >= d.freeRefresh() + d.refreshes()) throw new IllegalStateException("Hôm nay đã hết lượt làm mới.");
        if (run.refreshes >= d.freeRefresh()) items.pay(p, DIAMOND, d.refreshPrice());
        run.refreshes++;
        deal(run);
        store.save(row, 0, run);
        items.grant(p, List.of());
        return divineView(run);
    }

    // ------------------------------------------------------------------ Quà Mừng

    private LadderRun ladderRun(OriginalModeRun row) {
        LadderRun run = store.read(row, LadderRun.class);
        if (run == null || run.week != week()) {
            run = new LadderRun();
            run.week = week();
        }
        return run;
    }

    private LadderDto ladderView(LadderRun run) {
        Ladder l = catalog.ladder();
        return new LadderDto(l.level(), weekEnd(), run.got.size() >= l.prizes().size() ? -1 : l.costs().get(run.got.size()), items.items(l.prizes()), run.got);
    }

    @Transactional(readOnly = true)
    public LadderDto ladder() { return ladderView(ladderRun(store.row(bootstrap.getOrCreateDefaultPlayer().getId(), LADDER))); }

    @Transactional
    public LadderAwardDto ladderDraw() {
        Ladder l = catalog.ladder();
        PlayerProfile p = player(l.level());
        OriginalModeRun row = store.row(p.getId(), LADDER);
        LadderRun run = ladderRun(row);
        if (run.got.size() >= l.prizes().size()) throw new IllegalStateException("Tuần này đã rút hết quà.");
        items.pay(p, DIAMOND, l.costs().get(run.got.size()));
        int hit = ModeItemService.weighted(IntStream.range(0, l.prizes().size()).boxed().filter(i -> !run.got.contains(i)).toList(), l.weights()::get, rng);
        run.got.add(hit);
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, List.of(l.prizes().get(hit)));
        return new LadderAwardDto(hit, award, ladderView(run));
    }

    // ------------------------------------------------------------------ Game Quốc Vương

    private KingRun kingRun(OriginalModeRun row) {
        KingRun run = store.read(row, KingRun.class);
        if (run == null) run = new KingRun();
        long day = today().toEpochDay();
        if (run.day != day) {
            run.day = day;
            run.games = 0;
        }
        return run;
    }

    private static int kings(KingRun run) { return (int) run.pieces.stream().filter(x -> x == KING).count(); }

    private KingDto kingView(KingRun run) {
        ChessKing c = catalog.chessKing();
        return new KingDto(c.level(), until(today().plusDays(1)), c.games() - run.games, c.games(), Math.max(0, c.free() - run.refreshes), c.free(), c.price(), run.pieces, kings(run), c.awards().stream().map(items::items).toList());
    }

    private void roll(KingRun run) {
        run.pieces = new ArrayList<>(IntStream.range(0, PIECES).mapToObj(i -> {
            if (i < run.pieces.size() && run.pieces.get(i) == KING) return KING;
            return rng.nextInt(100) < catalog.chessKing().king() ? KING : 1 + rng.nextInt(KING - 1);
        }).toList());
    }

    @Transactional(readOnly = true)
    public KingDto king() { return kingView(kingRun(store.row(bootstrap.getOrCreateDefaultPlayer().getId(), CHESS_KING))); }

    /** Chưa có ván thì mở ván mới, đang có ván thì đổi các quân chưa thành Quốc Vương. */
    @Transactional
    public KingDto kingRoll() {
        ChessKing c = catalog.chessKing();
        PlayerProfile p = player(c.level());
        OriginalModeRun row = store.row(p.getId(), CHESS_KING);
        KingRun run = kingRun(row);
        if (run.pieces.isEmpty()) {
            if (run.games >= c.games()) throw new IllegalStateException("Hôm nay đã hết lượt tăng.");
            run.games++;
            run.refreshes = 0;
        } else {
            if (kings(run) == PIECES) throw new IllegalStateException("Tất cả quân cờ đã là Quốc Vương.");
            if (run.refreshes >= c.free()) items.pay(p, DIAMOND, c.price());
            run.refreshes++;
        }
        roll(run);
        store.save(row, 0, run);
        items.grant(p, List.of());
        return kingView(run);
    }

    @Transactional
    public KingAwardDto kingClaim() {
        ChessKing c = catalog.chessKing();
        PlayerProfile p = player(c.level());
        OriginalModeRun row = store.row(p.getId(), CHESS_KING);
        KingRun run = kingRun(row);
        int kings = kings(run);
        if (kings == 0) throw new IllegalStateException("Chưa có quân nào thành Quốc Vương.");
        run.pieces = new ArrayList<>();
        store.save(row, 0, run);
        List<GrantedItem> award = items.grant(p, c.awards().get(kings - 1));
        return new KingAwardDto(award, kingView(run));
    }
}
