package com.academy.arena.service;

import com.academy.arena.domain.catalog.ModeGoods;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalConquerCatalog;
import com.academy.arena.domain.catalog.OriginalConquerCatalog.CellDef;
import com.academy.arena.domain.catalog.OriginalConquerCatalog.Chip;
import com.academy.arena.domain.catalog.OriginalConquerCatalog.Floor;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.ModeItemService.GoodsDto;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.service.RivalSquadService.HeroDto;
import com.academy.arena.service.RivalSquadService.Squad;
import com.academy.arena.service.RivalSquadService.SquadHero;
import com.academy.arena.service.RunTeamService.Member;
import com.academy.arena.service.RunTeamService.RunTeam;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Random;
import java.util.stream.Collectors;

/**
 * Xâm Lược Xeno (UIChampion*.lua, Luật 19): bản đồ 3 tầng × 19 ô, cài lại mỗi 48 giờ; HP tướng giữ nguyên trong cả kỳ,
 * đánh Thủ Vệ nhận Chip Khuếch Đại chỉ có tác dụng trong Xeno. Quy ước Q53.
 */
@Service
public class OriginalConquerService {

    static final String MODE = "CONQUER";
    /** TAB_FightGround[3002]: 20 hiệp. */
    private static final int FIGHT_GROUND = 3002;
    private static final int ROUNDS = 20;
    /** Đá HP; TAB_Describe[1876]: hồi đầy, hồi sinh tất cả và trận sau +30% công. */
    private static final int STONE = 1016;
    private static final double STONE_ATK = 0.30;
    /** UIChampionSpriteBag: tướng ra trận phải từ cấp 20. */
    private static final int MIN_HERO_LEVEL = 20;
    private static final int PERIOD_DAYS = 2;
    private static final int MEDAL = 8010;
    private static final int GOLD = 8001;
    private static final int GEMS = 8002;

    /** Trạng thái ô như bản gốc. */
    static final int SHOWN = 0;
    static final int BROKEN = 1;
    static final int SELECTABLE = 2;
    static final int OCCUPIED = 3;

    // ------------------------------------------------------------------ dữ liệu lưu

    public record Hire(int id, SquadHero hero, double scale, long power) { }

    public static class Cell {
        public int id;
        public int state;
        public int type;
        public int config;
        public int chipKind;
        public List<Integer> chips = new ArrayList<>();
        public Squad rival;
        public List<Hire> offers = new ArrayList<>();
        /** Vị trí trong danh sách hàng của catalog. */
        public List<Integer> goods = new ArrayList<>();
        public List<Integer> bought = new ArrayList<>();
        public int bossLevel;
        public double bossHp = 1.0;
    }

    public static class Lineup {
        public String pattern = FormationPattern.APK_RING_WIND.name();
        /** Id tướng của mình, số âm là tướng thuê. */
        public List<Long> slots = new ArrayList<>(Collections.nCopies(5, null));
        public Long relief;
    }

    public static class Run {
        public int floor;
        public boolean boxOpen;
        public boolean auto;
        public boolean entered;
        /** Số tầng đã mở rương trong kỳ. */
        public int cleared;
        public int lastFloor;
        public int lastCleared;
        public boolean lastAuto;
        public long gold;
        public long medal;
        public boolean rage;
        public List<Cell> cells = new ArrayList<>();
        public Map<Long, Double> hp = new HashMap<>();
        public List<Hire> hires = new ArrayList<>();
        public List<Integer> chips = new ArrayList<>();
        public Lineup lineup;

        int difficulty() { return floor / 100; }
        int layer() { return floor % 100; }
        public Cell cell(int id) { return cells.get(id - 1); }
        double hpOf(long id) { return hp.getOrDefault(id, 1.0); }
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    public record ChipDto(int id, String name, String desc, int quality, int pic, List<Integer> nature) { }

    public record HireDto(int id, HeroDto hero, long power) { }

