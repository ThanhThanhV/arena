package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalExpedCatalog;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Buff;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Enemy;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Event;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Level;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Story;
import com.academy.arena.domain.catalog.OriginalExpedCatalog.Tileset;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.service.RivalSquadService.SquadHero;
import com.academy.arena.service.RunTeamService.Member;
import com.academy.arena.service.RunTeamService.RunTeam;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.LinkedList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.function.IntPredicate;
import java.util.stream.IntStream;

import static com.academy.arena.domain.catalog.OriginalExpedCatalog.*;

/**
 * Viễn Chinh Bụi Sao (UIExpedition*.lua, Luật 87): đi trên bản đồ lục giác, HP hai bên giữ nguyên giữa các trận, hạ địch chọn 1 chiến lợi phẩm;
 * rương mở một lần trọn đời, rút lui thì cài lại mọi thứ trừ rương. Quy ước Q60.
 */
@Service
public class OriginalExpedService {

    static final String MODE = "EXPED";
    /** TAB_FightGround[14001..14003]: 20 hiệp. */
    private static final int MISSION_CLEARED = 111;
    private static final int ROUNDS = 20;
    private static final int CHOICES = 3;
    /** Tử Khí: không được đi xuyên qua cổng dịch chuyển khác (UIExpedition.lua:onBuildingEvents). */
    private static final int NO_CROSSING_LEVEL = 15;
    /** Đòn đánh úp của Ninja không hạ gục được địch. */
    private static final double MIN_HP = 0.01;

    // ------------------------------------------------------------------ dữ liệu lưu

    /** hp: tướng trợ giúp mang id âm -(thứ tự trong hires). */
    public record Hire(SquadHero hero, double scale, long power) { }

    public static class Lineup {
        public String pattern = FormationPattern.APK_RING_WIND.name();
        public List<Long> slots = new ArrayList<>(Collections.nCopies(5, null));
        public Long relief;
    }

    public static class Run {
        /** Bản đồ đang đi, 0 là chưa vào. */
        public int level;
        public int stand;
        /** Ô đã xong: đã dùng, đã hạ, đã mở, đã giẫm. */
        public Set<Integer> opened = new HashSet<>();
        /** Ô phục binh đã lộ ra. */
        public Set<Integer> revealed = new HashSet<>();
        public Map<Integer, List<Double>> foeHp = new HashMap<>();
        /** Chiến lợi phẩm chờ chọn của ô vừa hạ. */
        public Map<Integer, List<Integer>> loot = new HashMap<>();
        public Map<Integer, List<Hire>> offers = new HashMap<>();
        public List<Hire> hires = new ArrayList<>();
        public Map<Long, Double> hp = new HashMap<>();
        public List<Integer> buffs = new ArrayList<>();
        public Set<String> told = new HashSet<>();
        public Lineup lineup;
        /** Giữ qua các lần rút lui: rương đã mở và địch từng hạ của từng bản đồ. */
        public Set<Integer> chests = new HashSet<>();
        public Map<Integer, Set<Integer>> beaten = new HashMap<>();

        public double hpOf(long id) { return hp.getOrDefault(id, 1.0); }
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    public record LevelDto(int id, String name, String desc, int type, int order, int clear, boolean locked, int bg, int banner, ItemDto treasure, int boxes, int boxTotal, int progress) { }

    /** hidden: phục binh chưa lộ, chướng ngại đã mở, cổng chưa gọi. */
    public record BlockDto(int block, int type, int sub, boolean opened, boolean hidden, boolean canPick, boolean canJump, String name, String desc, String modelId, String title, int footEffect) { }

    public record BoardDto(int w, int h, List<Tileset> tilesets, List<Integer> tiles, int landEffect, List<Integer> land) { }

    public record BuffDto(int id, String name, String text, int quality, int icon, int typeIcon) { }

    public record HeroDto(long id, long originalHeroId, String name, String modelId, int quality, int race, int type, int stars, int level, long power, int hpPercent, boolean dead, boolean help) { }

    public record LineupDto(String pattern, List<Long> slots, Long relief) { }

    public record MapDto(int stand, List<BlockDto> blocks, List<BuffDto> buffs, List<HeroDto> heroes, LineupDto lineup, int guardHp, int guardAtk) { }

