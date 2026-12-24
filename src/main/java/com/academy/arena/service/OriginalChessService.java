package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalChessCatalog;
import com.academy.arena.domain.catalog.OriginalChessCatalog.Event;
import com.academy.arena.domain.catalog.OriginalChessCatalog.Floor;
import com.academy.arena.domain.catalog.OriginalChessCatalog.RankReward;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroExpansionCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalHeroExpansionService.ExclusiveBoost;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

/**
 * Mê Cung Bàn Cờ (UIChess*.lua, Luật 94): tung xúc xắc đi 17 ô, nhặt quân cờ tăng thuộc tính, tới ô cuối đánh Thủ Vệ để lên tầng.
 * Mở 5:00 thứ Hai đến 23:00 Chủ Nhật. Quy ước Q56.
 */
@Service
public class OriginalChessService {

    private static final Logger log = LoggerFactory.getLogger(OriginalChessService.class);

    static final String MODE = "CHESS";
    /** TAB_FightGround[18000]: 10 hiệp. */
    private static final int FIGHT_GROUND = 18000;
    private static final int ROUNDS = 10;
    private static final int GEMS = 8002;
    private static final int MAIL_RANK = 64;
    /** Luật 94 mục 3: 0 giờ và 12 giờ mỗi lần thêm 5 xúc xắc trắng. */
    private static final int DICE_PER_TICK = 5;
    private static final int EXCLUSIVE_STARS = 10;
    /** TAB_Achievement loại 98 (tung xúc xắc), 99 (hạ Boss). */
    private static final int MISSION_ROLL = 98;
    private static final int MISSION_BOSS = 99;

    public static class Run {
        public int floor = 1;
        public int cell = 1;
        /** Rương đã mở ở lượt đi này. */
        public Set<Integer> opened = new HashSet<>();
        public boolean bossDone;
        /** Số lần thua Thủ Vệ của tầng: quân cờ các lượt trước vẫn cộng dồn như UIChessResultList. */
        public int retries;
        public int dice;
        /** Mốc nửa ngày gần nhất đã cộng xúc xắc. */
        public long diceTick;
        public long buyDay;
        public int bought;
        /** Lượt chọn vũ khí chuyên thuộc còn lại. */
        public int picks;
        /** Ô 666 đã nhặt trong lượt đi này. */
        public boolean pickTaken;
        public Map<Long, ExclusiveBoost> exclusives = new LinkedHashMap<>();
        /** Số tầng đã vượt trong tuần. */
        public int cleared;
    }

    public record CellDto(int index, int type, int pic, List<ItemDto> items, String attr, double value, boolean taken) { }

    public record BuffDto(int pic, String name, double value, int count) { }

    public record WeaponDto(int icon, int quality, int level, int grade) { }

    /** now: mức hiện tại (null nếu chưa mở khóa); next: mức sau khi tăng cường. */
    public record HeroDto(long id, long originalHeroId, String name, String modelId, int quality, int race, int stars, int level, WeaponDto now, WeaponDto next, boolean boosted) { }

    public record ChessDto(boolean open, String openText, boolean running, long secondsLeft, int floor, int lastFloor, int cell, boolean bossDone, boolean finished, List<CellDto> cells,
                           String bossModel, List<ItemDto> bossReward, int retries, int dice, int diceMax, long redDice, int buyLeft, int dicePrice, boolean canAuto, int picks,
                           List<BuffDto> buffs, List<HeroDto> boosted) { }

    public record StepDto(int from, int rolled, boolean red, List<String> gained, Boolean victory, BattleReportDto battle, List<GrantedItem> award, ChessDto chess) { }

    public record RewardRow(int from, int to, List<ItemDto> reward) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalHeroExpansionCatalog expansionCatalog;
    private final OriginalHeroExpansionService expansions;
    private final OriginalChessCatalog catalog;
    private final ModeItemService items;
    private final OriginalRewardService rewards;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final WelfareService welfare;
    private final OriginalMailService mailService;
    private final OriginalDropService drops;
    private OriginalMissionService missionService;