    /** ratio: % lực chiến phe ta dùng để tính đội Thủ Vệ. bossMonster chỉ có ở hang Thủ Lĩnh. */
    public record CellDto(int id, int row, int state, int type, int icon, long power, int ratio, String name, String headModel, List<HeroDto> heroes,
                          int bossCell, int bossLevel, int bossHp, List<ItemDto> reward, int chipKind, List<ChipDto> chips, List<HireDto> offers, List<GoodsDto> goods) { }

    /** id âm là tướng thuê. */
    public record MyHeroDto(long id, long originalHeroId, String name, String modelId, int quality, int race, int type, int stars, int level, long power,
                            boolean leased, int hpPercent, boolean dead) { }

    public record LineupDto(String pattern, List<Long> slots, Long relief) { }

    public record ConquerDto(boolean open, String openText, int floor, String difficulty, int difficultyLevel, long secondsLeft, boolean boxOpen, long gold, long medal,
                             List<CellDto> cells, List<ChipDto> chips, List<MyHeroDto> heroes, LineupDto lineup, boolean rage, long stones,
                             boolean canSweep, int sweepCost, int sweepVip, String lastDifficulty, int lastLayer, boolean lastAuto, long periodKey) { }

    public record StepDto(Boolean victory, BattleReportDto battle, List<GrantedItem> award, ConquerDto conquer) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalConquerCatalog catalog;
    private final ModeItemService items;
    private final OriginalRewardService rewards;
    private final CombatTeamBuilderService teamBuilder;
    private final CombatEngineService combatEngine;
    private final OriginalMonsterBattleService battles;
    private final RunTeamService runTeams;
    private final RivalSquadService squads;
    private final ModeRunStore store;
    private final WelfareService welfare;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalConquerService(PlayerBootstrapService bootstrap, OriginalHeroInstanceRepository heroRepo,
                                  OriginalHeroCatalog heroCatalog, OriginalConquerCatalog catalog, ModeItemService items,
                                  OriginalRewardService rewards, CombatTeamBuilderService teamBuilder, CombatEngineService combatEngine,
                                  OriginalMonsterBattleService battles, RunTeamService runTeams, RivalSquadService squads, ModeRunStore store,
                                  WelfareService welfare) {
        this.bootstrap = bootstrap;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.catalog = catalog;
        this.items = items;
        this.rewards = rewards;
        this.teamBuilder = teamBuilder;
        this.combatEngine = combatEngine;
        this.battles = battles;
        this.runTeams = runTeams;
        this.squads = squads;
        this.store = store;
        this.welfare = welfare;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ kỳ 48 giờ

    private long period() {
        long day = GameTime.today(clock).toEpochDay();
        return day - Math.floorMod(day, PERIOD_DAYS);
    }

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;
        /** Tướng từ cấp 20, mạnh nhất trước. */
        final List<OriginalHeroInstance> heroes;

        Ctx(PlayerProfile p) {
            this.p = p;
            heroes = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                    .filter(h -> h.getLevel() >= MIN_HERO_LEVEL && heroCatalog.getHero(h.getOriginalHeroId()).path("playable").asBoolean(false))
                    .sorted(Comparator.comparingInt((OriginalHeroInstance h) -> h.getStars() * 40 + h.getLevel()).reversed()).toList();
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            if (old != null && row.getPeriodDay() == period()) {
                run = old;
                return;
            }
            run = new Run();
            run.floor = nextDifficulty(old) * 100 + 1;
            if (old != null) {
                run.lastFloor = old.floor;
                run.lastCleared = old.cleared;
                run.lastAuto = old.auto;
                run.lineup = old.lineup;
            }
            drawFloor(this);
            save();
        }

        void save() { store.save(row, period(), run); }
    }

    /** Luật 19: vượt 3 tầng thì tăng một mốc, chưa vượt tầng 1 thì giảm một mốc, càn quét giữ nguyên; kỳ không vào thì giữ nguyên. */
    private int nextDifficulty(Run old) {
        if (old == null) return 1;
        int d = old.difficulty();
        if (old.auto || !old.entered) return d;
        return old.cleared >= 3 ? Math.min(catalog.maxDifficulty(), d + 1) : old.cleared == 0 ? Math.max(1, d - 1) : d;
    }