    public record ExpedDto(boolean open, String openText, int level, List<LevelDto> levels, MapDto map) { }

    public record EnterDto(BoardDto board, List<Story> story, ExpedDto exped) { }

    /** path: các ô đi qua; act: ô cần mở bảng sau khi đi tới (0 nếu không). */
    public record StepDto(List<Integer> path, int act, List<GrantedItem> award, List<String> notes, List<Story> story, boolean complete, BattleReportDto battle, Boolean victory, ExpedDto exped) { }

    public record FoeDto(String name, String modelId, int quality, int race, int stars, int level, int hpPercent, boolean dead) { }

    public record StageDto(int block, String name, int ground, long power, boolean canJump, List<FoeDto> foes) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalCampaignStateRepository campaignRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalExpedCatalog catalog;
    private final CombatTeamBuilderService teamBuilder;
    private final RunTeamService runTeams;
    private final RivalSquadService squads;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final Random rng = new Random();

    public OriginalExpedService(PlayerBootstrapService bootstrap, OriginalHeroInstanceRepository heroRepo, OriginalCampaignStateRepository campaignRepo, OriginalHeroCatalog heroCatalog,
                                OriginalExpedCatalog catalog, CombatTeamBuilderService teamBuilder, RunTeamService runTeams, RivalSquadService squads,
                                OriginalMonsterBattleService battles, ModeRunStore store, ModeItemService items) {
        this.bootstrap = bootstrap;
        this.heroRepo = heroRepo;
        this.campaignRepo = campaignRepo;
        this.heroCatalog = heroCatalog;
        this.catalog = catalog;
        this.teamBuilder = teamBuilder;
        this.runTeams = runTeams;
        this.squads = squads;
        this.battles = battles;
        this.store = store;
        this.items = items;
    }

    // ------------------------------------------------------------------ chặng

    private final class Ctx {
        final PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        final int stage = Math.max(campaignRepo.findByPlayerId(p.getId()).map(OriginalCampaignState::getLevelId).orElse(0), p.getHighestClearedStage());
        final OriginalModeRun row = store.row(p.getId(), MODE);
        final Run run = Objects.requireNonNullElseGet(store.read(row, Run.class), Run::new);
        /** Mạnh nhất trước. */
        final List<OriginalHeroInstance> heroes = heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).stream()
                .sorted(Comparator.comparingInt(OriginalHeroInstance::getStars).thenComparingInt(OriginalHeroInstance::getLevel).reversed()).toList();
        final List<Integer> path = new ArrayList<>();
        final List<ItemStack> award = new ArrayList<>();
        final List<String> notes = new ArrayList<>();
        final List<Story> story = new ArrayList<>();
        int act;

        Level level() { return catalog.level(run.level); }

        Event event(int block) { return catalog.event(level(), block); }

        boolean open() { return stage >= catalog.openStage(); }

        boolean opened(int block) {
            Event e = event(block);
            return switch (e.type()) {
                case CHEST -> run.chests.contains(e.param().get(0));
                case PORTAL -> e.param().get(0) == 2 || run.opened.contains(block);
                default -> run.opened.contains(block);
            };
        }

        /** UIExpedition:getBlockCanmove. */
        boolean walkable(int block) {
            return switch (event(block).type()) {
                case 0, PORTAL, TRAP -> true;
                case HOSPITAL, FOUNTAIN, NINJA, PHONE, CHEST, BARRIER -> opened(block);
                case AMBUSH -> !run.revealed.contains(block) || cleared(block);
                case MONSTER, MASTER, CLONE, GATEKEEPER -> cleared(block);
                default -> false;
            };
        }

        boolean cleared(int block) { return run.opened.contains(block) && !run.loot.containsKey(block); }

        void tell(String key, int group) {
            if (group > 0 && run.told.add(key)) story.addAll(catalog.story(group));
        }

        void save() { store.save(row, 0, run); }
    }

    private Ctx playing() {
        Ctx c = new Ctx();
        if (!c.open()) throw new IllegalStateException(openText());
        if (c.run.level == 0) throw new IllegalStateException("Chưa vào bản đồ nào.");
        return c;
    }

    private String openText() { return "Mở khóa khi vượt ải chính " + catalog.openStage(); }