    private OriginalPrivilegeService privileges;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setPrivileges(OriginalPrivilegeService privileges) { this.privileges = privileges; }
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalChessService(PlayerBootstrapService bootstrap, OriginalHeroInstanceRepository heroRepo, OriginalHeroCatalog heroCatalog,
                                OriginalHeroExpansionCatalog expansionCatalog, OriginalHeroExpansionService expansions, OriginalChessCatalog catalog, ModeItemService items,
                                OriginalRewardService rewards, CombatTeamBuilderService teamBuilder, OriginalMonsterBattleService battles, ModeRunStore store,
                                WelfareService welfare, OriginalMailService mailService, OriginalDropService drops) {
        this.bootstrap = bootstrap;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.expansionCatalog = expansionCatalog;
        this.expansions = expansions;
        this.catalog = catalog;
        this.items = items;
        this.rewards = rewards;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.store = store;
        this.welfare = welfare;
        this.mailService = mailService;
        this.drops = drops;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ tuần

    private LocalDateTime now() { return LocalDateTime.now(clock.withZone(GameTime.zone())); }

    private ModeWeek week() { return ModeWeek.of(now(), catalog.openAt(), catalog.closeAt()); }

    @Scheduled(fixedDelayString = "${academy.chess.tick-ms:60000}")
    public void tick() {
        try {
            settleWeek();
        } catch (RuntimeException ex) {
            log.warn("Mê Cung Bàn Cờ: chưa phát được thưởng tuần, sẽ thử lại", ex);
        }
    }

    /** Sau 23:00 Chủ Nhật: thư 64 theo hạng số tầng của tuần vừa đóng; máy tắt lúc đóng thì phát bù cho tuần trước. */
    public void settleWeek() {
        store.settle(MODE, week().closedDay(), (row, rank) -> {
            RankReward r = catalog.rewardOfRank(rank);
            if (r != null) mailService.sendSystemMail(row.getPlayerId(), MAIL_RANK, List.of(String.valueOf(rank)), drops.preview(r.dropId()));
        });
    }

    // ------------------------------------------------------------------ dữ liệu người chơi

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;

        Ctx(PlayerProfile p) {
            this.p = p;
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            long half = now().toLocalDate().toEpochDay() * 2 + (now().getHour() >= 12 ? 1 : 0);
            boolean dirty = old == null || row.getPeriodDay() != week().day();
            run = old == null ? new Run() : old;
            if (old == null) {
                run.dice = catalog.diceStart();
                run.diceTick = half;
            } else if (dirty) {
                run.floor = catalog.floorAfterWeek(run.floor);
                run.exclusives = new LinkedHashMap<>();
                run.picks = 0;
                run.cleared = 0;
                restart();
                run.retries = 0;
                row.setScore(0);
            }
            if (half > run.diceTick) {
                run.dice = Math.max(run.dice, (int) Math.min(catalog.diceMax(), run.dice + (half - run.diceTick) * (DICE_PER_TICK + (privileges == null ? 0 : privileges.chessDice(p.getId())))));
                run.diceTick = half;
                dirty = true;
            }
            long today = now().toLocalDate().toEpochDay();
            if (run.buyDay != today) {
                run.buyDay = today;
                run.bought = 0;
            }
            if (dirty) save();
        }

        void restart() {
            run.cell = 1;
            run.opened = new HashSet<>();
            run.bossDone = false;
            run.pickTaken = false;
        }

        void save() {
            if (run.cleared > 0 && run.floor - 1 + (run.bossDone ? 1 : 0) != row.getScore()) {
                row.setScore(run.floor - 1 + (run.bossDone ? 1 : 0));
                row.setScoreAt(clock.millis());
            }
            store.save(row, week().day(), run);
        }

        int buyLeft() { return Math.max(0, catalog.dailyBuys(welfare.getVipPerks(p.getId()).vipLevel()) + (privileges == null ? 0 : privileges.chessBuy(p.getId())) - run.bought); }
    }