    private Ctx load() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        return new Ctx(p);
    }

    private String openText() { return "Cấp " + catalog.openLevel() + " mở"; }

    /** Dựng 19 ô của tầng: mỗi ô bốc một sự kiện trong TAB_ConquerMap.u_Content. */
    private void drawFloor(Ctx c) {
        Run run = c.run;
        Floor floor = catalog.floor(run.floor);
        long myPower = basePower(c);
        run.cells = new ArrayList<>();
        run.boxOpen = false;
        List<Cell> rivals = new ArrayList<>();
        for (int i = 1; i <= catalog.cellCount(); i++) {
            List<Integer> options = floor.cells().get(i - 1);
            CellDef def = catalog.cell(options.get(rng.nextInt(options.size())));
            Cell cell = new Cell();
            cell.id = i;
            cell.type = def.type();
            cell.config = def.id();
            switch (def.type()) {
                case OriginalConquerCatalog.RIVAL -> rivals.add(cell);
                case OriginalConquerCatalog.HIRE -> cell.offers = offers(c, def);
                case OriginalConquerCatalog.SHOP -> cell.goods = ModeItemService.rollGoods(catalog.goods(), rng);
                case OriginalConquerCatalog.CAVE -> cell.bossLevel = def.level() + averageLevel(c);
                default -> { }
            }
            run.cells.add(cell);
        }
        int stars = c.heroes.isEmpty() ? 5 : c.heroes.get(0).getStars();
        List<Squad> built = squads.create(c.p, rivals.stream().map(r -> Math.max(1L, Math.round(myPower * catalog.cell(r.config).power()))).toList(),
                averageLevel(c), stars, rng);
        for (int i = 0; i < rivals.size(); i++) rivals.get(i).rival = built.get(i);
        occupy(run, run.cell(1));
    }

    private int averageLevel(Ctx c) {
        return (int) Math.max(1, Math.round(c.heroes.stream().limit(5).mapToInt(OriginalHeroInstance::getLevel).average().orElse(MIN_HERO_LEVEL)));
    }

    /** Lực chiến phe ta: đội 5 tướng mạnh nhất, tính ở đầu mỗi tầng. */
    private long basePower(Ctx c) {
        List<Long> top = new ArrayList<>();
        java.util.Set<Long> seen = new java.util.HashSet<>();
        for (OriginalHeroInstance h : c.heroes) if (top.size() < 5 && seen.add(h.getOriginalHeroId())) top.add(h.getId());
        if (top.isEmpty()) return 1000L;
        while (top.size() < 5) top.add(null);
        return Math.max(1L, teamBuilder.buildOriginalPreviewTeam(c.p, top, FormationPattern.APK_RING_WIND).totalPower());
    }

    /** TAB_ConquerEmploy.u_Employ là thứ hạng: tướng thuê ngang cấp, sao và lực chiến với tướng mạnh thứ N của mình. */
    private List<Hire> offers(Ctx c, CellDef def) {
        List<Hire> out = new ArrayList<>();
        List<Long> pool = new ArrayList<>(squads.playable());
        Collections.shuffle(pool, rng);
        for (int i = 0; i < def.hire().size() && i < pool.size(); i++) {
            OriginalHeroInstance like = c.heroes.isEmpty() ? null : c.heroes.get(Math.min(def.hire().get(i), c.heroes.size()) - 1);
            long hero = pool.get(i);
            SquadHero h = new SquadHero(hero, 0, like == null ? MIN_HERO_LEVEL : like.getLevel(), squads.clampStars(hero, like == null ? 5 : like.getStars()),
                    like == null ? 0 : like.getBreakthrough(), 1.0);
            long natural = squads.unit(h, 1.0, null, true).getCombatPower();
            long target = like == null ? natural : Math.max(natural, powerOf(c.p, like.getId()));
            out.add(new Hire(i + 1, h, (double) target / Math.max(1L, natural), target));
        }
        return out;
    }