    private StepDto done(Ctx c, BattleReportDto battle) {
        List<GrantedItem> award = items.grant(c.p, ModeItemService.merge(c.award));
        c.save();
        return new StepDto(c.path, c.act, award, c.notes, c.story, !c.award.isEmpty() && progress(c, c.level()) == 100, battle, battle == null ? null : battle.victory(), view(c));
    }

    @Transactional
    public ExpedDto overview() {
        Ctx c = new Ctx();
        if (c.open()) recordCleared(c);
        return c.open() ? view(c) : new ExpedDto(false, openText(), 0, List.of(), null);
    }

    /** EXPEDITION_ENTER: vào bản đồ; đang đi bản đồ khác thì phải rút lui trước. */
    @Transactional
    public EnterDto enter(int levelId) {
        Ctx c = new Ctx();
        if (!c.open()) throw new IllegalStateException(openText());
        Level l = catalog.level(levelId);
        if (c.stage < l.clear()) throw new IllegalStateException("Mở khóa khi vượt ải chính " + l.clear());
        if (c.run.level != 0 && c.run.level != levelId) throw new IllegalStateException("Hãy rút lui khỏi " + c.level().name() + " trước.");
        if (c.run.level == 0) {
            c.run.level = levelId;
            c.run.stand = l.birth();
        }
        c.tell("level", l.story());
        c.save();
        return new EnterDto(new BoardDto(l.w(), l.h(), l.tilesets(), l.tiles(), l.landEffect(), l.land()), c.story, view(c));
    }

    /** EXPEDITION_RESET_LEVEL: cài lại mọi thứ trừ rương đã mở, danh sách địch từng hạ và đội hình. */
    @Transactional
    public ExpedDto retreat() {
        Ctx c = playing();
        Run fresh = new Run();
        fresh.chests = c.run.chests;
        fresh.beaten = c.run.beaten;
        fresh.lineup = c.run.lineup;
        if (fresh.lineup != null) fresh.lineup.slots.replaceAll(id -> id != null && id < 0 ? null : id);
        store.save(c.row, 0, fresh);
        return view(new Ctx());
    }

    // ------------------------------------------------------------------ đi trên bản đồ

    /** Sáu ô kề của lưới so le: hàng chẵn lệch phải nửa ô (AStar.lua six_dir_1 / six_dir_2). */
    private static List<Integer> around(Level l, int block) {
        int row = (block - 1) / l.w() + 1;
        int col = (block - 1) % l.w() + 1;
        int side = row % 2 == 0 ? 1 : -1;
        List<Integer> out = new ArrayList<>();
        for (int[] d : new int[][]{{0, 1}, {0, -1}, {1, 0}, {-1, 0}, {1, side}, {-1, side}}) {
            int r = row + d[0];
            int k = col + d[1];
            if (r >= 1 && r <= l.h() && k >= 1 && k <= l.w()) out.add((r - 1) * l.w() + k);
        }
        return out;
    }

    private static List<Integer> route(Level l, int from, int to, IntPredicate pass) {
        Map<Integer, Integer> prev = new HashMap<>(Map.of(from, from));
        ArrayDeque<Integer> queue = new ArrayDeque<>(List.of(from));
        while (!queue.isEmpty() && !prev.containsKey(to)) {
            int b = queue.poll();
            for (int n : around(l, b)) {
                if (!prev.containsKey(n) && (n == to || pass.test(n))) {
                    prev.put(n, b);
                    queue.add(n);
                }
            }
        }
        if (!prev.containsKey(to)) return null;
        LinkedList<Integer> path = new LinkedList<>();
        for (int b = to; b != from; b = prev.get(b)) path.addFirst(b);
        return path;
    }

    /** Ưu tiên đường tránh bẫy và cổng; không có thì đi xuyên qua, giẫm bẫy thì dừng tại đó. */
    private List<Integer> findRoute(Ctx c, int to) {
        Level l = c.level();
        IntPredicate trap = b -> c.event(b).type() == TRAP && !c.opened(b);
        IntPredicate portal = b -> c.event(b).type() == PORTAL && c.opened(b);
        List<IntPredicate> tries = new ArrayList<>(List.of(b -> c.walkable(b) && !trap.test(b) && !portal.test(b), b -> c.walkable(b) && !portal.test(b)));
        if (l.id() != NO_CROSSING_LEVEL) tries.add(c::walkable);
        return tries.stream().map(p -> route(l, c.run.stand, to, p)).filter(Objects::nonNull).findFirst().orElse(null);
    }

