package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalOceanCatalog;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Boss;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Buff;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.BuffSkill;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Cell;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Limit;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Story;
import com.academy.arena.domain.catalog.OriginalOceanCatalog.Support;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.service.RunTeamService.Member;
import com.academy.arena.service.RunTeamService.RunTeam;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.IntStream;

/**
 * Suton Oshan (UIThreeWays*.lua, Luật 112): mỗi tháng 10 tầng, mỗi tầng qua đường giữa rồi mới tới Boss và hai đường bên;
 * trận chỉ tính vượt ải khi mọi tướng ra trận còn sống. Quy ước Q59.
 */
@Service
public class OriginalOceanService {

    static final String MODE = "OCEAN";
    /** TAB_FightGround[19000]: 10 hiệp. */
    private static final int FIGHT_GROUND = 19000;
    private static final int ROUNDS = 10;
    private static final int LEVELS = 4;
    private static final int MIDDLE = 2;
    private static final int CHAOS_RACE = 7;
    /** Luật 112 mục 4: tướng Hỗn Độn không bị giới hạn hệ nhưng không quá 2. */
    private static final int MAX_CHAOS = 2;
    /** Điểm xếp hạng = độ khó × 1000 + tổng sao; đủ 10 sao mới lên bảng. */
    private static final int DIFFICULTY_UNIT = 1000;
    static final int RANK_STARS = 10;

    /** slots: id tướng theo ô, {@link RunTeamService#GUEST} là JOJO trợ chiến (chỉ ở ải Boss), null là trống. */
    public record Lineup(String pattern, List<Long> slots, Long relief) { }

    public static class Module {
        /** Số ải đã vượt của từng đường 1..3. */
        public int[] roads = new int[3];
        public boolean bossWon;
        public int stars;
        /** Buff đã chọn lần gần nhất. */
        public List<Integer> buffs = new ArrayList<>();
    }

    public static class Run {
        public int difficulty;
        public List<Module> modules = new ArrayList<>();
        public int tries;
        /** Ngày gần nhất đã cộng lượt. */
        public long tryDay;
        public Lineup common;
        public Lineup boss;
    }

    public record FoeDto(String name, String modelId, int quality, int race, int stars, int level) { }

    /** state: 0 chưa mở, 1 đánh được, 2 đã vượt. */
    public record CellDto(int road, int level, String name, int state, String modelId) { }

    public record BuffSkillDto(int id, int star, String name, int icon, int quality, String text) { }

    public record BuffDto(int type, String group, String desc, List<BuffSkillDto> skills) { }

    public record ModuleDto(int module, String name, boolean open, boolean bossOpen, boolean bossWon, int stars, int maxStars, boolean done, List<CellDto> cells) { }

    public record OceanDto(boolean open, String openText, long secondsLeft, int difficulty, int totalStars, int tries, int maxTries, boolean unlimited, List<ModuleDto> modules, List<Story> story) { }

    public record GuestDto(int heroId, String name, String modelId, int quality, int race, int stars, int level, int type) { }

    public record StageDto(String name, String limit, long power, List<FoeDto> foes, List<ItemDto> reward, Lineup lineup, boolean canFight,
                           int maxBuffs, List<BuffDto> buffs, List<Integer> chosen, List<List<ItemDto>> starRewards, List<BuffSkillDto> bossSkills, GuestDto guest) { }

