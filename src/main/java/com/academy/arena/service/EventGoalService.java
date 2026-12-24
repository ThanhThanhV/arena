package com.academy.arena.service;

import com.academy.arena.domain.catalog.EventGoalCatalog;
import com.academy.arena.domain.catalog.EventGoalCatalog.Event;
import com.academy.arena.domain.catalog.EventGoalCatalog.Row;
import com.academy.arena.domain.catalog.EventGoalCatalog.When;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

/**
 * Khung chung cho các sự kiện nhiệm vụ theo mốc, ký tên và đổi quà (UIActivityTitle*). Tiến độ là phần tăng thêm của bộ đếm nhiệm vụ
 * tính từ lần đầu vào game trong kỳ. Quy ước Q74.
 */
@Service
public class EventGoalService {

    static final String MODE = "EVENT_GOALS";
    private static final String LEVEL = "LEVEL";
    private static final String SPEND = "SPEND";
    private static final String LOGIN = "LOGIN";
    /** STAR<hệ>: sao cao nhất trong hệ; HEROES: số tướng 5★ khác nhau đang có. */
    private static final String STAR = "STAR";
    private static final String HEROES = "HEROES";

    public static class Part {
        /** Kỳ đang tính, theo ngày bắt đầu. */
        public long period = -1;
        /** Ngày tham gia sự kiện. */
        public long start;
        public Map<String, Long> base = new HashMap<>();
        public Map<Integer, Integer> claimed = new HashMap<>();
        public int logins;
        public long loginDay;
    }

    public static class Run { public Map<String, Part> events = new HashMap<>(); }

    /** left: số lần còn đổi được; lockedDay: ngày thứ mấy mới mở, 0 nếu đã mở. */
    public record RowDto(int index, String text, String jump, long progress, int goal, boolean claimable, boolean claimed, int left, int lockedDay, List<ItemDto> cost, List<ItemDto> award) { }

    /** endMs: còn bao lâu hết kỳ, 0 nếu mở lâu dài. */
    public record GoalEventDto(String id, String name, String layout, int banner, int icon, String desc, boolean trade, long endMs, boolean ready, List<RowDto> rows) { }

    public record GoalAwardDto(List<GrantedItem> award, List<GoalEventDto> events) { }

    private final PlayerBootstrapService bootstrap;
    private final EventGoalCatalog catalog;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final OriginalMissionService missions;
    private final OriginalHeroCatalog heroes;
    private final OriginalHeroInstanceRepository heroRepo;
    private Clock clock = Clock.system(GameTime.zone());

