package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalEventCatalog;
import com.academy.arena.domain.catalog.OriginalEventCatalog.Chapter;
import com.academy.arena.domain.catalog.OriginalEventCatalog.Gift;
import com.academy.arena.domain.catalog.OriginalEventCatalog.GiftGroup;
import com.academy.arena.domain.catalog.OriginalEventCatalog.Pool;
import com.academy.arena.domain.catalog.OriginalEventCatalog.Round;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.IntStream;

/**
 * Ba sự kiện có đủ số liệu trong APK: Mạnh Hơn (UIActivityGift, RECHARGE_BARGAINGIFT), Huấn Luyện Cực Hạn (UIActivityTitleTrial,
 * ACTIVITY_EXTREMETRAINING) và Rút 1000 (UIActivityThousand, ACTIVITY_THOUSAND_CARD). Quy ước Q71.
 */
@Service
public class OriginalEventService {

    static final String GIFT = "EVENT_GIFT";
    static final String TRAINING = "EVENT_TRAINING";
    static final String THOUSAND = "EVENT_THOUSAND";
    private static final int DIAMOND = 8002;
    private static final int STORE_LEVEL = 6;
    private static final int SLOTS = 3;
    private static final int CARDS = 10;
    /** TAB_FightGround[8000].Round. */
    private static final int ROUNDS = 20;
    private static final long HOUR = 3_600_000L;

    public static class GiftRun {
        public long day;
        /** Số gói đã mua trong ngày theo loại. */
        public Map<Integer, Integer> bought = new HashMap<>();
        /** Khung giờ nhận miễn phí gần nhất: ngày × 100 + giờ. */
        public Map<Integer, Long> free = new HashMap<>();
    }

    public static class TrainingRun {
        public long start;
        public int chapter = 1;
        /** Boss đang đánh 1–3, 4 khi đã hạ cả ba. */
        public int boss = 1;
        public boolean over;
    }

    public static class ThousandRun {
        public int round = 1;
        /** Ba lượt rút của vòng hiện tại; lượt chưa rút là danh sách rỗng. */
        public List<List<Long>> cards = empty();

        private static List<List<Long>> empty() { return new ArrayList<>(List.of(List.of(), List.of(), List.of())); }
    }

    /** level 0: gói miễn phí. nextRare: số lần mua nữa tới gói hiếm, 0 khi không còn. */
    public record GiftDto(int type, String name, int icon, int openLevel, int level, int bought, int max, List<ItemDto> items, int price, int original, boolean rare,
                          int nextRare, String nextRareNames, boolean soldOut) { }

    public record GiftsDto(int openLevel, List<GiftDto> groups) { }

    public record GiftAwardDto(List<GrantedItem> award, GiftsDto gifts) { }

    public record BossDto(String name, String modelId, long picture, long power, List<ItemDto> reward) { }

    /** boss: 1–3 đang đánh, 4 đã hạ hết. lockedMs: còn bao lâu mới mở chương; endMs: còn bao lâu hết giờ chương. */
    public record TrainingDto(boolean open, int openLevel, boolean over, int chapter, int chapters, String name, int boss, boolean last, long lockedMs, long endMs, List<BossDto> bosses) { }

    public record TrainingFightDto(boolean victory, BattleReportDto battle, List<GrantedItem> award, TrainingDto training) { }

    public record CardDto(long originalHeroId, String name, String originalName, int race, int stars, String modelId, boolean rareFiveStar) { }

    public record ThousandDto(boolean open, int openLevel, boolean over, int round, int needLevel, boolean ready, int left, List<List<CardDto>> slots) { }

    public record ThousandAwardDto(List<GrantedItem> award, ThousandDto thousand) { }