    /** allAlive: thắng nhưng có tướng gục thì không tính vượt ải. */
    public record FightDto(boolean passed, boolean allAlive, int stars, BattleReportDto battle, List<GrantedItem> award, OceanDto ocean) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalOceanCatalog catalog;
    private final OriginalArenaOpponentFactory heroFactory;
    private final RunTeamService runTeams;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final RankService ranks;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalOceanService(PlayerBootstrapService bootstrap, OriginalHeroInstanceRepository heroRepo, OriginalHeroCatalog heroCatalog, OriginalOceanCatalog catalog,
                                OriginalArenaOpponentFactory heroFactory, RunTeamService runTeams, OriginalMonsterBattleService battles, ModeRunStore store,
                                ModeItemService items, RankService ranks) {
        this.bootstrap = bootstrap;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.catalog = catalog;
        this.heroFactory = heroFactory;
        this.runTeams = runTeams;
        this.battles = battles;
        this.store = store;
        this.items = items;
        this.ranks = ranks;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    static long monthOf(LocalDate day) { return day.withDayOfMonth(1).toEpochDay(); }

    static int starsOfScore(long score) { return (int) (score % DIFFICULTY_UNIT); }

    private LocalDateTime now() { return LocalDateTime.now(clock.withZone(GameTime.zone())); }

    private boolean unlimited() {
        LocalDate today = now().toLocalDate();
        return today.lengthOfMonth() - today.getDayOfMonth() < catalog.freeDays();
    }

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;

        Ctx(PlayerProfile p) {
            this.p = p;
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            long today = now().toLocalDate().toEpochDay();
            boolean fresh = old == null || row.getPeriodDay() != monthOf(now().toLocalDate());
            run = fresh ? new Run() : old;
            if (fresh) {
                run.difficulty = catalog.difficultyOf(ranks.powerOf(p));
                run.modules.add(new Module());
                run.tries = catalog.daily();
                run.tryDay = today;
                if (old != null) {
                    run.common = old.common;
                    run.boss = old.boss;
                }
            } else if (run.tryDay < today) {
                run.tries = (int) Math.max(run.tries, Math.min(catalog.max(), run.tries + (today - run.tryDay) * catalog.daily()));
                run.tryDay = today;
            } else return;
            save();
        }

        Module module(int n) {
            if (n < 1 || n > run.modules.size()) throw new IllegalArgumentException("Tầng này chưa mở.");
            return run.modules.get(n - 1);
        }

        int stars() { return run.modules.stream().mapToInt(m -> m.stars).sum(); }

        void save() {
            long score = (long) run.difficulty * DIFFICULTY_UNIT + stars();
            if (score != row.getScore()) {
                row.setScore(score);
                row.setScoreAt(clock.millis());
            }
            store.save(row, monthOf(now().toLocalDate()), run);
        }
    }