    /** Chạm một ô: đi tới đó; ô chưa đi vào được thì dừng ở ô kề rồi mở bảng của ô. */
    @Transactional
    public StepDto go(int block) {
        Ctx c = playing();
        Level l = c.level();
        if (block < 1 || block > l.w() * l.h()) throw new IllegalArgumentException("Không có ô này.");
        Event e = c.event(block);
        if (e.type() == OBSTACLE || e.type() == BARRIER && !c.opened(block)) throw new IllegalStateException("Nơi này không thể thông hành");
        List<Integer> path = findRoute(c, block);
        if (path == null) throw new IllegalStateException("Chưa thể đến");
        boolean enter = c.walkable(block);
        for (int b : path) {
            if (b == block && !enter) break;
            c.path.add(b);
            c.run.stand = b;
            if (c.event(b).type() == TRAP && !c.opened(b)) {
                spring(c, b);
                return done(c, null);
            }
        }
        if (enter) {
            if (e.type() == PORTAL && c.opened(block)) c.run.stand = e.param().get(1);
        } else if (e.type() == CHEST) {
            c.run.chests.add(e.param().get(0));
            c.award.addAll(catalog.treasure(e.param().get(0)));
            recordCleared(c);
        } else {
            c.act = block;
        }
        return done(c, null);
    }

    /** Bẫy tăng HP (10) hoặc công (11) của Thủ Vệ Cuối. */
    private void spring(Ctx c, int block) {
        Event e = c.event(block);
        c.run.opened.add(block);
        boolean hp = e.param().get(0) == 10;
        c.notes.add("Thủ Vệ Cuối " + (hp ? "HP" : "Công") + " +50%, tổng hiện tại +" + Math.round(guardBonus(c, e.param().get(0)) * 100) + "%");
        c.tell("trap" + e.param().get(0), e.story());
    }

    private double guardBonus(Ctx c, int attr) {
        Level l = c.level();
        return IntStream.rangeClosed(1, l.blocks().size()).filter(b -> c.event(b).type() == TRAP && c.run.opened.contains(b)).mapToObj(c::event)
                .filter(e -> e.param().get(0) == attr).mapToDouble(e -> e.param().get(1) / 10_000.0).sum();
    }

    private Event near(Ctx c, int block, List<Integer> types) {
        Event e = block < 1 || block > c.level().blocks().size() ? null : c.event(block);
        if (e == null || !types.contains(e.type())) throw new IllegalArgumentException("Ô này không dùng được.");
        if (c.run.opened.contains(block)) throw new IllegalStateException("Đã sử dụng");
        if (!around(c.level(), c.run.stand).contains(block)) throw new IllegalStateException("Hãy đi tới gần ô này.");
        return e;
    }

    // ------------------------------------------------------------------ công trình

    /** EXPEDITION_CLICK trên bệnh viện, suối hồi sinh, nút thần bí, Ninja, cơ quan. */
    @Transactional
    public StepDto use(int block) {
        Ctx c = playing();
        Event e = near(c, block, List.of(HOSPITAL, FOUNTAIN, BUTTON, NINJA, DEVICE));
        Map<Long, Double> hp = c.run.hp;
        switch (e.type()) {
            case HOSPITAL -> {
                if (hp.values().stream().noneMatch(v -> v > 0 && v < 1)) throw new IllegalStateException("Chưa có anh hùng cần trị liệu");
                hp.replaceAll((id, v) -> v > 0 ? Math.min(1.0, v + e.param().get(0) / 10_000.0) : v);
                c.notes.add("Anh hùng bị thương đã nhận trị liệu bằng thuốc");
            }
            case FOUNTAIN -> {
                long id = heroIds(c).stream().filter(h -> c.run.hpOf(h) <= 0).max(Comparator.comparingLong(h -> powerOf(c, h)))
                        .orElseThrow(() -> new IllegalStateException("Chưa có anh hùng có thể hồi sinh"));
                hp.remove(id);
                c.notes.add("Uống nước Suối Nguồn Hồi Sinh, anh hùng trong trạng thái nguy kịch được hồi đầy HP");
            }
            case BUTTON -> {
                c.run.opened.addAll(e.param());
                c.notes.add("Thành công nhấn Nút Thần Bí");
            }
            case NINJA -> {
                double hit = e.param().get(0) / 10_000.0;
                for (int b : e.param().subList(1, e.param().size())) {
                    if (!c.run.opened.contains(b)) c.run.foeHp.put(b, foeHp(c, b).stream().map(v -> v <= 0 ? v : Math.max(MIN_HP, v - hit)).toList());
                }
                c.notes.add("Triệu hồi viện quân Ninja, bắn phi tiêu vào mọi kẻ địch tạo sát thương");
            }
            default -> c.notes.add("Thành công kích hoạt Cơ Quan " + (e.sub() == 1 ? "Tím" : "Lam"));
        }
        c.run.opened.add(block);
        if (e.type() == DEVICE) {
            // u_Param: [ô cổng dịch chuyển, 3 ô cơ quan]
            if (c.run.opened.containsAll(e.param().subList(1, e.param().size()))) {
                c.run.opened.add(e.param().get(0));
                c.tell("device" + e.sub(), e.story());
            }
        } else {
            c.tell("block" + block, e.story());
        }
        return done(c, null);
    }