    /** Chấm đỏ và việc còn hay hết ở thanh hoạt động. */
    public record EventDto(String id, boolean open, boolean ready) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalEventCatalog catalog;
    private final OriginalHeroCatalog heroes;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final OriginalPrivilegeService privileges;
    private final EventGoalService goals;
    private final EventPlayService play;
    private final EventBoardService boards;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalEventService(PlayerBootstrapService bootstrap, OriginalEventCatalog catalog, OriginalHeroCatalog heroes, OriginalHeroInstanceRepository heroRepo,
                                OriginalMonsterBattleService battles, ModeRunStore store, ModeItemService items, OriginalPrivilegeService privileges, EventGoalService goals, EventPlayService play, EventBoardService boards) {
        this.bootstrap = bootstrap;
        this.catalog = catalog;
        this.heroes = heroes;
        this.heroRepo = heroRepo;
        this.battles = battles;
        this.store = store;
        this.items = items;
        this.privileges = privileges;
        this.goals = goals;
        this.play = play;
        this.boards = boards;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private static void need(PlayerProfile p, int level) {
        if (p.getPlayerLevel() < level) throw new IllegalStateException("Cấp " + level + " mở.");
    }

    @Transactional
    public List<EventDto> overview() {
        List<EventGoalService.GoalEventDto> live = goals.overview();
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        int lv = p.getPlayerLevel();
        GiftRun gift = giftRun(store.row(p.getId(), GIFT));
        TrainingRun t = store.read(store.row(p.getId(), TRAINING), TrainingRun.class);
        ThousandRun k = thousandRun(store.row(p.getId(), THOUSAND));
        if (t != null) advance(t);
        boolean training = lv >= catalog.trainingLevel() && (t == null || !t.over);
        boolean thousand = lv >= catalog.thousandLevel() && k.round <= catalog.rounds().size();
        List<EventDto> out = new ArrayList<>(List.of(
                new EventDto("goals", !live.isEmpty(), live.stream().anyMatch(EventGoalService.GoalEventDto::ready)),
                new EventDto("privilege", lv >= STORE_LEVEL, privileges.anyClaimable(p.getId())),
                new EventDto("gift", lv >= catalog.giftLevel(), lv >= catalog.giftLevel() && catalog.groups().stream().anyMatch(g -> lv >= g.level() && freeReady(g, gift))),
                new EventDto("training", training, training && (t == null || t.boss <= SLOTS && locked(t) <= 0)),
                new EventDto("thousand", thousand, thousand && (k.cards.stream().anyMatch(List::isEmpty) || lv >= catalog.rounds().get(k.round - 1).level()))));
        play.open(p).forEach((id, ready) -> out.add(new EventDto(id, true, ready)));
        boards.open(p).forEach((id, ready) -> out.add(new EventDto(id, true, ready)));
        return out;
    }

    // ------------------------------------------------------------------ Mạnh Hơn

    private GiftRun giftRun(OriginalModeRun row) {
        long today = LocalDate.now(clock.withZone(GameTime.zone())).toEpochDay();
        GiftRun run = store.read(row, GiftRun.class);
        if (run == null) run = new GiftRun();
        if (run.day != today) {
            run.day = today;
            run.bought = new HashMap<>();
        }
        return run;
    }

    /** Khung giờ miễn phí hiện tại: mốc giờ lớn nhất đã qua trong ngày. */
    private long freeSlot(Gift free) {
        ZonedDateTime now = ZonedDateTime.now(clock.withZone(GameTime.zone()));
        int hour = free.hours().stream().filter(h -> h <= now.getHour()).mapToInt(Integer::intValue).max().orElse(0);
        return now.toLocalDate().toEpochDay() * 100 + hour;
    }

    private boolean freeReady(GiftGroup g, GiftRun run) { return g.free() != null && run.free.getOrDefault(g.type(), 0L) < freeSlot(g.free()); }

    @Transactional(readOnly = true)
    public GiftsDto gifts() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return giftView(giftRun(store.row(p.getId(), GIFT)));
    }

    private GiftsDto giftView(GiftRun run) {
        return new GiftsDto(catalog.giftLevel(), catalog.groups().stream().map(g -> {
            int bought = run.bought.getOrDefault(g.type(), 0);
            int max = g.gifts().size();
            boolean soldOut = bought >= max;
            Gift x = freeReady(g, run) ? g.free() : g.gifts().get(Math.min(bought, max - 1));
            Gift rare = g.gifts().stream().skip(bought + 1L).filter(Gift::rare).findFirst().orElse(null);
            boolean tell = x.level() > 0 && !x.rare() && rare != null;
            return new GiftDto(g.type(), g.name(), g.icon(), g.level(), x.level(), bought, max, items.items(x.items()), x.price(), x.original(), x.rare(),
                    tell ? rare.level() - x.level() : 0, tell ? items.item(rare.items().get(0)).name() : "", x.level() > 0 && soldOut);
        }).toList());
    }

