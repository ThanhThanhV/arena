package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalChessCatalog.RankReward;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog;
import com.academy.arena.domain.catalog.OriginalDuelDiskCatalog.CardSpec;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog.Buff;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog.Floor;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog.Grade;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog.Helper;
import com.academy.arena.domain.catalog.OriginalDuelKingCatalog.Level;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalChessService.RewardRow;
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
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.TreeMap;
import java.util.function.ToIntFunction;

/**
 * Vương Quốc Quyết Đấu (UIDuelKingdom*.lua, Luật 93): 11 tầng × 5 thủ vệ, tướng hai bên chỉ tính theo cấp sao, thắng thì nhận thẻ Duel Disk mượn
 * và thủ vệ còn lại mạnh lên. Mở 5:00 thứ Hai đến 23:00 Chủ Nhật. Quy ước Q57.
 */
@Service
public class OriginalDuelKingService {

    private static final Logger log = LoggerFactory.getLogger(OriginalDuelKingService.class);

    static final String MODE = "DUELKING";
    /** TAB_FightGround[17000]. */
    private static final int FIGHT_GROUND = 17000;
    private static final int ROUNDS = 15;
    private static final int OPEN_AT = 105;
    private static final int CLOSE_AT = 723;
    private static final int LEVELS = 5;
    /** UIDuelKingdomHelp không cho chọn tướng hệ Hỗn Độn. */
    private static final int CHAOS_RACE = 7;
    private static final int CARDS = 4;
    private static final int MAIL_RANK = 63;
    /** TAB_Achievement loại 96 (tầng cao nhất), 97 (số ải đã vượt). */
    private static final int MISSION_FLOOR = 96;
    private static final int MISSION_WIN = 97;
    /** Ô đội hình đặt tướng trợ chiến của tầng. */
    public static final long HELPER = RunTeamService.GUEST;
    /** Điểm xếp hạng = tổng điểm × 100 + số tầng đã vượt. */
    private static final int SCORE_UNIT = 100;
    /** Cấp tướng theo sao, lấy từ TAB_DuelAssistance; sao ở giữa thì nội suy. */
    private static final TreeMap<Integer, Integer> LEVEL_OF_STAR = new TreeMap<>(Map.of(1, 20, 5, 100, 6, 145, 7, 165, 8, 185, 9, 205, 10, 255, 11, 280, 12, 310, 13, 340));

    static {
        LEVEL_OF_STAR.put(18, 360);
        LEVEL_OF_STAR.put(23, 390);
    }

    /** slots: id tướng theo ô, {@link #HELPER} là tướng trợ chiến, null là trống. */
    public record Team(String pattern, List<Long> slots) { }

    /** hero: id tướng gốc; helper: tướng trợ chiến. */
    public record UsedHero(int hero, int stars, boolean helper) { }

    public static class FloorRun {
        public int grade;
        public int[] points = new int[LEVELS];
        /** Bit i = đã hạ thủ vệ i. */
        public int done;
        public List<Integer> buffs = new ArrayList<>();
        public List<Integer> cards = new ArrayList<>();
        /** Hai thẻ đang chờ chọn. */
        public List<Integer> rolls = new ArrayList<>();
        public int helper;
        public boolean cleared;
        public int best;
        public List<UsedHero> used = new ArrayList<>();
        /** Đội hình và buff của lần đạt điểm cao nhất, hiện ở bảng xếp hạng tầng. */
        public List<UsedHero> bestHeroes = new ArrayList<>();
        public List<Integer> bestBuffs = new ArrayList<>();

        boolean won(int level) { return (done >> level & 1) == 1; }
        int score() { return Arrays.stream(points).sum(); }
    }

    public static class Run {
        public List<FloorRun> floors = new ArrayList<>();
        public List<Team> teams = new ArrayList<>();
        /** Điểm cao nhất từng tầng của tuần trước có vượt tầng; dùng để càn quét. */
        public List<Integer> last = new ArrayList<>();
    }

    public record CardDto(int itemId, String name, int icon, int quality, int star, String text, String skillName, int skillIcon, int skillLevel, int skillQuality) { }

    public record FoeDto(String modelId, int quality, int race, int stars, int level) { }

    public record FoeTeamDto(long power, List<FoeDto> heroes) { }

    public record LevelDto(int index, String name, int race, boolean done, int points, int maxStars, List<FoeTeamDto> teams) { }