    private List<Long> heroIds(Ctx c) {
        List<Long> ids = new ArrayList<>(c.heroes.stream().map(OriginalHeroInstance::getId).toList());
        for (int i = 1; i <= c.run.hires.size(); i++) ids.add((long) -i);
        return ids;
    }

    private long powerOf(Ctx c, long id) {
        if (id < 0) return c.run.hires.get((int) -id - 1).power();
        var team = teamBuilder.buildOriginalPreviewTeam(c.p, Arrays.asList(null, null, id, null, null), FormationPattern.APK_RING_WIND);
        return team.units().isEmpty() ? 0L : team.units().get(0).getCombatPower();
    }

    /** EXPEDITION_ASSISTANCE: điện thoại mời 1 anh hùng, ngang cấp, sao và lực chiến với tướng mạnh nhất của mình. */
    @Transactional
    public List<HeroDto> offers(int block) {
        Ctx c = playing();
        Event e = near(c, block, List.of(PHONE));
        List<Hire> list = c.run.offers.get(block);
        if (list == null) {
            OriginalHeroInstance like = c.heroes.get(0);
            long target = powerOf(c, like.getId());
            list = catalog.support(e.param().get(rng.nextInt(e.param().size()))).stream().map(hero -> {
                SquadHero h = new SquadHero(hero, 0, like.getLevel(), squads.clampStars(hero, like.getStars()), like.getBreakthrough(), 1.0);
                long natural = squads.unit(h, 1.0, null, true).getCombatPower();
                return new Hire(h, (double) Math.max(natural, target) / Math.max(1L, natural), Math.max(natural, target));
            }).toList();
            c.run.offers.put(block, list);
            c.save();
        }
        List<HeroDto> out = new ArrayList<>();
        for (Hire h : list) out.add(help(h, 0, 1.0));
        return out;
    }

    @Transactional
    public StepDto hire(int block, int index) {
        Ctx c = playing();
        Event e = near(c, block, List.of(PHONE));
        List<Hire> list = c.run.offers.get(block);
        if (list == null || index < 0 || index >= list.size()) throw new IllegalArgumentException("Không có Anh Hùng này.");
        c.run.hires.add(list.get(index));
        c.run.offers.remove(block);
        c.run.opened.add(block);
        c.notes.add("Thành công chiêu mộ Anh Hùng Chi Viện qua điện thoại");
        c.tell("block" + block, e.story());
        return done(c, null);
    }

    // ------------------------------------------------------------------ chiến đấu

    private static final List<Integer> FIGHTS = List.of(MONSTER, MASTER, AMBUSH, CLONE, GATEKEEPER);

    private Enemy enemy(Ctx c, int block) { return catalog.enemy(c.event(block).param().get(0)); }

    private List<Double> foeHp(Ctx c, int block) {
        return c.run.foeHp.getOrDefault(block, Collections.nCopies(enemy(c, block).monsters().size(), 1.0));
    }

    private boolean canJump(Ctx c, int block) { return c.run.beaten.getOrDefault(c.run.level, Set.of()).contains(block); }