    private long powerOf(PlayerProfile p, long heroId) {
        var team = teamBuilder.buildOriginalPreviewTeam(p, Arrays.asList(null, null, heroId, null, null), FormationPattern.APK_RING_WIND);
        return team.units().isEmpty() ? 0L : team.units().get(0).getCombatPower();
    }

    // ------------------------------------------------------------------ đi trên bản đồ

    /** Đứng vào ô: ô cũ và các ô khác cùng hàng vỡ, mở các ô kề của hàng sau. */
    private void occupy(Run run, Cell cell) {
        claimRow(run, cell);
        run.cells.stream().filter(x -> x.state == OCCUPIED).forEach(x -> x.state = BROKEN);
        cell.state = OCCUPIED;
        cell.type = OriginalConquerCatalog.EMPTY;
        for (int next : catalog.point(cell.id).next()) if (run.cell(next).state == SHOWN) run.cell(next).state = SELECTABLE;
    }

    private void claimRow(Run run, Cell cell) {
        int row = catalog.point(cell.id).row();
        for (Cell x : run.cells) if (x != cell && catalog.point(x.id).row() == row) x.state = BROKEN;
    }

    private static Cell pick(Ctx c, int cellId, int... types) {
        if (cellId < 1 || cellId > c.run.cells.size()) throw new IllegalArgumentException("Ô không hợp lệ.");
        Cell cell = c.run.cell(cellId);
        if (cell.state != SELECTABLE || Arrays.stream(types).noneMatch(t -> t == cell.type)) throw new IllegalStateException("Không thể đi tới ô này.");
        return cell;
    }

    private ConquerDto done(Ctx c) {
        c.run.entered = true;
        c.save();
        return view(c);
    }