    public EventGoalService(PlayerBootstrapService bootstrap, EventGoalCatalog catalog, ModeRunStore store, ModeItemService items, OriginalMissionService missions,
                            OriginalHeroCatalog heroes, OriginalHeroInstanceRepository heroRepo) {
        this.bootstrap = bootstrap;
        this.catalog = catalog;
        this.store = store;
        this.items = items;
        this.missions = missions;
        this.heroes = heroes;
        this.heroRepo = heroRepo;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private LocalDate today() { return LocalDate.now(clock.withZone(GameTime.zone())); }

    private final class Ctx {
        final PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        final OriginalModeRun row = store.row(p.getId(), MODE);
        final Run run;
        final LocalDate day = today();
        final Map<Integer, Integer> counters = missions.lifetimeCounters(p.getId());
        final List<Event> open = new ArrayList<>();
        private List<OriginalHeroInstance> owned;

        Ctx() {
            Run old = store.read(row, Run.class);
            run = old == null ? new Run() : old;
            boolean dirty = false;
            for (Event e : catalog.events()) {
                if (p.getPlayerLevel() < e.level() || !e.openOn(day)) continue;
                Part part = run.events.computeIfAbsent(e.id(), k -> new Part());
                long period = period(e);
                if (part.period != period) {
                    Part fresh = new Part();
                    fresh.period = period;
                    fresh.start = day.toEpochDay();
                    e.rows().forEach(r -> { if (!r.counter().isEmpty()) fresh.base.computeIfAbsent(r.counter(), this::counter); });
                    run.events.put(e.id(), fresh);
                    part = fresh;
                    dirty = true;
                }
                if (part.loginDay != day.toEpochDay()) {
                    part.loginDay = day.toEpochDay();
                    part.logins++;
                    dirty = true;
                }
                if (e.when() != When.NEWBIE || age(part) <= e.days()) open.add(e);
            }
            if (dirty) save();
        }

        void save() { store.save(row, 0, run); }

        private long period(Event e) {
            if (e.when() == When.WEEK || "week".equals(e.reset())) return day.with(DayOfWeek.MONDAY).toEpochDay();
            return "day".equals(e.reset()) ? day.toEpochDay() : 0;
        }

        /** Ngày thứ mấy kể từ khi tham gia. */
        long age(Part part) { return day.toEpochDay() - part.start + 1; }

        private List<OriginalHeroInstance> owned() {
            if (owned == null) owned = heroRepo.findByPlayerIdOrderByIdAsc(p.getId());
            return owned;
        }

        private long topStar(int race) {
            return owned().stream().filter(h -> heroes.getHero(h.getOriginalHeroId()).path("race").asInt() == race).mapToInt(OriginalHeroInstance::getStars).max().orElse(0);
        }

        long counter(String c) {
            return switch (c) {
                case LEVEL -> p.getPlayerLevel();
                case SPEND -> p.getGemsSpent();
                case LOGIN -> 0;
                case HEROES -> owned().stream().filter(h -> h.getStars() >= 5).map(OriginalHeroInstance::getOriginalHeroId).distinct().count();
                default -> c.startsWith(STAR) ? topStar(Integer.parseInt(c.substring(STAR.length()))) : counters.getOrDefault(Integer.parseInt(c), 0);
            };
        }

        long progress(Part part, Row r) {
            if (LOGIN.equals(r.counter())) return part.logins;
            boolean absolute = LEVEL.equals(r.counter()) || HEROES.equals(r.counter()) || r.counter().startsWith(STAR);
            return absolute ? counter(r.counter()) : Math.max(0, counter(r.counter()) - part.base.getOrDefault(r.counter(), 0L));
        }

        RowDto view(Event e, Part part, int i) {
            Row r = e.rows().get(i);
            int used = part.claimed.getOrDefault(i, 0);
            if (e.trade()) {
                int left = Math.max(0, r.goal() - used);
                boolean enough = r.cost().stream().allMatch(c -> items.owned(p, c.itemId()) >= c.count());
                return new RowDto(i, r.text(), "", 0, r.goal(), left > 0 && enough, left == 0, left, 0, items.items(r.cost()), items.items(r.award()));
            }
            long progress = progress(part, r);
            boolean locked = r.day() > age(part);
            return new RowDto(i, r.text(), r.jump(), Math.min(progress, r.goal()), r.goal(), !locked && used == 0 && progress >= r.goal(), used > 0, 0, locked ? r.day() : 0, List.of(), items.items(r.award()));
        }

        long endMs(Event e, Part part) {
            LocalDate end = switch (e.when()) {
                case WEEK -> day.with(DayOfWeek.MONDAY).plusWeeks(1);
                case NEWBIE -> LocalDate.ofEpochDay(part.start + e.days());
                case ALWAYS -> "day".equals(e.reset()) ? day.plusDays(1) : "week".equals(e.reset()) ? day.with(DayOfWeek.MONDAY).plusWeeks(1) : null;
            };
            return end == null ? 0 : end.atStartOfDay(GameTime.zone()).toInstant().toEpochMilli() - clock.millis();
        }

        List<GoalEventDto> view() {
            return open.stream().map(e -> {
                Part part = run.events.get(e.id());
                List<RowDto> rows = IntStream.range(0, e.rows().size()).mapToObj(i -> view(e, part, i)).toList();
                return new GoalEventDto(e.id(), e.name(), e.layout(), e.banner(), e.icon(), e.desc(), e.trade(), endMs(e, part), !e.trade() && rows.stream().anyMatch(RowDto::claimable), rows);
            }).toList();
        }
    }

    /** Gọi khi vào Thành Chính: mở kỳ mới, ghi mốc bắt đầu và ngày đăng nhập. */
    @Transactional
    public List<GoalEventDto> overview() { return new Ctx().view(); }

    @Transactional
    public GoalAwardDto claim(String eventId, int index) {
        Ctx c = new Ctx();
        Event e = catalog.event(eventId);
        if (!c.open.contains(e)) throw new IllegalStateException("Đã kết thúc sự kiện");
        if (index < 0 || index >= e.rows().size()) throw new IllegalArgumentException("Không có phần thưởng này.");
        Part part = c.run.events.get(eventId);
        RowDto view = c.view(e, part, index);
        if (view.claimed()) throw new IllegalStateException(e.trade() ? "Đã hết lượt đổi." : "Đã nhận phần thưởng này.");
        if (view.lockedDay() > 0) throw new IllegalStateException("Ngày thứ " + view.lockedDay() + " mới mở.");
        if (!view.claimable()) throw new IllegalStateException(e.trade() ? "Không đủ vật phẩm để đổi." : "Chưa đạt mốc.");
        Row r = e.rows().get(index);
        r.cost().forEach(x -> items.pay(c.p, x.itemId(), x.count()));
        List<GrantedItem> award = items.grant(c.p, r.award());
        part.claimed.merge(index, 1, Integer::sum);
        c.save();
        return new GoalAwardDto(award, c.view());
    }
}