    public record HeroDto(int heroId, String name, String modelId, int quality, int race, int stars, int level, int type, boolean helper) { }

    public record FloorDto(int floor, List<LevelDto> levels, List<String> buffs, List<CardDto> cards, List<CardDto> rolls, HeroDto helper, boolean cleared, int score, int best,
                           int rank, List<ItemDto> reward) { }

    public record DuelKingDto(boolean open, String openText, boolean running, long secondsLeft, int lastFloor, int autoTo, int lastReached, List<FloorDto> floors, List<Team> teams) { }

    public record FightDto(boolean victory, int points, int rounds, int deaths, boolean floorCleared, List<BattleReportDto> battles, List<GrantedItem> award, DuelKingDto duelKing) { }

    public record AutoDto(List<GrantedItem> award, DuelKingDto duelKing) { }

    /** Đội hình và buff của lần đạt điểm cao nhất ở tầng. */
    public record FloorRankRow(RankEntryDto player, List<HeroDto> heroes, List<String> buffs) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalArenaOpponentFactory heroFactory;
    private final StatCalculatorService statCalc;
    private final OriginalDuelKingCatalog catalog;
    private final OriginalDuelDiskCatalog cardCatalog;
    private final OriginalDuelDiskService duelDisk;
    private final ModeItemService items;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final OriginalModeRunRepository runRepo;
    private final OriginalMailService mailService;
    private final OriginalDropService drops;
    private final RankService ranks;
    private OriginalMissionService missionService;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalDuelKingService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, OriginalHeroInstanceRepository heroRepo, OriginalHeroCatalog heroCatalog,
                                   OriginalArenaOpponentFactory heroFactory, StatCalculatorService statCalc, OriginalDuelKingCatalog catalog,
                                   OriginalDuelDiskCatalog cardCatalog, OriginalDuelDiskService duelDisk, ModeItemService items, OriginalMonsterBattleService battles,
                                   ModeRunStore store, OriginalModeRunRepository runRepo, OriginalMailService mailService, OriginalDropService drops, RankService ranks) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.heroFactory = heroFactory;
        this.statCalc = statCalc;
        this.catalog = catalog;
        this.cardCatalog = cardCatalog;
        this.duelDisk = duelDisk;
        this.items = items;
        this.battles = battles;
        this.store = store;
        this.runRepo = runRepo;
        this.mailService = mailService;
        this.drops = drops;
        this.ranks = ranks;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ tuần

    private ModeWeek week() { return ModeWeek.of(LocalDateTime.now(clock.withZone(GameTime.zone())), OPEN_AT, CLOSE_AT); }

    @Scheduled(fixedDelayString = "${academy.duelking.tick-ms:60000}")
    public void tick() {
        try {
            settleWeek();
        } catch (RuntimeException ex) {
            log.warn("Vương Quốc Quyết Đấu: chưa phát được thưởng tuần, sẽ thử lại", ex);
        }
    }

    /** Thư 63 theo hạng tổng điểm lúc đóng tuần, mỗi tuần một lần. */
    public void settleWeek() {
        store.settle(MODE, week().closedDay(), (row, rank) -> {
            RankReward r = catalog.rewardOfRank(rank);
            if (r != null) mailService.sendSystemMail(row.getPlayerId(), MAIL_RANK, List.of(String.valueOf(rank)), drops.preview(r.dropId()));
        });
    }

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;

        Ctx(PlayerProfile p) {
            this.p = p;
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            boolean fresh = old == null || row.getPeriodDay() != week().day();
            run = old == null ? new Run() : old;
            if (fresh) {
                List<Integer> best = run.floors.stream().filter(f -> f.cleared).map(f -> f.best).toList();
                if (!best.isEmpty()) run.last = new ArrayList<>(best);
                run.floors = new ArrayList<>();
                row.setScore(0);
                unlock();
                save();
            }
        }

        void unlock() {
            int next = run.floors.size() + 1;
            if (next > catalog.floors().size()) return;
            FloorRun f = new FloorRun();
            f.grade = rng.nextInt(catalog.floor(next).grades().size());
            f.buffs.add(catalog.floor(next).grades().get(f.grade).fixed());
            run.floors.add(f);
        }

        FloorRun floor(int floor) {
            if (floor < 1 || floor > run.floors.size()) throw new IllegalArgumentException("Tầng này chưa mở.");
            return run.floors.get(floor - 1);
        }

        void save() {
            long total = run.floors.stream().mapToLong(f -> f.best).sum() * SCORE_UNIT + run.floors.stream().filter(f -> f.cleared).count();
            if (total != row.getScore()) {
                row.setScore(total);
                row.setScoreAt(clock.millis());
            }
            store.save(row, week().day(), run);
        }
    }

    private Ctx playing() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        if (!week().running()) throw new IllegalStateException("Vương Quốc Quyết Đấu mở lại lúc 5:00 thứ Hai.");
        return new Ctx(p);
    }

    private String openText() { return "Lv " + catalog.openLevel() + " mở"; }

    @Transactional
    public DuelKingDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) return new DuelKingDto(false, openText(), false, 0, 0, 0, 0, List.of(), List.of());
        return view(new Ctx(p));
    }

    // ------------------------------------------------------------------ đội hình

    static int levelOfStar(int stars) {
        int s = Math.max(1, Math.min(LEVEL_OF_STAR.lastKey(), stars));
        var lo = LEVEL_OF_STAR.floorEntry(s);
        var hi = LEVEL_OF_STAR.ceilingEntry(s);
        return lo.getKey().equals(hi.getKey()) ? lo.getValue()
                : lo.getValue() + (hi.getValue() - lo.getValue()) * (s - lo.getKey()) / (hi.getKey() - lo.getKey());
    }

    /** Mỗi tướng gốc chỉ ra trận ở một đội (DuelkingCache.isHasthisConfigHero). */
    @Transactional
    public DuelKingDto saveTeam(int index, Team team) {
        Ctx c = playing();
        if (index < 0 || index > 2 || team == null || team.slots() == null) throw new IllegalArgumentException("Đội hình không hợp lệ.");
        FormationPattern.valueOf(team.pattern());
        while (c.run.teams.size() <= index) c.run.teams.add(new Team(FormationPattern.values()[0].name(), Arrays.asList(null, null, null, null, null)));
        Map<Long, OriginalHeroInstance> owned = owned(c.p);
        List<Long> slots = new ArrayList<>();
        Set<Long> kinds = new HashSet<>();
        for (int i = 0; i < FormationPattern.MAX_TEAM_SIZE; i++) {
            Long id = i < team.slots().size() ? team.slots().get(i) : null;
            if (id == null || id == 0) {
                slots.add(null);
                continue;
            }
            long kind = id;
            if (id != HELPER) {
                OriginalHeroInstance h = owned.get(id);
                if (h == null) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
                kind = h.getOriginalHeroId();
            }
            if (!kinds.add(kind)) throw new IllegalArgumentException("Không thể chọn trùng Anh Hùng.");
            slots.add(id);
        }
        c.run.teams.set(index, new Team(team.pattern(), slots));
        for (int i = 0; i < c.run.teams.size(); i++) { // tướng vừa xếp vào đội này rời đội khác
            if (i == index) continue;
            Team t = c.run.teams.get(i);
            c.run.teams.set(i, new Team(t.pattern(), new ArrayList<>(t.slots().stream().map(id -> id == null ? null
                    : kinds.contains(id == HELPER || !owned.containsKey(id) ? id : owned.get(id).getOriginalHeroId()) ? null : id).toList())));
        }
        c.save();
        return view(c);
    }

    private Map<Long, OriginalHeroInstance> owned(PlayerProfile p) {
        Map<Long, OriginalHeroInstance> out = new HashMap<>();
        heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).forEach(h -> out.put(h.getId(), h));
        return out;
    }

    private CombatTeamBuilderService.TeamBuild build(PlayerProfile p, Team team, int maxStars, Helper helper, List<Integer> cards, List<UsedHero> used) {
        FormationPattern pattern = FormationPattern.valueOf(team.pattern());
        Map<Long, OriginalHeroInstance> owned = owned(p);
        List<Integer> slotOf = new ArrayList<>();
        List<Helper> heroes = new ArrayList<>();
        List<Faction> factions = new ArrayList<>();
        for (int i = 0; i < team.slots().size(); i++) {
            Long id = team.slots().get(i);
            Helper h = null;
            if (id != null && id == HELPER) h = helper;
            else if (id != null && owned.containsKey(id)) {
                int stars = Math.min(maxStars, owned.get(id).getStars());
                h = new Helper(owned.get(id).getOriginalHeroId().intValue(), levelOfStar(stars), stars, Math.min(6, stars));
            }
            if (h == null) continue;
            heroes.add(h);
            slotOf.add(i);
            used.add(new UsedHero(h.heroId(), h.stars(), h == helper));
            factions.add(OriginalHeroStatCalculatorService.mapRaceToFaction(heroCatalog.getHero(h.heroId()).path("race").asInt()));
        }
        if (heroes.isEmpty()) throw new IllegalArgumentException("Chưa bày trận");
        FactionAuraDto aura = statCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        for (int i = 0; i < heroes.size(); i++) {
            Helper h = heroes.get(i);
            units.add(heroFactory.heroUnit(h.heroId(), h.level(), h.stars(), h.breakthrough(), pattern.getGridCellForSlot(slotOf.get(i)), pattern, aura, true));
        }
        return new CombatTeamBuilderService.TeamBuild(units, aura, null, duelDisk.loanedSpec(cards, units), units.stream().mapToLong(CombatUnit::getCombatPower).sum(), null, null, null);
    }

    // ------------------------------------------------------------------ khiêu chiến

    /** Đội i đánh đội thủ vệ i, phải thắng cả các đội; thua đội nào thì dừng ở đó. */
    @Transactional
    public FightDto fight(int floor, int level) {
        Ctx c = playing();
        FloorRun f = c.floor(floor);
        if (!f.rolls.isEmpty()) throw new IllegalStateException("Hãy chọn Thẻ Quyết Đấu trước.");
        if (level < 0 || level >= LEVELS) throw new IllegalArgumentException("Không có địa điểm này.");
        if (f.won(level)) throw new IllegalStateException("Thủ vệ ải này đã bị đánh bại, cài lại tầng này mới được khiêu chiến lại");
        Floor spec = catalog.floor(floor);
        Grade grade = spec.grades().get(f.grade);
        Level lv = grade.levels().get(level);
        Helper helper = spec.helpers().stream().filter(h -> h.heroId() == f.helper).findFirst().orElse(null);
        List<BattleReportDto> reports = new ArrayList<>();
        List<UsedHero> used = new ArrayList<>();
        int points = 0;
        int rounds = 0;
        int deaths = 0;
        boolean victory = true;
        List<CombatTeamBuilderService.TeamBuild> teams = new ArrayList<>();
        for (int i = 0; i < lv.teams().size(); i++) {
            if (i >= c.run.teams.size()) throw new IllegalArgumentException("Chưa bày trận đội " + (i + 1));
            teams.add(build(c.p, c.run.teams.get(i), lv.stars().get(i), helper, f.cards, used));
        }
        for (int i = 0; i < teams.size() && victory; i++) {
            BattleReportDto sim = battles.fightWithTeam(teams.get(i), "Chưa bày trận", lv.teams().get(i), catalog.book()::monster, catalog.book()::skill, floor,
                    "DUELKING_" + floor + "_" + level + "_" + i, lv.name() + (teams.size() > 1 ? " - Đội " + (i + 1) : ""), FIGHT_GROUND, false, System.nanoTime(), ROUNDS,
                    u -> f.buffs.forEach(id -> u.boostStat(catalog.buff(id).attr(), catalog.buff(id).value())));
            reports.add(sim);
            victory = sim.victory();
            int dead = (int) teams.get(i).units().stream().filter(u -> !u.isAlive()).count();
            rounds += sim.totalRounds();
            deaths += dead;
            points += Math.max(0, lv.base().get(i) - lv.round().get(i) * sim.totalRounds() - lv.death().get(i) * dead);
        }
        List<GrantedItem> award = List.of();
        boolean clearedNow = false;
        if (victory) {
            f.done |= 1 << level;
            f.points[level] = points;
            f.used = used;
            if (f.done == (1 << LEVELS) - 1) {
                if (f.score() > f.best) {
                    f.best = f.score();
                    f.bestHeroes = used;
                    f.bestBuffs = new ArrayList<>(f.buffs);
                }
                if (!f.cleared) {
                    f.cleared = true;
                    clearedNow = true;
                    award = items.grant(c.p, items.roll(spec.dropId(), rng));
                    c.unlock();
                    if (missionService != null) missionService.recordMaxProgress(c.p.getId(), MISSION_FLOOR, floor);
                }
            } else {
                f.buffs.add(pick(grade.random()));
                if (f.cards.size() < CARDS) {
                    List<int[]> pool = new ArrayList<>(spec.cards());
                    for (int i = 0; i < 2; i++) {
                        int id = pick(pool);
                        f.rolls.add(id);
                        pool.removeIf(x -> x[0] == id);
                    }
                }
            }
            if (missionService != null) missionService.recordProgress(c.p.getId(), MISSION_WIN, 1);
        } else points = 0;
        c.save();
        return new FightDto(victory, points, rounds, deaths, clearedNow, reports, award, view(c));
    }

    private int pick(List<int[]> weighted) {
        ToIntFunction<int[]> w = x -> x[1];
        int n = rng.nextInt(weighted.stream().mapToInt(w).sum());
        for (int[] x : weighted) if ((n -= x[1]) < 0) return x[0];
        throw new IllegalStateException();
    }

    @Transactional
    public DuelKingDto chooseCard(int floor, int index) {
        Ctx c = playing();
        FloorRun f = c.floor(floor);
        if (index < 0 || index >= f.rolls.size()) throw new IllegalArgumentException("Không có Thẻ Quyết Đấu để chọn.");
        f.cards.add(f.rolls.get(index));
        f.rolls = new ArrayList<>();
        c.save();
        return view(c);
    }

    /** Cài lại tầng: địch ta về trạng thái ban đầu, giữ điểm cao nhất, thưởng vượt ải và tướng trợ chiến chọn lại. */
    @Transactional
    public DuelKingDto reset(int floor) {
        Ctx c = playing();
        FloorRun f = c.floor(floor);
        f.done = 0;
        f.points = new int[LEVELS];
        f.cards = new ArrayList<>();
        f.rolls = new ArrayList<>();
        f.helper = 0;
        f.buffs = new ArrayList<>(List.of(catalog.floor(floor).grades().get(f.grade).fixed()));
        c.save();
        return view(c);
    }

    public List<HeroDto> helpers(int floor) {
        if (floor < 1 || floor > catalog.floors().size()) throw new IllegalArgumentException("Tầng này chưa mở.");
        return catalog.floor(floor).helpers().stream().filter(h -> heroCatalog.contains(h.heroId()) && heroCatalog.getHero(h.heroId()).path("race").asInt() != CHAOS_RACE)
                .sorted(Comparator.comparingInt(Helper::stars).reversed().thenComparingInt(h -> -heroCatalog.getHero(h.heroId()).path("race").asInt())).map(this::heroDto).toList();
    }

    @Transactional
    public DuelKingDto chooseHelper(int floor, int heroId) {
        Ctx c = playing();
        FloorRun f = c.floor(floor);
        if (f.helper != 0) throw new IllegalStateException("Tầng này đã chọn anh hùng trợ chiến.");
        if (catalog.floor(floor).helpers().stream().noneMatch(h -> h.heroId() == heroId) || !heroCatalog.contains(heroId)) throw new IllegalArgumentException("Không có anh hùng trợ chiến này.");
        f.helper = heroId;
        c.save();
        return view(c);
    }

    private int autoTo(Run run) {
        int last = run.last.size();
        return last >= catalog.autoFrom() && run.floors.size() <= last - catalog.autoBack() && run.floors.stream().noneMatch(f -> f.done != 0) ? last - catalog.autoBack() : 0;
    }

    /** DUELKING_AUTO: vượt thẳng các tầng thấp hơn kỷ lục tuần trước 1 tầng, điểm lấy theo tuần trước. */
    @Transactional
    public AutoDto auto() {
        Ctx c = playing();
        int to = autoTo(c.run);
        if (to <= 0) throw new IllegalStateException("Không có tầng nào để càn quét.");
        List<OriginalDropService.ItemStack> loot = new ArrayList<>();
        for (int i = 1; i <= to; i++) {
            FloorRun f = c.floor(i);
            if (f.cleared) continue;
            f.cleared = true;
            f.done = (1 << LEVELS) - 1;
            f.best = c.run.last.get(i - 1);
            f.points[0] = f.best;
            loot.addAll(items.roll(catalog.floor(i).dropId(), rng));
            c.unlock();
        }
        List<GrantedItem> award = items.grant(c.p, loot);
        if (missionService != null) missionService.recordMaxProgress(c.p.getId(), MISSION_FLOOR, to);
        c.save();
        return new AutoDto(award, view(c));
    }

    // ------------------------------------------------------------------ bảng xếp hạng

    public List<RewardRow> rankRewards() {
        return catalog.ranks().stream().map(r -> new RewardRow(r.from(), r.to(), items.preview(r.dropId()))).toList();
    }

    public List<List<ItemDto>> floorRewards() { return catalog.floors().stream().map(f -> items.preview(f.dropId())).toList(); }

    private record Scored(OriginalModeRun row, FloorRun floor) { }

    private List<Scored> scoredFloor(int floor) {
        return runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week().day(), 0).stream()
                .map(r -> new Scored(r, java.util.Optional.ofNullable(store.read(r, Run.class)).filter(x -> x.floors.size() >= floor).map(x -> x.floors.get(floor - 1)).orElse(null)))
                .filter(s -> s.floor() != null && s.floor().best > 0).sorted(Comparator.comparingInt((Scored s) -> s.floor().best).reversed()).toList();
    }

    @Transactional
    public List<FloorRankRow> floorRank(int floor) {
        long me = bootstrap.getOrCreateDefaultPlayer().getId();
        List<Scored> rows = scoredFloor(floor);
        List<FloorRankRow> out = new ArrayList<>();
        for (int i = 0; i < rows.size() && i < 100; i++) {
            Scored s = rows.get(i);
            PlayerProfile p = playerRepo.findById(s.row().getPlayerId()).orElse(null);
            if (p == null) continue;
            out.add(new FloorRankRow(ranks.row(p, i + 1, s.floor().best, p.getId() == me),
                    s.floor().bestHeroes.stream().map(u -> heroDto(new Helper(u.hero(), levelOfStar(u.stars()), u.stars(), 0), u.helper())).toList(),
                    s.floor().bestBuffs.stream().map(b -> catalog.buff(b).text()).toList()));
        }
        return out;
    }

    // ------------------------------------------------------------------ dữ liệu màn hình

    private HeroDto heroDto(Helper h) { return heroDto(h, true); }

    private HeroDto heroDto(Helper h, boolean helper) {
        var json = heroCatalog.getHero(h.heroId());
        return new HeroDto(h.heroId(), json.path("originalName").asText(), json.path("modelId").asText(), json.path("quality").asInt(), json.path("race").asInt(), h.stars(), h.level(),
                json.path("type").asInt(), helper);
    }

    private CardDto cardDto(int itemId) {
        CardSpec c = cardCatalog.cardByItemId(itemId);
        var sk = c.skills().stream().filter(s -> s.kind() == 1).findFirst().orElse(c.skills().get(0));
        return new CardDto(itemId, c.name(), c.icon(), c.quality(), c.star(), c.itemDescribe(), sk.name(), sk.icon(), sk.level(), c.quality());
    }

    private DuelKingDto view(Ctx c) {
        List<FloorDto> floors = new ArrayList<>();
        for (int n = 1; n <= c.run.floors.size(); n++) {
            FloorRun f = c.run.floors.get(n - 1);
            Floor spec = catalog.floor(n);
            List<LevelDto> levels = new ArrayList<>();
            for (int i = 0; i < LEVELS; i++) {
                Level l = spec.grades().get(f.grade).levels().get(i);
                levels.add(new LevelDto(i, l.name(), l.race(), f.won(i), f.points[i], l.stars().stream().mapToInt(Integer::intValue).max().orElse(0),
                        l.teams().stream().map(t -> new FoeTeamDto(catalog.book().power(t), t.stream().map(s -> catalog.book().monster(s.monsterId()))
                                .map(m -> new FoeDto(String.valueOf(m.shapeId()), m.quality(), m.race(), m.star(), m.level())).toList())).toList()));
            }
            int rank = 0;
            if (f.best > 0) {
                List<Scored> rows = scoredFloor(n);
                for (int i = 0; i < rows.size(); i++) if (rows.get(i).row().getPlayerId().equals(c.p.getId())) rank = i + 1;
            }
            floors.add(new FloorDto(n, levels, f.buffs.stream().map(b -> catalog.buff(b).text()).toList(), f.cards.stream().map(this::cardDto).toList(), f.rolls.stream().map(this::cardDto).toList(),
                    spec.helpers().stream().filter(h -> h.heroId() == f.helper).findFirst().map(this::heroDto).orElse(null), f.cleared, f.score(), f.best, rank, items.preview(spec.dropId())));
        }
        ModeWeek w = week();
        return new DuelKingDto(true, "", w.running(), w.secondsLeft(), catalog.floors().size(), autoTo(c.run), c.run.last.size(), floors, c.run.teams);
    }
}