    @Transactional
    public ConquerDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) {
            return new ConquerDto(false, openText(), 0, "", 0, 0, false, 0, 0, List.of(), List.of(), List.of(), null, false, 0, false, 0, 0, "", 0, false, 0);
        }
        return view(new Ctx(p));
    }

    @Transactional
    public ConquerDto saveLineup(OriginalHeroFormationUpdateRequest req) {
        Ctx c = load();
        Lineup l = new Lineup();
        l.pattern = FormationPattern.valueOf(req.pattern().name()).name();
        java.util.Set<Long> seen = new java.util.HashSet<>();
        for (var s : req.slots()) {
            Long id = s.originalHeroInstanceId();
            if (id == null || s.slotIndex() < 0 || s.slotIndex() >= 5) continue;
            if (!seen.add(id) || !usable(c, id)) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
            l.slots.set(s.slotIndex(), id);
        }
        Long relief = req.reliefOriginalHeroInstanceId();
        if (relief != null && relief > 0 && runTeams.reliefOpen(c.p) && usable(c, relief) && seen.add(relief)) l.relief = relief;
        if (l.slots.stream().allMatch(Objects::isNull)) throw new IllegalArgumentException("Chưa bày trận");
        c.run.lineup = l;
        c.save();
        return view(c);
    }

    private static boolean usable(Ctx c, long id) {
        return id < 0 ? c.run.hires.stream().anyMatch(h -> h.id() == -id) : c.heroes.stream().anyMatch(h -> h.getId() == id);
    }

    /** Đội đang lưu của Xeno; chưa lưu thì lấy đội mạnh nhất. */
    private Lineup lineupOf(Ctx c) {
        if (c.run.lineup != null && c.run.lineup.slots.stream().anyMatch(id -> id != null && usable(c, id))) return c.run.lineup;
        Lineup l = new Lineup();
        java.util.Set<Long> seen = new java.util.HashSet<>();
        int i = 0;
        for (OriginalHeroInstance h : c.heroes) {
            if (i >= 5) break;
            if (c.run.hpOf(h.getId()) > 0 && seen.add(h.getOriginalHeroId())) l.slots.set(i++, h.getId());
        }
        return l;
    }

    /** CONQUER_CHALLENGE: đánh Thủ Vệ hoặc Thủ Lĩnh trong hang. */
    @Transactional
    public StepDto challenge(int cellId) {
        Ctx c = load();
        Run run = c.run;
        Cell cell = pick(c, cellId, OriginalConquerCatalog.RIVAL, OriginalConquerCatalog.CAVE);
        Lineup l = lineupOf(c);
        List<Member> members = new ArrayList<>();
        for (int i = 0; i < 5; i++) {
            Long id = l.slots.get(i);
            if (id != null && usable(c, id)) members.add(new Member(i, id, id < 0 ? RunTeamService.GUEST : null, run.hpOf(id), 0, 0));
        }
        if (l.relief != null && usable(c, l.relief)) members.add(new Member(RunTeamService.RELIEF, l.relief, null, run.hpOf(l.relief), 0, 0));
        RunTeam team = new RunTeam(l.pattern, members);
        if (!team.anyAlive()) throw new IllegalStateException("Cần ít nhất 1 Anh Hùng ra trận");
        FormationPattern pattern = FormationPattern.valueOf(l.pattern);
        RunTeamService.Built built = runTeams.build(c.p, team, m -> {
            Hire h = run.hires.stream().filter(x -> x.id() == -m.heroId()).findFirst().orElse(null);
            if (h == null) return null;
            SquadHero s = h.hero();
            return squads.unit(new SquadHero(s.heroId(), pattern.getGridCellForSlot(m.slot()), s.level(), s.stars(), s.breakthrough(), 1.0), h.scale(), null, true);
        });
        RunRelicKit.apply(built.all(), run.chips.stream().map(id -> catalog.chip(id).relic()).toList());
        if (run.rage) built.all().forEach(u -> u.boostStat(3, STONE_ATK));
        run.rage = false;

        CellDef def = catalog.cell(cell.config);
        BattleReportDto sim = cell.type == OriginalConquerCatalog.CAVE ? fightBoss(cell, built, run) : fightRival(cell, built, run);
        for (Member m : built.after().members()) run.hp.put(m.heroId(), m.hpPct());
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            award = grant(c, items.roll(def.dropId(), rng));
            if (cell.type == OriginalConquerCatalog.CAVE) {
                occupy(run, cell);
            } else {
                claimRow(run, cell);
                cell.rival = null;
                cell.chipKind = def.chipKind();
                cell.chips = rollChips(run, def.pool());
                cell.type = OriginalConquerCatalog.CHIP;
                if (cell.chips.isEmpty()) occupy(run, cell);
            }
        }
        return new StepDto(sim.victory(), sim, award, done(c));
    }

    private BattleReportDto fightRival(Cell cell, RunTeamService.Built built, Run run) {
        RivalSquadService.Built foe = squads.build(cell.rival);
        BattleReportDto sim = combatEngine.simulateBattle(cell.id, "XENO_" + run.floor + "_" + cell.id, title(run) + " vs " + cell.rival.name(),
                "fightground_" + FIGHT_GROUND, built.team().units(), foe.units(), built.team().aura(), foe.aura(), System.nanoTime(),
                CombatEngineService.SideLoadout.of(built.team()), CombatEngineService.SideLoadout.NONE, ROUNDS);
        cell.rival = squads.after(cell.rival, foe.units());
        return sim;
    }

    private BattleReportDto fightBoss(Cell cell, RunTeamService.Built built, Run run) {
        int[] boss = catalog.boss(cell.bossLevel);
        List<CombatUnit> foes = new ArrayList<>();
        BattleReportDto sim = battles.fightWithTeam(built.team(), "Chưa bày trận", List.of(new MonsterSpawn(boss[0], boss[1])), catalog.book()::monster,
                catalog.book()::skill, cell.id, "XENO_" + run.floor + "_" + cell.id, title(run) + " vs " + catalog.bossName(), FIGHT_GROUND, true,
                System.nanoTime(), ROUNDS, u -> {
                    u.carryIn(cell.bossHp, 0, 0);
                    foes.add(u);
                });
        cell.bossHp = RivalSquadService.hpOf(foes.get(0));
        return sim;
    }

    private String title(Run run) { return "Xâm Lược Xeno " + catalog.floor(run.floor).show() + "-" + run.layer(); }

    /** 3 chip khác nhau theo tỉ lệ, bỏ chip đã có. */
    private List<Integer> rollChips(Run run, List<Integer> pool) {
        List<Integer> left = new ArrayList<>(pool);
        left.removeAll(run.chips);
        List<Integer> out = new ArrayList<>();
        while (out.size() < 3 && !left.isEmpty()) {
            Integer id = ModeItemService.weighted(left, x -> catalog.chip(x).weight(), rng);
            left.remove(id);
            out.add(id);
        }
        return out;
    }

    private List<GrantedItem> grant(Ctx c, List<ItemStack> loot) {
        for (ItemStack s : loot) {
            if (s.itemId() == GOLD) c.run.gold += s.count();
            if (s.itemId() == MEDAL) c.run.medal += s.count();
        }
        return items.grant(c.p, loot);
    }

    @Transactional
    public ConquerDto chooseChip(int cellId, int chipId) {
        Ctx c = load();
        Cell cell = pick(c, cellId, OriginalConquerCatalog.CHIP);
        if (!cell.chips.contains(chipId)) throw new IllegalArgumentException("Không có Chip này để chọn.");
        c.run.chips.add(chipId);
        cell.chips = new ArrayList<>();
        occupy(c.run, cell);
        return done(c);
    }

    @Transactional
    public ConquerDto hire(int cellId, int offerId) {
        Ctx c = load();
        Cell cell = pick(c, cellId, OriginalConquerCatalog.HIRE);
        Hire h = cell.offers.stream().filter(x -> x.id() == offerId).findFirst().orElseThrow(() -> new IllegalArgumentException("Không có Anh Hùng này."));
        c.run.hires.add(new Hire(c.run.hires.size() + 1, h.hero(), h.scale(), h.power()));
        cell.offers = new ArrayList<>();
        occupy(c.run, cell);
        return done(c);
    }

    private List<Long> allHeroIds(Ctx c) {
        List<Long> ids = new ArrayList<>(c.heroes.stream().map(OriginalHeroInstance::getId).toList());
        c.run.hires.forEach(h -> ids.add((long) -h.id()));
        return ids;
    }

    /** CONQUER_WATER: mọi tướng còn sống hồi HP (TAB_GlobleValue[10046]). */
    @Transactional
    public ConquerDto fountain(int cellId) {
        Ctx c = load();
        Cell cell = pick(c, cellId, OriginalConquerCatalog.FOUNTAIN);
        c.run.hp.replaceAll((id, hp) -> hp > 0 ? Math.min(1.0, hp + catalog.fountain()) : hp);
        occupy(c.run, cell);
        return done(c);
    }

    /** CONQUER_RELIVE: hồi sinh ngẫu nhiên một tướng với 70% HP, không có ai gục thì hồi đầy cho tướng thấp HP nhất. */
    @Transactional
    public ConquerDto revive(int cellId) {
        Ctx c = load();
        Cell cell = pick(c, cellId, OriginalConquerCatalog.REVIVE);
        List<Long> ids = allHeroIds(c);
        List<Long> dead = ids.stream().filter(id -> c.run.hpOf(id) <= 0).toList();
        if (!dead.isEmpty()) {
            c.run.hp.put(dead.get(rng.nextInt(dead.size())), catalog.revive());
        } else {
            ids.stream().min(Comparator.comparingDouble(c.run::hpOf)).ifPresent(id -> c.run.hp.put(id, 1.0));
        }
        occupy(c.run, cell);
        return done(c);
    }

    /** CONQUER_BUY: mua rồi thì không chọn được đường khác; mỗi ô hàng mua một lần. */
    @Transactional
    public StepDto buy(int cellId, int position) {
        Ctx c = load();
        Cell cell = pick(c, cellId, OriginalConquerCatalog.SHOP);
        if (position < 0 || position >= cell.goods.size() || cell.bought.contains(position)) throw new IllegalStateException("Vật phẩm đã bán hết.");
        ModeGoods g = catalog.goods().get(cell.goods.get(position));
        items.pay(c.p, g.costId(), g.price());
        cell.bought.add(position);
        claimRow(c.run, cell);
        List<GrantedItem> award = items.grant(c.p, List.of(new ItemStack(g.itemId(), g.count())));
        return new StepDto(null, null, award, done(c));
    }

    @Transactional
    public ConquerDto leaveShop(int cellId) {
        Ctx c = load();
        occupy(c.run, pick(c, cellId, OriginalConquerCatalog.SHOP));
        return done(c);
    }

    @Transactional
    public StepDto openBox() {
        Ctx c = load();
        Run run = c.run;
        if (run.cell(catalog.cellCount()).state != OCCUPIED || run.boxOpen) throw new IllegalStateException("Chưa có rương để mở.");
        run.boxOpen = true;
        run.cleared = run.layer();
        List<GrantedItem> award = grant(c, items.roll(catalog.floor(run.floor).dropId(), rng));
        return new StepDto(null, null, award, done(c));
    }

    @Transactional
    public ConquerDto nextFloor() {
        Ctx c = load();
        if (!c.run.boxOpen || c.run.layer() >= 3) throw new IllegalStateException("Chưa mở được tầng tiếp theo.");
        c.run.floor++;
        drawFloor(c);
        return done(c);
    }

    /** CONQUER_USEITEM: Đá HP. */
    @Transactional
    public ConquerDto useStone() {
        Ctx c = load();
        if (rewards.stackCount(c.p.getId(), STONE) <= 0) throw new IllegalStateException("Đá HP không đủ");
        rewards.addStack(c.p.getId(), STONE, -1);
        c.run.hp.clear();
        c.run.rage = true;
        return done(c);
    }

    /** CONQUER_AUTO_CHALLENGE: chỉ dùng khi chưa bắt đầu khám phá, nhận toàn bộ thưởng 3 tầng. */
    @Transactional
    public StepDto sweep() {
        Ctx c = load();
        Run run = c.run;
        if (welfare.getVipPerks(c.p.getId()).vipLevel() < catalog.sweepVip()) throw new IllegalStateException("Cấp VIP bạn không đủ");
        if (run.entered) throw new IllegalStateException("Chỉ càn quét được khi chưa bắt đầu khám phá.");
        var s = catalog.sweep(run.difficulty());
        items.pay(c.p, GEMS, s.cost());
        List<GrantedItem> award = grant(c, items.roll(s.dropId(), rng));
        run.floor = run.difficulty() * 100 + 3;
        run.cells.forEach(x -> x.state = BROKEN);
        run.cell(catalog.cellCount()).state = OCCUPIED;
        run.cell(catalog.cellCount()).type = OriginalConquerCatalog.EMPTY;
        run.boxOpen = true;
        run.auto = true;
        run.cleared = 3;
        return new StepDto(null, null, award, done(c));
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    private ConquerDto view(Ctx c) {
        Run run = c.run;
        ZonedDateTime end = java.time.LocalDate.ofEpochDay(period() + PERIOD_DAYS).atStartOfDay(GameTime.zone());
        List<MyHeroDto> heroes = new ArrayList<>();
        for (OriginalHeroInstance h : c.heroes) heroes.add(mine(h, c));
        for (Hire h : run.hires) {
            HeroDto d = squads.dto(h.hero());
            double hp = run.hpOf(-h.id());
            heroes.add(new MyHeroDto(-h.id(), d.originalHeroId(), d.name(), d.modelId(), d.quality(), d.race(),
                    heroCatalog.getHero(d.originalHeroId()).path("type").asInt(), d.stars(), d.level(), h.power(), true, (int) Math.ceil(hp * 100), hp <= 0));
        }
        Lineup l = lineupOf(c);
        Floor last = catalog.floor(run.lastFloor);
        var sweep = catalog.sweep(run.difficulty());
        return new ConquerDto(true, "", run.floor, catalog.floor(run.floor).show(), run.difficulty(),
                Math.max(0, Duration.between(clock.instant(), end.toInstant()).toSeconds()), run.boxOpen, run.gold, run.medal,
                run.cells.stream().map(this::cellDto).toList(), chipDtos(run.chips), heroes, new LineupDto(l.pattern, l.slots, l.relief), run.rage,
                rewards.stackCount(c.p.getId(), STONE), !run.entered && welfare.getVipPerks(c.p.getId()).vipLevel() >= catalog.sweepVip(), sweep.cost(),
                catalog.sweepVip(), last == null ? "" : last.show(), run.lastCleared, run.lastAuto, period());
    }

    private MyHeroDto mine(OriginalHeroInstance h, Ctx c) {
        var json = heroCatalog.getHero(h.getOriginalHeroId());
        double hp = c.run.hpOf(h.getId());
        return new MyHeroDto(h.getId(), h.getOriginalHeroId(), json.path("originalName").asText(), RunTeamService.modelOf(h, json), json.path("quality").asInt(),
                json.path("race").asInt(), json.path("type").asInt(), h.getStars(), h.getLevel(), 0, false, (int) Math.ceil(hp * 100), hp <= 0);
    }

    private List<ChipDto> chipDtos(List<Integer> ids) {
        return ids.stream().map(catalog::chip).filter(Objects::nonNull)
                .map(x -> new ChipDto(x.id(), x.name(), x.desc(), x.quality(), x.pic(), x.nature())).toList();
    }

    private CellDto cellDto(Cell x) {
        CellDef def = catalog.cell(x.config);
        boolean live = x.state == SHOWN || x.state == SELECTABLE;
        long power = 0;
        String name = "";
        String head = "";
        List<HeroDto> heroes = List.of();
        int bossCell = 0;
        if (live && x.rival != null) {
            power = x.rival.power();
            name = x.rival.name();
            head = x.rival.headModel();
            heroes = x.rival.heroes().stream().map(squads::dto).toList();
        } else if (live && x.type == OriginalConquerCatalog.CAVE) {
            int[] boss = catalog.boss(x.bossLevel);
            Monster m = catalog.book().monster(boss[0]);
            power = m.fightValue();
            name = catalog.bossName();
            head = String.valueOf(m.shapeId());
            bossCell = boss[1];
            heroes = List.of(new HeroDto(0, m.name(), head, m.quality(), m.race(), m.star(), m.level(), boss[1] - 1, (int) Math.ceil(x.bossHp * 100), x.bossHp <= 0));
        }
        List<GoodsDto> goods = new ArrayList<>();
        if (live && x.type == OriginalConquerCatalog.SHOP) {
            for (int i = 0; i < x.goods.size(); i++) {
                ModeGoods g = catalog.goods().get(x.goods.get(i));
                goods.add(items.goods(i, g, x.bought.contains(i)));
            }
        }
        return new CellDto(x.id, catalog.point(x.id).row(), x.state, x.type, def.icon(), power,
                x.type == OriginalConquerCatalog.CAVE ? 100 : (int) Math.round(def.power() * 100), name, head, heroes, bossCell, x.bossLevel, (int) Math.ceil(x.bossHp * 100),
                live ? items.preview(def.dropId()) : List.of(), x.chipKind, chipDtos(x.chips),
                x.offers.stream().map(h -> new HireDto(h.id(), squads.dto(h.hero()), h.power())).toList(), goods);
    }
}