    /** RECHARGE_BUYBARGAINGIFT: nhận gói miễn phí nếu đang có, không thì mua gói kế tiếp. */
    @Transactional
    public GiftAwardDto buyGift(int type) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        GiftGroup g = catalog.groups().stream().filter(x -> x.type() == type).findFirst().orElseThrow(() -> new IllegalArgumentException("Không có gói quà này."));
        need(p, Math.max(catalog.giftLevel(), g.level()));
        OriginalModeRun row = store.row(p.getId(), GIFT);
        GiftRun run = giftRun(row);
        Gift x;
        if (freeReady(g, run)) {
            x = g.free();
            run.free.put(type, freeSlot(x));
        } else {
            int bought = run.bought.getOrDefault(type, 0);
            if (bought >= g.gifts().size()) throw new IllegalStateException("Hôm nay đã mua hết.");
            x = g.gifts().get(bought);
            items.pay(p, DIAMOND, x.price());
            run.bought.put(type, bought + 1);
        }
        List<GrantedItem> award = items.grant(p, x.items());
        store.save(row, 0, run);
        return new GiftAwardDto(award, giftView(run));
    }

    // ------------------------------------------------------------------ Huấn Luyện Cực Hạn

    /** Chương hết giờ thì chuyển sang chương sau, bỏ boss chưa hạ. */
    private void advance(TrainingRun t) {
        while (!t.over && clock.millis() >= t.start + catalog.chapters().get(t.chapter - 1).end() * HOUR) nextChapter(t);
    }

    private void nextChapter(TrainingRun t) {
        if (t.chapter >= catalog.chapters().size()) { t.over = true; return; }
        t.chapter++;
        t.boss = 1;
    }

    private long locked(TrainingRun t) { return t.start + catalog.chapters().get(t.chapter - 1).start() * HOUR - clock.millis(); }

    private TrainingRun trainingRun(OriginalModeRun row) {
        TrainingRun t = store.read(row, TrainingRun.class);
        if (t == null) {
            t = new TrainingRun();
            t.start = clock.millis();
        }
        advance(t);
        return t;
    }

    /** Sự kiện bắt đầu tính giờ từ lần đầu người chơi mở màn này. */
    @Transactional
    public TrainingDto training() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.trainingLevel()) return new TrainingDto(false, catalog.trainingLevel(), false, 0, 0, "", 0, false, 0, 0, List.of());
        OriginalModeRun row = store.row(p.getId(), TRAINING);
        TrainingRun t = trainingRun(row);
        store.save(row, 0, t);
        return trainingView(t);
    }

    private TrainingDto trainingView(TrainingRun t) {
        Chapter c = catalog.chapters().get(t.chapter - 1);
        List<BossDto> bosses = IntStream.range(0, SLOTS).mapToObj(i -> {
            var m = catalog.book().monster(c.show().get(i));
            return new BossDto(m.name(), String.valueOf(m.shapeId()), c.pictures().get(i), catalog.book().power(c.bosses().get(i)), items.preview(c.drops().get(i)));
        }).toList();
        return new TrainingDto(true, catalog.trainingLevel(), t.over, t.chapter, catalog.chapters().size(), c.name(), t.boss, t.chapter == catalog.chapters().size(),
                Math.max(0, locked(t)), Math.max(0, t.start + c.end() * HOUR - clock.millis()), bosses);
    }

    @Transactional
    public TrainingFightDto trainingFight() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        need(p, catalog.trainingLevel());
        OriginalModeRun row = store.row(p.getId(), TRAINING);
        TrainingRun t = trainingRun(row);
        playable(t);
        if (t.boss > SLOTS) throw new IllegalStateException("Đã hạ hết boss của ải này.");
        Chapter c = catalog.chapters().get(t.chapter - 1);
        int i = t.boss - 1;
        BattleReportDto sim = battles.fight(p, c.bosses().get(i), catalog.book()::monster, catalog.book()::skill, t.chapter * 10 + t.boss, "TRAINING_" + t.chapter + "_" + t.boss,
                c.name() + " • " + catalog.book().monster(c.show().get(i)).name(), c.ground(), ROUNDS);
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            award = items.grant(p, items.roll(c.drops().get(i), rng));
            t.boss++;
            // hạ xong boss cuối của ải cuối là kết thúc sự kiện
            if (t.boss > SLOTS && t.chapter == catalog.chapters().size()) t.over = true;
        }
        store.save(row, 0, t);
        return new TrainingFightDto(sim.victory(), sim, award, trainingView(t));
    }

    private void playable(TrainingRun t) {
        if (t.over) throw new IllegalStateException("Đã kết thúc sự kiện");
        if (locked(t) > 0) throw new IllegalStateException("Ải này chưa mở.");
    }

    /** ACTIVITY_EXTREMETRAINING_GETREWARD: hạ đủ ba boss thì sang ải sau. */
    @Transactional
    public TrainingDto trainingNext() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        need(p, catalog.trainingLevel());
        OriginalModeRun row = store.row(p.getId(), TRAINING);
        TrainingRun t = trainingRun(row);
        if (t.over || t.boss <= SLOTS) throw new IllegalStateException("Hãy đánh bại BOSS ở độ khó trước");
        nextChapter(t);
        store.save(row, 0, t);
        return trainingView(t);
    }

    // ------------------------------------------------------------------ Rút 1000

    private ThousandRun thousandRun(OriginalModeRun row) {
        ThousandRun k = store.read(row, ThousandRun.class);
        return k == null ? new ThousandRun() : k;
    }

    @Transactional(readOnly = true)
    public ThousandDto thousand() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return thousandView(p, thousandRun(store.row(p.getId(), THOUSAND)));
    }

    private ThousandDto thousandView(PlayerProfile p, ThousandRun k) {
        boolean open = p.getPlayerLevel() >= catalog.thousandLevel();
        if (k.round > catalog.rounds().size()) return new ThousandDto(open, catalog.thousandLevel(), true, k.round, 0, false, 0, List.of());
        int needLevel = catalog.rounds().get(k.round - 1).level();
        int drawn = (int) k.cards.stream().filter(c -> !c.isEmpty()).count();
        return new ThousandDto(open, catalog.thousandLevel(), false, k.round, needLevel, p.getPlayerLevel() >= needLevel,
                catalog.thousandTotal() - (k.round - 1) * SLOTS * CARDS - drawn * CARDS, k.cards.stream().map(c -> c.stream().map(this::card).toList()).toList());
    }

    private CardDto card(long heroId) {
        JsonNode h = heroes.getHero(heroId);
        return new CardDto(heroId, h.path("name").asText(), h.path("originalName").asText(), h.path("race").asInt(), h.path("initialStar").asInt(), h.path("modelId").asText(),
                h.path("isCoreHero").asInt() == 1 && h.path("initialStar").asInt() >= 5);
    }

    private ThousandRun drawing(PlayerProfile p, OriginalModeRun row, int slot) {
        need(p, catalog.thousandLevel());
        ThousandRun k = thousandRun(row);
        if (slot < 0 || slot >= SLOTS) throw new IllegalArgumentException("Lượt rút không hợp lệ.");
        if (k.round > catalog.rounds().size()) throw new IllegalStateException("Đã kết thúc sự kiện");
        return k;
    }

    /** ACTIVITY_THOUSAND_CARD: mỗi lượt có đúng một tướng 5★ và chín tướng 3–4★. */
    @Transactional
    public ThousandDto thousandDraw(int slot) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalModeRun row = store.row(p.getId(), THOUSAND);
        ThousandRun k = drawing(p, row, slot);
        if (!k.cards.get(slot).isEmpty()) throw new IllegalStateException("Lượt này đã rút.");
        Pool pool = catalog.rounds().get(k.round - 1).pools().get(slot);
        List<Long> cards = new ArrayList<>();
        for (int i = 0; i < CARDS; i++) cards.add((long) items.roll(i == 0 ? pool.fiveStar() : pool.rest(), rng).get(0).itemId());
        Collections.shuffle(cards, rng);
        k.cards.set(slot, cards);
        store.save(row, 0, k);
        return thousandView(p, k);
    }

    /** ACTIVITY_AWAREDT_THOUSAND: rút đủ ba lượt rồi chọn một, hai lượt còn lại bỏ. */
    @Transactional
    public ThousandAwardDto thousandClaim(int slot) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        OriginalModeRun row = store.row(p.getId(), THOUSAND);
        ThousandRun k = drawing(p, row, slot);
        if (k.cards.stream().anyMatch(List::isEmpty)) throw new IllegalStateException("Vòng rút thẻ này chưa hoàn thành");
        int needLevel = catalog.rounds().get(k.round - 1).level();
        if (p.getPlayerLevel() < needLevel) throw new IllegalStateException("Người chơi Lv" + needLevel + " mới có thể nhận");
        if (heroRepo.countByPlayerId(p.getId()) + CARDS > OriginalHeroSummonService.MAX_HERO_SLOTS) throw new IllegalStateException("Kho tướng đã đầy, hãy dọn bớt rồi nhận.");
        List<GrantedItem> award = items.grant(p, k.cards.get(slot).stream().map(h -> new ItemStack(h.intValue(), 1)).toList());
        ThousandRun next = new ThousandRun();
        next.round = k.round + 1;
        store.save(row, 0, next);
        return new ThousandAwardDto(award, thousandView(p, next));
    }
}