    @Transactional
    public StageDto stage(int block) {
        Ctx c = playing();
        near(c, block, FIGHTS);
        Enemy e = enemy(c, block);
        List<Double> hp = foeHp(c, block);
        List<FoeDto> foes = IntStream.range(0, hp.size()).mapToObj(i -> {
            Monster m = catalog.book().monster(e.monsters().get(i).monsterId());
            return new FoeDto(m.name(), String.valueOf(m.shapeId()), m.quality(), m.race(), m.star(), m.level(), (int) Math.ceil(hp.get(i) * 100), hp.get(i) <= 0);
        }).toList();
        return new StageDto(block, e.name(), e.ground(), catalog.book().power(e.monsters()), canJump(c, block), foes);
    }

    @Transactional
    public ExpedDto saveLineup(LineupDto req) {
        Ctx c = playing();
        Lineup l = new Lineup();
        l.pattern = FormationPattern.valueOf(req.pattern()).name();
        Set<Long> seen = new HashSet<>();
        for (int i = 0; i < Math.min(5, req.slots().size()); i++) {
            Long id = req.slots().get(i);
            if (id == null || id == 0) continue;
            if (!seen.add(id) || !usable(c, id)) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
            l.slots.set(i, id);
        }
        if (req.relief() != null && req.relief() > 0 && runTeams.reliefOpen(c.p) && usable(c, req.relief()) && seen.add(req.relief())) l.relief = req.relief();
        if (l.slots.stream().allMatch(Objects::isNull)) throw new IllegalArgumentException("Chưa bày trận");
        c.run.lineup = l;
        c.save();
        return view(c);
    }

    private static boolean usable(Ctx c, long id) { return id < 0 ? -id <= c.run.hires.size() : c.heroes.stream().anyMatch(h -> h.getId() == id); }

    /** Đội đang lưu; chưa lưu thì lấy 5 tướng mạnh nhất còn sống. */
    private Lineup lineupOf(Ctx c) {
        if (c.run.lineup != null && c.run.lineup.slots.stream().anyMatch(id -> id != null && usable(c, id))) return c.run.lineup;
        Lineup l = new Lineup();
        Set<Long> kinds = new HashSet<>();
        List<Long> best = c.heroes.stream().filter(h -> c.run.hpOf(h.getId()) > 0 && kinds.add(h.getOriginalHeroId())).limit(5).map(OriginalHeroInstance::getId).toList();
        for (int i = 0; i < best.size(); i++) l.slots.set(i, best.get(i));
        return l;
    }

    /** EXPEDITION_CHALLENGE. */
    @Transactional
    public StepDto fight(int block) {
        Ctx c = playing();
        Event ev = near(c, block, FIGHTS);
        Run run = c.run;
        if (ev.type() == AMBUSH && !run.revealed.contains(block)) throw new IllegalStateException("Ô này không có địch.");
        Lineup l = lineupOf(c);
        FormationPattern pattern = FormationPattern.valueOf(l.pattern);
        List<Member> members = new ArrayList<>();
        for (int i = 0; i < 5; i++) {
            Long id = l.slots.get(i);
            if (id != null && usable(c, id)) members.add(new Member(i, id, id < 0 ? RunTeamService.GUEST : null, run.hpOf(id), 0, 0));
        }
        if (l.relief != null && usable(c, l.relief)) members.add(new Member(RunTeamService.RELIEF, l.relief, null, run.hpOf(l.relief), 0, 0));
        RunTeam team = new RunTeam(l.pattern, members);
        if (!team.anyAlive()) throw new IllegalStateException("Cần ít nhất 1 Anh Hùng ra trận");
        RunTeamService.Built built = runTeams.build(c.p, team, m -> {
            Hire h = run.hires.get((int) -m.heroId() - 1);
            SquadHero s = h.hero();
            return squads.unit(new SquadHero(s.heroId(), pattern.getGridCellForSlot(m.slot()), s.level(), s.stars(), s.breakthrough(), 1.0), h.scale(), null, true);
        });
        RunRelicKit.apply(built.all(), run.buffs.stream().map(id -> catalog.buff(id).relic()).toList());

        Enemy e = enemy(c, block);
        List<Double> before = foeHp(c, block);
        List<Integer> alive = IntStream.range(0, before.size()).filter(i -> before.get(i) > 0).boxed().toList();
        List<MonsterSpawn> spawns = alive.stream().map(i -> e.monsters().get(i)).toList();
        boolean last = ev.type() == MONSTER && isLastGuard(c, block);
        List<CombatUnit> foes = new ArrayList<>();
        BattleReportDto sim = battles.fightWithTeam(built.team(), "Chưa bày trận", spawns, catalog.book()::monster, catalog.book()::skill, run.level, "EXPED_" + run.level + "_" + block,
                e.name(), e.ground(), false, System.nanoTime(), ROUNDS, u -> {
                    if (last) {
                        u.boostStat(2, guardBonus(c, 10));
                        u.boostStat(3, guardBonus(c, 11));
                    }
                    u.carryIn(before.get(alive.get(foes.size())), 0, 0);
                    foes.add(u);
                });
        for (Member m : built.after().members()) run.hp.put(m.heroId(), m.hpPct());
        if (sim.victory()) {
            defeated(c, block, ev, e);
        } else {
            List<Double> after = new ArrayList<>(before);
            for (int i = 0; i < alive.size(); i++) after.set(alive.get(i), RivalSquadService.hpOf(foes.get(i)));
            run.foeHp.put(block, after);
        }
        return done(c, sim);
    }