    private Ctx playing() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        return new Ctx(p);
    }

    private String openText() { return "Cấp " + catalog.openLevel() + " mở"; }

    @Transactional
    public OceanDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) return new OceanDto(false, openText(), 0, 0, 0, 0, 0, false, List.of(), List.of());
        return view(new Ctx(p));
    }

    // ------------------------------------------------------------------ ải

    /** 0 chưa mở, 1 đánh được, 2 đã vượt; hai đường bên chờ vượt hết đường giữa. */
    private static int stateOf(Module m, int road, int level) {
        int passed = m.roads[road - 1];
        if (level <= passed) return 2;
        return level == passed + 1 && (road == MIDDLE || m.roads[MIDDLE - 1] == LEVELS) ? 1 : 0;
    }

    private static int maxStars(OriginalOceanCatalog catalog, Boss b) { return b.max() * catalog.buffs(b).stream().mapToInt(x -> x.skills().size()).max().orElse(0); }

    @Transactional
    public StageDto stage(int module, int road, int level) {
        Ctx c = playing();
        Module m = c.module(module);
        Cell cell = cell(c, module, road, level);
        return new StageDto(cell.name(), catalog.limit(cell.limitId()).text(), catalog.book().power(cell.monsters()), foes(cell.monsters()), items.preview(cell.dropId()), c.run.common,
                stateOf(m, road, level) == 1, 0, List.of(), List.of(), List.of(), List.of(), null);
    }

    @Transactional
    public StageDto bossStage(int module) {
        Ctx c = playing();
        Module m = c.module(module);
        Boss b = catalog.boss(c.run.difficulty, module);
        Monster king = catalog.book().monster(b.monsters().get(0).monsterId());
        List<BuffSkillDto> own = king.skillIds().stream().filter(id -> catalog.book().skill(id) != null).map(id -> {
            var sk = catalog.book().skill(id);
            return new BuffSkillDto(id.intValue(), sk.level(), sk.name(), (int) sk.iconId(), sk.quality(), sk.description());
        }).toList();
        Support s = catalog.support(b.supportId());
        var json = heroCatalog.getHero(s.heroId());
        GuestDto guest = new GuestDto(s.heroId(), json.path("originalName").asText(), json.path("modelId").asText(), json.path("quality").asInt(), json.path("race").asInt(), s.stars(), s.level(),
                json.path("type").asInt());
        return new StageDto(b.name(), "", catalog.book().power(b.monsters()), foes(b.monsters()), items.preview(b.dropId()), c.run.boss, m.roads[MIDDLE - 1] == LEVELS, b.max(),
                catalog.buffs(b).stream().map(this::buffDto).toList(), m.buffs, b.starDrops().stream().map(items::preview).toList(), own, guest);
    }

    private Cell cell(Ctx c, int module, int road, int level) {
        Cell cell = road < 1 || road > 3 || level < 1 || level > LEVELS ? null : catalog.cell(c.run.difficulty, module, road, level);
        if (cell == null) throw new IllegalArgumentException("Không có ải này.");
        return cell;
    }

    private BuffDto buffDto(Buff b) {
        return new BuffDto(b.type(), b.group(), b.desc(), IntStream.range(0, b.skills().size()).mapToObj(i -> {
            BuffSkill s = catalog.skill(b.skills().get(i));
            return new BuffSkillDto(b.skills().get(i), i + 1, s.relic().name(), s.icon(), s.quality(), s.text());
        }).toList());
    }

    private List<FoeDto> foes(List<MonsterSpawn> spawns) {
        return spawns.stream().map(s -> catalog.book().monster(s.monsterId())).map(m -> new FoeDto(m.name(), String.valueOf(m.shapeId()), m.quality(), m.race(), m.star(), m.level())).toList();
    }

    // ------------------------------------------------------------------ đội hình

    @Transactional
    public OceanDto saveLineup(boolean boss, Lineup lineup) {
        Ctx c = playing();
        if (lineup == null || lineup.slots() == null) throw new IllegalArgumentException("Đội hình không hợp lệ.");
        toTeam(c.p, lineup, boss);
        if (boss) c.run.boss = lineup; else c.run.common = lineup;
        c.save();
        return view(c);
    }

    private RunTeam toTeam(PlayerProfile p, Lineup l, boolean boss) {
        FormationPattern.valueOf(l.pattern());
        Map<Long, OriginalHeroInstance> owned = new HashMap<>();
        heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).forEach(h -> owned.put(h.getId(), h));
        List<Member> members = new ArrayList<>();
        Set<Long> seen = new HashSet<>();
        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, l.slots().size()); i++) {
            Long id = l.slots().get(i);
            if (id == null || id == 0) continue;
            boolean guest = id == RunTeamService.GUEST;
            if (guest ? !boss : !owned.containsKey(id)) continue; // tướng đã hy sinh, JOJO ngoài ải Boss
            if (!seen.add(id)) throw new IllegalArgumentException("Không thể chọn trùng Anh Hùng.");
            members.add(new Member(i, id, guest ? RunTeamService.GUEST : null, 1.0, 0, 0));
        }
        if (members.isEmpty()) throw new IllegalArgumentException("Chưa bày trận");
        if (l.relief() != null && runTeams.reliefOpen(p) && owned.containsKey(l.relief()) && seen.add(l.relief())) members.add(new Member(RunTeamService.RELIEF, l.relief(), null, 1.0, 0, 0));
        return new RunTeam(l.pattern(), members);
    }

    /** TAB_StoneOceanLimit: giới hạn hệ và phái của tướng ra trận; tướng Hỗn Độn miễn giới hạn hệ, tối đa 2. */
    private void check(Limit limit, RunTeam team) {
        List<int[]> heroes = team.members().stream().map(m -> heroRepo.findById(m.heroId()).orElseThrow()).map(h -> heroCatalog.getHero(h.getOriginalHeroId()))
                .map(j -> new int[]{j.path("race").asInt(), j.path("type").asInt()}).toList();
        if (heroes.stream().filter(h -> h[0] == CHAOS_RACE).count() > MAX_CHAOS) throw new IllegalArgumentException("Anh hùng Hỗn Độn ra trận không quá " + MAX_CHAOS + ".");
        boolean ok = limit.races().isEmpty() || heroes.stream().allMatch(h -> h[0] == CHAOS_RACE || limit.races().contains(h[0]));
        for (int[] r : limit.rules()) {
            long n = heroes.stream().filter(h -> h[r[0] - 1] == r[1]).count();
            ok &= r[3] == 1 ? n >= r[2] : n <= r[2];
        }
        if (!ok) throw new IllegalArgumentException(limit.text());
    }

    private CombatUnit guest(Support s, Member m, FormationPattern pattern) {
        return heroFactory.heroUnit(s.heroId(), s.level(), s.stars(), s.breakthrough(), pattern.getGridCellForSlot(m.slot()), pattern,
                new FactionAuraDto("Đội hình gốc", "Chưa kích hoạt Hào Quang hệ.", 0.0, 0.0, 0.0), true);
    }

    // ------------------------------------------------------------------ chiến đấu

    @Transactional
    public FightDto fight(int module, int road, int level) {
        Ctx c = playing();
        Module m = c.module(module);
        Cell cell = cell(c, module, road, level);
        int state = stateOf(m, road, level);
        if (state == 2) throw new IllegalStateException("Đã vượt ải này.");
        if (state == 0) throw new IllegalStateException(road == MIDDLE || m.roads[MIDDLE - 1] == LEVELS ? "Hãy khiêu chiến với ải cài trước" : "Phải bắt đầu khiêu chiến từ giữa đường");
        if (c.run.tries <= 0 && !unlimited()) throw new IllegalStateException("Chưa đủ lượt khiêu chiến");
        if (c.run.common == null) throw new IllegalArgumentException("Chưa bày trận");
        RunTeam team = toTeam(c.p, c.run.common, false);
        check(catalog.limit(cell.limitId()), team);
        Outcome o = play(c, runTeams.build(c.p, team), cell.monsters(), cell.name(), module, List.of());
        List<GrantedItem> award = List.of();
        if (o.passed()) {
            m.roads[road - 1]++;
            if (!unlimited()) c.run.tries--;
            award = items.grant(c.p, items.roll(cell.dropId(), rng));
            c.save();
        }
        return new FightDto(o.passed(), o.allAlive(), 0, o.sim(), award, view(c));
    }

    @Transactional
    public FightDto fightBoss(int module, List<Integer> chosen) {
        Ctx c = playing();
        Module m = c.module(module);
        Boss b = catalog.boss(c.run.difficulty, module);
        if (m.roads[MIDDLE - 1] < LEVELS) throw new IllegalStateException("Hãy khiêu chiến với ải cài trước");
        if (c.run.boss == null) throw new IllegalArgumentException("Chưa bày trận");
        int stars = starsOf(b, chosen);
        if (m.bossWon && stars <= m.stars) throw new IllegalStateException("Bạn đã vượt qua độ khó " + m.stars + " sao, hãy chọn cấp sao cao hơn để tiến hành khiêu chiến");
        RunTeam team = toTeam(c.p, c.run.boss, true);
        Support s = catalog.support(b.supportId());
        FormationPattern pattern = FormationPattern.valueOf(team.pattern());
        m.buffs = new ArrayList<>(chosen);
        Outcome o = play(c, runTeams.build(c.p, team, x -> guest(s, x, pattern)), b.monsters(), "Boss " + b.name(), module, chosen);
        List<GrantedItem> award = List.of();
        if (o.passed()) {
            List<ItemStack> loot = new ArrayList<>();
            if (!m.bossWon) loot.addAll(items.roll(b.dropId(), rng));
            for (int i = m.stars; i < Math.min(stars, b.starDrops().size()); i++) loot.addAll(items.roll(b.starDrops().get(i), rng));
            if (!m.bossWon && c.run.modules.size() < catalog.modules(c.run.difficulty)) c.run.modules.add(new Module());
            m.bossWon = true;
            m.stars = Math.max(m.stars, stars);
            award = items.grant(c.p, loot);
        }
        c.save();
        return new FightDto(o.passed(), o.allAlive(), stars, o.sim(), award, view(c));
    }

    /** Mỗi nhóm buff chọn tối đa 1, tổng không quá MaxCount; số sao là tổng cấp của các buff. */
    private int starsOf(Boss b, List<Integer> chosen) {
        Set<Integer> types = new HashSet<>();
        int stars = 0;
        for (int id : chosen) {
            Buff buff = catalog.buffs(b).stream().filter(x -> x.skills().contains(id)).findFirst().orElseThrow(() -> new IllegalArgumentException("Boss này không có Buff đã chọn."));
            if (!types.add(buff.type())) throw new IllegalArgumentException("Mỗi trang chỉ được chọn 1 thuộc tính.");
            stars += buff.skills().indexOf(id) + 1;
        }
        if (chosen.size() > b.max()) throw new IllegalArgumentException("Số lượng thuộc tính có thể chọn đã đạt giới hạn");
        return stars;
    }

    private record Outcome(BattleReportDto sim, boolean passed, boolean allAlive) { }

    private Outcome play(Ctx c, RunTeamService.Built built, List<MonsterSpawn> foes, String title, int module, List<Integer> buffs) {
        List<RunRelicKit.Relic> relics = buffs.stream().map(id -> catalog.skill(id).relic()).toList();
        BattleReportDto sim = battles.fightWithTeam(built.team(), "Chưa bày trận", foes, catalog.book()::monster, catalog.book()::skill, module, "OCEAN_" + c.run.difficulty + "_" + module,
                title, FIGHT_GROUND, !buffs.isEmpty(), System.nanoTime(), ROUNDS, u -> { if (!relics.isEmpty()) RunRelicKit.apply(List.of(u), relics); });
        boolean allAlive = built.all().stream().allMatch(CombatUnit::isAlive);
        return new Outcome(sim, sim.victory() && allAlive, allAlive);
    }

    // ------------------------------------------------------------------ dữ liệu màn hình

    private OceanDto view(Ctx c) {
        List<ModuleDto> modules = new ArrayList<>();
        for (int n = 1; n <= catalog.modules(c.run.difficulty); n++) {
            boolean open = n <= c.run.modules.size();
            Module m = open ? c.run.modules.get(n - 1) : new Module();
            Boss b = catalog.boss(c.run.difficulty, n);
            List<CellDto> cells = new ArrayList<>();
            if (open) {
                for (int road = 1; road <= 3; road++) {
                    for (int level = 1; level <= LEVELS; level++) {
                        Cell cell = catalog.cell(c.run.difficulty, n, road, level);
                        cells.add(new CellDto(road, level, cell.name(), stateOf(m, road, level), String.valueOf(catalog.book().monster(cell.monsters().get(0).monsterId()).shapeId())));
                    }
                }
            }
            int max = maxStars(catalog, b);
            modules.add(new ModuleDto(n, b.name(), open, open && m.roads[MIDDLE - 1] == LEVELS, m.bossWon, m.stars, max,
                    m.stars >= max && m.roads[0] == LEVELS && m.roads[2] == LEVELS, cells));
        }
        LocalDate today = now().toLocalDate();
        long left = Duration.between(now(), today.withDayOfMonth(1).plusMonths(1).atStartOfDay()).toSeconds();
        return new OceanDto(true, "", left, c.run.difficulty, c.stars(), c.run.tries, catalog.max(), unlimited(), modules, catalog.story());
    }

    /** Thưởng vượt ải lần đầu của cả độ khó tháng này (UIThreeWaysReward). */
    @Transactional
    public Map<String, List<ItemDto>> rewards() {
        Ctx c = playing();
        Map<String, List<ItemDto>> out = new java.util.LinkedHashMap<>();
        for (int n = 1; n <= catalog.modules(c.run.difficulty); n++) {
            for (int road = 1; road <= 3; road++) for (int level = 1; level <= LEVELS; level++) {
                Cell cell = catalog.cell(c.run.difficulty, n, road, level);
                out.put(cell.name(), items.preview(cell.dropId()));
            }
        }
        return out;
    }
}