    private Ctx playing() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        if (!week().running()) throw new IllegalStateException("Mê Cung Bàn Cờ mở lại lúc 5:00 thứ Hai.");
        return new Ctx(p);
    }

    private String openText() { return "Lv " + catalog.openLevel() + " mở"; }

    @Transactional
    public ChessDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) {
            return new ChessDto(false, openText(), false, 0, 0, 0, 0, false, false, List.of(), "", List.of(), 0, 0, 0, 0, 0, 0, false, 0, List.of(), List.of());
        }
        return view(new Ctx(p));
    }

    // ------------------------------------------------------------------ thao tác

    /** CHESSBOARD_MOVE: ưu tiên xúc xắc trắng. Đi qua thì nhặt quân cờ và vũ khí chuyên thuộc, dừng ở rương thì mở rương. */
    @Transactional
    public StepDto move() {
        Ctx c = playing();
        Run run = c.run;
        if (run.cell >= OriginalChessCatalog.LAST_CELL) throw new IllegalStateException("Hãy khiêu chiến Thủ Vệ của tầng này.");
        boolean red = run.dice <= 0;
        if (red) {
            if (rewards.stackCount(c.p.getId(), catalog.redDice()) <= 0) throw new IllegalStateException("Xúc xắc không đủ");
            rewards.addStack(c.p.getId(), catalog.redDice(), -1);
        } else {
            run.dice--;
        }
        int from = run.cell;
        int rolled = 1 + rng.nextInt(6);
        run.cell = Math.min(OriginalChessCatalog.LAST_CELL, from + rolled);
        List<String> gained = new ArrayList<>();
        List<ItemStack> loot = new ArrayList<>();
        for (int i = from + 1; i <= run.cell; i++) {
            Event e = catalog.event(run.floor, i);
            if (e.type() == OriginalChessCatalog.PIECE) gained.add("Nhận buff Quân Cờ: " + e.name() + " +" + Math.round(e.value() * 100) + "%");
            if (e.type() == OriginalChessCatalog.EXCLUSIVE && !run.pickTaken) {
                run.pickTaken = true;
                run.picks++;
                gained.add("Được tăng cường 1 vũ khí chuyên thuộc");
            }
            if (e.type() == OriginalChessCatalog.CHEST && i == run.cell && run.opened.add(i)) e.items().forEach(x -> loot.add(new ItemStack(x[0], x[1])));
        }
        List<GrantedItem> award = items.grant(c.p, loot);
        if (missionService != null) missionService.recordProgress(c.p.getId(), MISSION_ROLL, 1);
        c.save();
        return new StepDto(from, rolled, red, gained, null, null, award, view(c));
    }

    /** Quân cờ của lượt đi này cộng quân cờ của những lượt đã thua ở cùng tầng. */
    private Map<Event, Integer> pieces(Run run) {
        Map<Event, Integer> out = new LinkedHashMap<>();
        for (int i = 1; i <= OriginalChessCatalog.LAST_CELL; i++) {
            Event e = catalog.event(run.floor, i);
            int n = run.retries + (i <= run.cell ? 1 : 0);
            if (e.type() == OriginalChessCatalog.PIECE && n > 0) out.merge(e, n, Integer::sum);
        }
        return out;
    }

    /** CHESSBOARD_CHALLENGE: thắng thì mở đường lên tầng, thua thì về ô đầu và mọi thứ trên bàn cài lại. */
    @Transactional
    public StepDto challenge() {
        Ctx c = playing();
        Run run = c.run;
        if (run.cell < OriginalChessCatalog.LAST_CELL || run.bossDone) throw new IllegalStateException("Chưa tới ô của Thủ Vệ.");
        Floor f = catalog.floor(run.floor);
        CombatTeamBuilderService.TeamBuild team = expansions.withExclusives(run.exclusives, () -> teamBuilder.buildActiveFormationTeam(c.p));
        List<CombatUnit> all = new ArrayList<>(team.units());
        if (team.reinforcementUnit() != null) all.add(team.reinforcementUnit());
        pieces(run).forEach((e, n) -> all.forEach(u -> u.boostStat(e.attr() == 10 || e.attr() == 11 ? e.attr() - 8 : e.attr(), e.value() * n)));
        BattleReportDto sim = battles.fightWithTeam(team, "Chưa bày trận", f.monsters(), catalog.book()::monster, catalog.book()::skill, run.floor, "CHESS_" + run.floor,
                "Mê Cung Bàn Cờ tầng " + run.floor, FIGHT_GROUND, false, System.nanoTime(), ROUNDS, u -> { });
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            run.bossDone = true;
            run.cleared++;
            award = items.grant(c.p, items.roll(f.dropId(), rng));
            if (missionService != null) missionService.recordProgress(c.p.getId(), MISSION_BOSS, 1);
        } else {
            c.restart();
            run.retries++;
        }
        c.save();
        return new StepDto(0, 0, false, List.of(), sim.victory(), sim, award, view(c));
    }

    @Transactional
    public ChessDto nextFloor() {
        Ctx c = playing();
        if (!c.run.bossDone) throw new IllegalStateException("Phải đánh bại Thủ Vệ của tầng này.");
        if (c.run.floor >= catalog.maxFloor()) throw new IllegalStateException("Đã vượt ải");
        c.run.floor++;
        c.run.retries = 0;
        c.restart();
        c.save();
        return view(c);
    }

    /** Mua xúc xắc trắng. */
    @Transactional
    public ChessDto buy(int count) {
        Ctx c = playing();
        if (count < 1 || count > c.buyLeft()) throw new IllegalStateException("Lượt mua hôm nay đã đạt giới hạn");
        if (c.run.dice >= catalog.diceMax()) throw new IllegalStateException("Lưu trữ đã đầy, không thể mua");
        items.pay(c.p, GEMS, (long) catalog.dicePrice() * count);
        c.run.dice += count;
        c.run.bought += count;
        c.save();
        return view(c);
    }

    /** CHESSBOARD_ACTIVATE: tướng từ 10 sao có vũ khí chuyên thuộc, tăng lên mức của tướng hơn 1 sao tới hết tuần. */
    @Transactional
    public ChessDto activate(long heroId) {
        Ctx c = playing();
        if (c.run.picks <= 0) throw new IllegalStateException("Chưa có lượt tăng cường vũ khí chuyên thuộc.");
        OriginalHeroInstance h = heroRepo.findById(heroId).filter(x -> c.p.getId().equals(x.getPlayerId())).orElseThrow(() -> new IllegalArgumentException("Không có Anh Hùng này."));
        ExclusiveBoost b = h.getStars() < EXCLUSIVE_STARS ? null : expansions.exclusiveAtNextStar(h.getOriginalHeroId().intValue(), h.getStars());
        if (b == null) throw new IllegalArgumentException("Chọn 1 anh hùng 10 sao trở lên có vũ khí chuyên thuộc.");
        if (c.run.exclusives.containsKey(heroId)) throw new IllegalStateException("Đã tăng cường");
        c.run.exclusives.put(heroId, b);
        c.run.picks--;
        c.save();
        return view(c);
    }

    /** Tướng đủ điều kiện tăng cường vũ khí chuyên thuộc. */
    @Transactional
    public List<HeroDto> exclusiveHeroes() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        Run run = new Ctx(p).run;
        return heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .filter(h -> h.getStars() >= EXCLUSIVE_STARS && expansionCatalog.exclusiveForHero(h.getOriginalHeroId().intValue()) != null)
                .sorted(Comparator.comparingInt((OriginalHeroInstance h) -> h.getStars() * 1000 + h.getLevel()).reversed())
                .map(h -> heroDto(p, h, run.exclusives.get(h.getId()))).toList();
    }

    private HeroDto heroDto(PlayerProfile p, OriginalHeroInstance h, ExclusiveBoost boost) {
        var json = heroCatalog.getHero(h.getOriginalHeroId());
        int hero = h.getOriginalHeroId().intValue();
        ExclusiveBoost now = expansions.exclusiveOf(h.getId());
        return new HeroDto(h.getId(), hero, json.path("originalName").asText(), RunTeamService.modelOf(h, json), json.path("quality").asInt(), json.path("race").asInt(), h.getStars(),
                h.getLevel(), now == null ? null : weapon(hero, now), weapon(hero, boost != null ? boost : expansions.exclusiveAtNextStar(hero, h.getStars())), boost != null);
    }

    private WeaponDto weapon(int hero, ExclusiveBoost b) {
        var w = expansionCatalog.exclusiveForHero(hero);
        var g = expansionCatalog.exclusiveGrade(w.id(), b.grade());
        return new WeaponDto(w.icon(), g == null ? 4 : g.quality(), b.level(), b.grade());
    }

    public List<RewardRow> rankRewards() {
        return catalog.ranks().stream().map(r -> new RewardRow(r.from(), r.to(), items.preview(r.dropId()))).toList();
    }

    private ChessDto view(Ctx c) {
        Run run = c.run;
        Floor f = catalog.floor(run.floor);
        List<CellDto> cells = new ArrayList<>();
        for (int i = 1; i <= OriginalChessCatalog.LAST_CELL; i++) {
            Event e = catalog.event(run.floor, i);
            boolean taken = e.type() == OriginalChessCatalog.CHEST ? run.opened.contains(i) : i <= run.cell;
            cells.add(new CellDto(i, e.type(), e.pic(), items.items(e.items().stream().map(x -> new ItemStack(x[0], x[1])).toList()), e.name(), e.value(), taken));
        }
        ModeWeek week = week();
        Map<Long, OriginalHeroInstance> owned = new HashMap<>();
        heroRepo.findAllById(run.exclusives.keySet()).forEach(h -> owned.put(h.getId(), h));
        return new ChessDto(true, "", week.running(), week.secondsLeft(), run.floor, catalog.maxFloor(), run.cell, run.bossDone,
                run.bossDone && run.floor >= catalog.maxFloor(), cells, String.valueOf(catalog.book().monster(f.monsters().get(0).monsterId()).shapeId()), items.preview(f.dropId()),
                run.retries, run.dice, catalog.diceMax(), rewards.stackCount(c.p.getId(), catalog.redDice()), c.buyLeft(), catalog.dicePrice(), run.floor >= catalog.autoFloor(), run.picks,
                pieces(run).entrySet().stream().map(e -> new BuffDto(e.getKey().pic(), e.getKey().name(), e.getKey().value(), e.getValue())).toList(),
                run.exclusives.entrySet().stream().filter(e -> owned.containsKey(e.getKey())).map(e -> heroDto(c.p, owned.get(e.getKey()), e.getValue())).toList());
    }
}