    /** Ô được bẫy trỏ tới là Thủ Vệ Cuối. */
    private boolean isLastGuard(Ctx c, int block) {
        return IntStream.rangeClosed(1, c.level().blocks().size()).mapToObj(c::event).anyMatch(e -> e.type() == TRAP && e.param().get(2) == block);
    }

    private void defeated(Ctx c, int block, Event ev, Enemy e) {
        Run run = c.run;
        run.foeHp.remove(block);
        if (ev.type() == CLONE && !run.opened.contains(ev.param().get(1))) {
            c.notes.add("Song Sinh Ám Ảnh hồi sinh tại chỗ, diệt bản thể Ám Ảnh mới bài trừ được lời nguyền bất tử");
            c.tell("clone", ev.story());
            return;
        }
        run.opened.add(block);
        run.beaten.computeIfAbsent(run.level, k -> new HashSet<>()).add(block);
        List<Integer> others = ev.param().subList(1, ev.param().size());
        if (ev.type() == MASTER) run.revealed.addAll(others);
        if (ev.type() == GATEKEEPER) run.opened.addAll(others);
        Set<Integer> picks = new LinkedHashSet<>();
        List<Integer> pool = new ArrayList<>(e.buffs());
        while (picks.size() < CHOICES && !pool.isEmpty()) {
            Integer id = ModeItemService.weighted(pool, x -> catalog.buff(x).weight(), rng);
            picks.add(id);
            pool.remove(id);
        }
        run.loot.put(block, new ArrayList<>(picks));
        if (ev.type() != CLONE) c.tell("block" + block, ev.story());
    }

    @Transactional
    public List<BuffDto> loot(int block) {
        Ctx c = playing();
        return c.run.loot.getOrDefault(block, List.of()).stream().map(this::buffDto).toList();
    }

    /** EXPEDITION_PICK: chọn 1 chiến lợi phẩm, có hiệu lực tới khi rút lui. */
    @Transactional
    public StepDto pick(int block, int buff) {
        Ctx c = playing();
        List<Integer> list = c.run.loot.get(block);
        if (list == null || !list.contains(buff)) throw new IllegalArgumentException("Không có Chiến Lợi Phẩm này.");
        c.run.loot.remove(block);
        c.run.buffs.add(buff);
        c.notes.add("Chọn Chiến Lợi Phẩm thành công");
        return done(c, null);
    }

    // ------------------------------------------------------------------ dữ liệu màn hình

    /** UIExpedBoxReward: tổng thưởng mọi rương trên bản đồ. */
    @Transactional(readOnly = true)
    public List<ItemDto> boxes(int levelId) {
        Level l = catalog.level(levelId);
        List<ItemStack> all = new ArrayList<>();
        chestsOf(l).forEach(id -> all.addAll(catalog.treasure(id)));
        return items.items(ModeItemService.merge(all)).stream().sorted(Comparator.comparingInt(ItemDto::quality).reversed()).toList();
    }

    private List<Integer> chestsOf(Level l) {
        return IntStream.rangeClosed(1, l.blocks().size()).mapToObj(b -> catalog.event(l, b)).filter(e -> e.type() == CHEST).map(e -> e.param().get(0)).toList();
    }

    /** TAB_MainQuestAdv loại 111 "vượt N ải": số bản đồ đã mở hết rương. */
    private void recordCleared(Ctx c) {
        int cleared = (int) catalog.levels().stream().filter(l -> progress(c, l) == 100).count();
        if (missionService != null && cleared > 0) missionService.recordMaxProgress(c.p.getId(), MISSION_CLEARED, cleared);
    }

    private OriginalMissionService missionService;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    private int progress(Ctx c, Level l) {
        List<Integer> all = chestsOf(l);
        return (int) (all.stream().filter(c.run.chests::contains).count() * 100 / all.size());
    }

    private BuffDto buffDto(int id) {
        Buff b = catalog.buff(id);
        return new BuffDto(id, b.relic().name(), b.text(), b.quality(), b.icon(), b.typeIcon());
    }

    private HeroDto help(Hire h, long id, double hp) {
        var json = heroCatalog.getHero(h.hero().heroId());
        return new HeroDto(id, h.hero().heroId(), json.path("originalName").asText(), json.path("modelId").asText(), json.path("quality").asInt(), json.path("race").asInt(),
                json.path("type").asInt(), h.hero().stars(), h.hero().level(), h.power(), (int) Math.ceil(hp * 100), hp <= 0, true);
    }

    private HeroDto mine(OriginalHeroInstance h, double hp) {
        var json = heroCatalog.getHero(h.getOriginalHeroId());
        return new HeroDto(h.getId(), h.getOriginalHeroId(), json.path("originalName").asText(), RunTeamService.modelOf(h, json), json.path("quality").asInt(), json.path("race").asInt(),
                json.path("type").asInt(), h.getStars(), h.getLevel(), 0, (int) Math.ceil(hp * 100), hp <= 0, false);
    }

    private ExpedDto view(Ctx c) {
        List<LevelDto> levels = catalog.levels().stream().sorted(Comparator.comparingInt(Level::order)).map(l -> {
            List<Integer> all = chestsOf(l);
            return new LevelDto(l.id(), l.name(), l.desc(), l.type(), l.order(), l.clear(), c.stage < l.clear(), l.bg(), l.banner(), items.item(l.treasure()),
                    (int) all.stream().filter(c.run.chests::contains).count(), all.size(), progress(c, l));
        }).toList();
        return new ExpedDto(true, "", c.run.level, levels, c.run.level == 0 ? null : mapView(c));
    }

    private MapDto mapView(Ctx c) {
        Run run = c.run;
        List<BlockDto> blocks = new ArrayList<>();
        for (int b = 1; b <= c.level().blocks().size(); b++) {
            Event e = c.event(b);
            if (e.type() == 0 || e.type() == OBSTACLE) continue;
            boolean fight = FIGHTS.contains(e.type());
            Enemy foe = fight ? enemy(c, b) : null;
            boolean opened = c.opened(b);
            boolean hidden = e.type() == AMBUSH && !run.revealed.contains(b) || e.type() == BARRIER && opened || e.type() == PORTAL && !opened;
            blocks.add(new BlockDto(b, e.type(), e.sub(), opened, hidden, run.loot.containsKey(b), fight && canJump(c, b), fight ? foe.name() : e.name(), e.desc(),
                    fight && !hidden && !opened ? String.valueOf(foe.shape()) : "", fight ? foe.title() : "", fight && !hidden && !opened ? foe.foot() : 0));
        }
        List<HeroDto> heroes = new ArrayList<>();
        for (int i = 1; i <= run.hires.size(); i++) heroes.add(help(run.hires.get(i - 1), -i, run.hpOf(-i)));
        c.heroes.forEach(h -> heroes.add(mine(h, run.hpOf(h.getId()))));
        Lineup l = lineupOf(c);
        List<BuffDto> buffs = run.buffs.stream().sorted(Comparator.comparingInt(id -> catalog.buff(id).order())).map(this::buffDto).toList();
        return new MapDto(run.stand, blocks, buffs, heroes,
                new LineupDto(l.pattern, l.slots, l.relief), (int) Math.round(guardBonus(c, 10) * 100), (int) Math.round(guardBonus(c, 11) * 100));
    }
}
