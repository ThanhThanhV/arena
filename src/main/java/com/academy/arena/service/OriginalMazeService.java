package com.academy.arena.service;

import com.academy.arena.domain.catalog.ModeGoods;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalMazeCatalog;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Buff;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Divine;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Goal;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Layer;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Place;
import com.academy.arena.domain.catalog.OriginalMazeCatalog.Problem;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.ModeItemService.GoodsDto;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.IntStream;

/**
 * Mê Cung Ảo Cảnh (UIMaze*.lua, Luật 20): 180 tầng × 25 ô, mang 5 tướng đánh từng trận 1 đấu 1, HP hai bên giữ nguyên;
 * hạ Thủ Vệ thì mở các ô quanh đó. Cài lại mỗi 2 ngày. Quy ước Q54.
 */
@Service
public class OriginalMazeService {

    static final String MODE = "MAZE";
    private static final int FIGHT_GROUND = 9000;
    private static final int ROUNDS = 15;
    private static final int PERIOD_DAYS = 2;
    private static final int TEAM = 5;
    private static final int GEMS = 8002;
    private static final int BOSS = 5;
    private static final int CENTER = 13;
    /** Bỏ qua chiến đấu: đánh liên tiếp tối đa 5 trận như UIMazeFight. */
    private static final int SKIP_FIGHTS = 5;
    /** TAB_Achievement loại 40. */
    static final long LAYER_SCORE = 100_000L;
    private static final int MISSION_GUARD = 40;

    // ------------------------------------------------------------------ dữ liệu lưu

    public static class Good {
        public int shop;
        public int index;
        public int pos;
        public boolean summoned;
        public boolean bought;
    }

    public static class Run {
        public int layer = 1;
        public int mould;
        /** Tầng cao nhất từng tới. */
        public int maxLayer;
        /** Ô đã xong (đã nhận, đã trả lời, Thủ Vệ đã bị hạ). */
        public Set<Integer> done = new HashSet<>();
        public List<Double> bossHp = new ArrayList<>();
        public List<Long> heroes = new ArrayList<>();
        public Map<Long, Double> hp = new HashMap<>();
        public long selected;
        public List<Integer> buffs = new ArrayList<>();
        public int potion;
        public int poison;
        public int summon;
        public int keys;
        public int usedPotion;
        public int usedPoison;
        public int kills;
        public int goal;
        public int swept;
        /** Số ô đã khám phá trong kỳ. */
        public int explored;
        public List<Good> goods = new ArrayList<>();
        public Map<Integer, Long> layerLoot = new LinkedHashMap<>();

        double hpOf(long id) { return hp.getOrDefault(id, 1.0); }
        boolean dead(int guard) { return bossHp.get(guard - 1) <= 0; }
        int deadGuards() { return (int) bossHp.stream().filter(h -> h <= 0).count(); }
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    /** state: 0 còn khóa, 1 đã mở (chưa làm), 2 đã xong. */
    public record CellDto(int pos, int state, int type, int effect) { }

    public record GuardDto(int index, int pos, String name, String modelId, int quality, int race, int star, int level, long power, int hpPercent, boolean visible) { }

    public record HeroDto(long id, long originalHeroId, String name, String modelId, int quality, int race, int stars, int level, long power, int hpPercent,
                          boolean dead, boolean selected) { }

    public record BuffDto(String name, int icon, double value) { }

    public record GoalDto(String name, int need, List<ItemDto> reward, boolean claimed) { }

    public record QuizDto(int pos, String question, List<String> answers) { }

    public record DivineDto(int costId, int cost) { }

    public record MazeDto(boolean open, String openText, long secondsLeft, boolean started, int layer, int startLayer, int maxLayer, int lastLayer, List<CellDto> cells, List<GuardDto> guards,
                          List<HeroDto> heroes, List<BuffDto> buffs, int potion, int potionLeft, int poison, int poisonLeft, int poisonCost, int summon, int keys,
                          int kills, List<GoalDto> goals, boolean goalReady, boolean canSweep, int sweepLeft, int sweepMax, long sweepPower, boolean canAuto,
                          boolean canSkip, List<GoodsDto> goods, List<Integer> goodsPos, List<QuizDto> quizzes, List<ItemDto> boxPreview, List<DivineDto> divines) { }

    /** correct: đáp án đúng khi vừa trả lời; multiple: % nhận lại khi vừa đặt cược; gained: buff, thuốc nhặt được. */
    public record StepDto(Boolean victory, BattleReportDto battle, List<GrantedItem> award, List<String> gained, int correct, int multiple, List<ItemDto> summary, MazeDto maze) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalMazeCatalog catalog;
    private final ModeItemService items;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private OriginalMissionService missionService;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalMazeService(PlayerBootstrapService bootstrap, OriginalHeroInstanceRepository heroRepo, OriginalHeroCatalog heroCatalog,
                               OriginalMazeCatalog catalog, ModeItemService items, CombatTeamBuilderService teamBuilder,
                               OriginalMonsterBattleService battles, ModeRunStore store) {
        this.bootstrap = bootstrap;
        this.heroRepo = heroRepo;
        this.heroCatalog = heroCatalog;
        this.catalog = catalog;
        this.items = items;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.store = store;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    public void setClock(Clock clock) { this.clock = clock; }

    private long period() {
        long day = GameTime.today(clock).toEpochDay();
        return day - Math.floorMod(day, PERIOD_DAYS);
    }

    // ------------------------------------------------------------------ chặng

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;
        final List<ItemStack> loot = new ArrayList<>();
        final List<String> gained = new ArrayList<>();

        Ctx(PlayerProfile p) {
            this.p = p;
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            if (old != null && row.getPeriodDay() == period()) {
                run = old;
                return;
            }
            run = new Run();
            run.maxLayer = old == null ? 0 : old.maxLayer;
            run.layer = Math.max(1, run.maxLayer - catalog.stepBack());
            enter();
            save();
        }

        void enter() {
            Layer l = catalog.layer(run.layer);
            run.mould = l.moulds().get(rng.nextInt(l.moulds().size()));
            run.done = new HashSet<>();
            run.bossHp = new ArrayList<>(Collections.nCopies(BOSS, 1.0));
            run.layerLoot = new LinkedHashMap<>();
        }

        Place place(int pos) { return catalog.place(run.mould, pos); }

        boolean open(int pos) {
            int guard = OriginalMazeCatalog.GUARD_POS.indexOf(pos) + 1;
            if (guard == BOSS) return run.deadGuards() >= BOSS - 1;
            return guard > 0 || catalog.guardsOf(pos).stream().allMatch(run::dead);
        }

        void finish(int pos) {
            if (run.done.add(pos)) run.explored++;
        }

        void save() {
            // Bảng xếp hạng: tầng cao nhất, sau đó số ô khám phá
            long score = run.maxLayer * LAYER_SCORE + Math.min(LAYER_SCORE - 1, run.explored);
            if (run.maxLayer > 0 && score > row.getScore()) {
                row.setScore(score);
                row.setScoreAt(clock.millis());
            }
            store.save(row, period(), run);
        }
    }

    private Ctx load() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        return new Ctx(p);
    }

    private Ctx started() {
        Ctx c = load();
        if (c.run.heroes.isEmpty()) throw new IllegalStateException("Hãy chọn Anh Hùng để vào Ảo Cảnh.");
        return c;
    }

    private String openText() { return "Cấp " + catalog.openLevel() + " mở"; }

    private StepDto done(Ctx c, Boolean victory, BattleReportDto battle, int correct, int multiple, List<ItemDto> summary) {
        List<ItemStack> loot = ModeItemService.merge(c.loot);
        loot.forEach(s -> c.run.layerLoot.merge(s.itemId(), s.count(), Long::sum));
        List<GrantedItem> award = items.grant(c.p, loot);
        c.save();
        return new StepDto(victory, battle, award, c.gained, correct, multiple, summary, view(c));
    }

    private StepDto done(Ctx c) { return done(c, null, null, 0, 0, List.of()); }

    @Transactional
    public MazeDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) {
            return new MazeDto(false, openText(), 0, false, 0, 0, 0, catalog.maxLayer(), List.of(), List.of(), List.of(), List.of(), 0, 0, 0, 0, 0, 0, 0, 0, List.of(), false,
                    false, 0, 0, 0, false, false, List.of(), List.of(), List.of(), List.of(), List.of());
        }
        return view(new Ctx(p));
    }

    /** MAZE_SETHERO: chọn tối đa 5 tướng khác nhau, giữa đường không đổi được. */
    @Transactional
    public MazeDto start(List<Long> heroIds) {
        Ctx c = load();
        if (!c.run.heroes.isEmpty()) throw new IllegalStateException("Giữa đường không thể đổi Anh Hùng.");
        Map<Long, OriginalHeroInstance> owned = new HashMap<>();
        heroRepo.findByPlayerIdOrderByIdAsc(c.p.getId()).forEach(h -> owned.put(h.getId(), h));
        Set<Long> kinds = new HashSet<>();
        for (Long id : heroIds) {
            OriginalHeroInstance h = owned.get(id);
            if (h == null || !kinds.add(h.getOriginalHeroId())) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
            c.run.heroes.add(id);
        }
        if (heroIds.isEmpty() || heroIds.size() > TEAM) throw new IllegalArgumentException("Chọn từ 1 đến 5 Anh Hùng.");
        c.run.selected = heroIds.get(0);
        c.run.maxLayer = Math.max(c.run.maxLayer, c.run.layer);
        c.save();
        return view(c);
    }

    @Transactional
    public MazeDto select(long heroId) {
        Ctx c = started();
        if (!c.run.heroes.contains(heroId)) throw new IllegalArgumentException("Không có Anh Hùng này.");
        if (c.run.hpOf(heroId) <= 0) throw new IllegalStateException("Đã tử vong");
        c.run.selected = heroId;
        c.save();
        return view(c);
    }

    // ------------------------------------------------------------------ Thủ Vệ

    /** skip: đánh liên tiếp tới khi thắng, tướng gục hoặc đủ 5 trận; trả về trận cuối. */
    @Transactional
    public StepDto fight(int guard, boolean skip) {
        Ctx c = started();
        Run run = c.run;
        if (guard < 1 || guard > BOSS || run.dead(guard) || !c.open(OriginalMazeCatalog.GUARD_POS.get(guard - 1))) {
            throw new IllegalStateException("Đánh bại Thủ Vệ xung quanh xong có thể khám phá");
        }
        if (skip && Math.max(run.maxLayer, run.layer) <= catalog.skipLayer()) throw new IllegalStateException("Chưa mở bỏ qua chiến đấu.");
        BattleReportDto sim = null;
        for (int i = 0; i < (skip ? SKIP_FIGHTS : 1); i++) {
            if (run.hpOf(run.selected) <= 0) break;
            sim = duel(c, guard);
            if (sim.victory()) break;
        }
        if (sim == null) throw new IllegalStateException("Anh Hùng này đã tử vong, hãy chọn Anh Hùng khác.");
        if (run.dead(guard)) killed(c, guard);
        if (run.hpOf(run.selected) <= 0) {
            run.heroes.stream().filter(id -> run.hpOf(id) > 0).findFirst().ifPresent(id -> run.selected = id);
        }
        return done(c, sim.victory(), sim, 0, 0, List.of());
    }

    private BattleReportDto duel(Ctx c, int guard) {
        Run run = c.run;
        Layer l = catalog.layer(run.layer);
        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildOriginalPreviewTeam(c.p, Arrays.asList(run.selected, null, null, null, null), FormationPattern.APK_RING_WIND);
        if (team.units().isEmpty()) throw new IllegalStateException("Anh Hùng này không còn.");
        CombatUnit hero = team.units().get(0);
        for (int id : run.buffs) {
            Buff b = catalog.buff(id);
            hero.boostStat(b.attr() >= 10 && b.attr() <= 13 ? b.attr() - 8 : b.attr(), b.value());
        }
        hero.carryIn(run.hpOf(run.selected), 0, 0);
        List<CombatUnit> foe = new ArrayList<>();
        BattleReportDto sim = battles.fightWithTeam(team, "Chưa chọn Anh Hùng", List.of(new MonsterSpawn(l.monsters().get(guard - 1), 2)), catalog.book()::monster,
                catalog.book()::skill, run.layer, "MAZE_" + run.layer + "_" + guard, "Mê Cung Ảo Cảnh tầng " + run.layer, FIGHT_GROUND, guard == BOSS, System.nanoTime(), ROUNDS, u -> {
                    u.carryIn(run.bossHp.get(guard - 1), 0, 0);
                    foe.add(u);
                });
        run.hp.put(run.selected, RivalSquadService.hpOf(hero));
        run.bossHp.set(guard - 1, RivalSquadService.hpOf(foe.get(0)));
        return sim;
    }

    private void killed(Ctx c, int guard) {
        c.run.bossHp.set(guard - 1, 0.0);
        c.run.kills++;
        c.finish(OriginalMazeCatalog.GUARD_POS.get(guard - 1));
        if (missionService != null) missionService.recordProgress(c.p.getId(), MISSION_GUARD, 1);
        collect(c);
    }

    /** MAZE_AUTOSELECTPOS: nhận mọi ô tự động vừa mở. Đố Vui và Poker chờ người chơi. */
    private void collect(Ctx c) {
        for (int pos = 1; pos <= 25; pos++) {
            Place place = c.place(pos);
            if (place.type() == OriginalMazeCatalog.GUARD || c.run.done.contains(pos) || !place.auto() || !c.open(pos)
                    || place.type() == OriginalMazeCatalog.QUIZ || place.type() == OriginalMazeCatalog.DIVINE) continue;
            switch (place.type()) {
                case OriginalMazeCatalog.LOOT -> c.loot.addAll(items.roll(catalog.layer(c.run.layer).dropId(), rng));
                case OriginalMazeCatalog.BUFF -> {
                    Buff b = catalog.buff(place.param());
                    c.run.buffs.add(b.id());
                    c.gained.add("Nhận buff: " + b.name() + " +" + b.value() * 100 + "%");
                }
                case OriginalMazeCatalog.POTION -> {
                    c.run.potion++;
                    c.gained.add("Nhận Chúc Phúc {Thuốc HP}");
                }
                case OriginalMazeCatalog.POISON -> {
                    c.run.poison++;
                    c.gained.add("Nhận Chúc Phúc {Thuốc Thanh Tẩy}");
                }
                case OriginalMazeCatalog.SUMMON -> {
                    c.run.summon++;
                    c.gained.add("Nhận Chúc Phúc {Tiệm Thời Không}");
                }
                case OriginalMazeCatalog.SHOP -> addGoods(c, place.param(), pos, false);
                default -> { }
            }
            c.finish(pos);
        }
    }

    private void addGoods(Ctx c, int shop, int pos, boolean summoned) {
        for (int index : ModeItemService.rollGoods(catalog.shop(shop), rng)) {
            Good g = new Good();
            g.shop = shop;
            g.index = index;
            g.pos = summoned ? 0 : (c.run.layer - 1) * 25 + pos;
            g.summoned = summoned;
            c.run.goods.add(g);
        }
    }

    // ------------------------------------------------------------------ ô sự kiện

    private Place pick(Ctx c, int pos, int type) {
        if (pos < 1 || pos > 25 || c.place(pos).type() != type || c.run.done.contains(pos) || !c.open(pos)) throw new IllegalStateException("Không thể khám phá ô này.");
        return c.place(pos);
    }

    @Transactional
    public StepDto answer(int pos, int choice) {
        Ctx c = started();
        Problem q = catalog.problem(pick(c, pos, OriginalMazeCatalog.QUIZ).param());
        c.loot.addAll(items.roll(choice == q.correct() ? q.rightDrop() : q.wrongDrop(), rng));
        c.finish(pos);
        return done(c, null, null, q.correct(), 0, List.of());
    }

    /** Poker: đặt cược một trong 4 mức, nhận lại 110% / 120% / 130%. */
    @Transactional
    public StepDto divine(int pos, int card) {
        Ctx c = started();
        pick(c, pos, OriginalMazeCatalog.DIVINE);
        if (card < 1 || card > catalog.divines().size()) throw new IllegalArgumentException("Lá bài không hợp lệ.");
        Divine d = catalog.divines().get(card - 1);
        items.pay(c.p, d.costId(), d.cost());
        int multiple = ModeItemService.weighted(d.reward(), r -> r[1], rng)[0];
        c.loot.add(new ItemStack(d.costId(), (long) d.cost() * multiple / 100));
        c.finish(pos);
        return done(c, null, null, 0, multiple, List.of());
    }

    @Transactional
    public StepDto takeKey(int pos) {
        Ctx c = started();
        pick(c, pos, OriginalMazeCatalog.KEY);
        c.run.keys++;
        c.gained.add("Nhận Chìa Khóa Bí Bảo");
        c.finish(pos);
        return done(c);
    }

    @Transactional
    public StepDto openBox(int pos) {
        Ctx c = started();
        Place place = pick(c, pos, OriginalMazeCatalog.BOX);
        if (c.run.keys <= 0) throw new IllegalStateException("Chưa có Chìa Khóa Bí Bảo");
        c.run.keys--;
        c.loot.addAll(items.roll(catalog.boxDrop(place.param()), rng));
        c.finish(pos);
        return done(c);
    }

    // ------------------------------------------------------------------ vật phẩm, tiệm, càn quét

    @Transactional
    public MazeDto usePotion(long heroId) {
        Ctx c = started();
        Run run = c.run;
        if (run.potion <= 0) throw new IllegalStateException("Thuốc HP không đủ");
        if (run.usedPotion >= catalog.potionUses()) throw new IllegalStateException("Thuốc HP đã đạt giới hạn sử dụng tối đa");
        if (!run.heroes.contains(heroId) || run.hpOf(heroId) <= 0) throw new IllegalStateException("Anh Hùng đã tử vong không thể dùng thuốc.");
        if (run.hpOf(heroId) >= 1.0) throw new IllegalStateException("Anh Hùng này đang đầy HP.");
        run.potion--;
        run.usedPotion++;
        run.hp.put(heroId, Math.min(1.0, run.hpOf(heroId) + catalog.potionHeal()));
        c.save();
        return view(c);
    }

    /** Hạ ngay một Thủ Vệ; hết thuốc thì mua bằng Kim Cương. */
    @Transactional
    public StepDto usePoison(int guard) {
        Ctx c = started();
        Run run = c.run;
        if (run.usedPoison >= catalog.poisonUses()) throw new IllegalStateException("Thuốc Thanh Tẩy đã đạt giới hạn sử dụng tối đa");
        if (guard < 1 || guard > BOSS || run.dead(guard) || !c.open(OriginalMazeCatalog.GUARD_POS.get(guard - 1))) throw new IllegalStateException("Vui lòng chọn mục tiêu");
        if (run.poison > 0) run.poison--;
        else items.pay(c.p, GEMS, catalog.poisonCost());
        run.usedPoison++;
        killed(c, guard);
        return done(c);
    }

    @Transactional
    public MazeDto useSummon() {
        Ctx c = started();
        if (c.run.summon <= 0) throw new IllegalStateException("Chưa phát hiện Tiệm, tiếp tục tiến lên có thể phát hiện");
        c.run.summon--;
        addGoods(c, catalog.summonShop(), 0, true);
        c.save();
        return view(c);
    }

    @Transactional
    public StepDto buy(int index) {
        Ctx c = started();
        if (index < 0 || index >= c.run.goods.size() || c.run.goods.get(index).bought) throw new IllegalStateException("Vật phẩm đã bán hết.");
        Good good = c.run.goods.get(index);
        ModeGoods g = catalog.shop(good.shop).get(good.index);
        items.pay(c.p, g.costId(), g.price());
        good.bought = true;
        c.loot.add(new ItemStack(g.itemId(), g.count()));
        return done(c);
    }

    /** MAZE_AUTOCHENALL: hạ hết Thủ Vệ còn lại của tầng. */
    @Transactional
    public StepDto sweep() {
        Ctx c = started();
        if (power(c) < catalog.sweepPower()) throw new IllegalStateException("Lực Chiến đạt " + catalog.sweepPower() + " mở càn quét");
        if (c.run.swept >= catalog.sweeps()) throw new IllegalStateException("Lượt càn quét không đủ");
        if (c.run.deadGuards() >= BOSS) throw new IllegalStateException("Tầng này đã không còn đối thủ, vui lòng đến tầng sau");
        c.run.swept++;
        for (int g = 1; g <= BOSS; g++) if (!c.run.dead(g)) killed(c, g);
        return done(c);
    }

    @Transactional
    public StepDto claimGoal() {
        Ctx c = load();
        if (c.run.goal >= catalog.goals().size() || c.run.kills < catalog.goals().get(c.run.goal).need()) throw new IllegalStateException("Chưa có thưởng để nhận.");
        List<GrantedItem> award = items.grant(c.p, items.roll(catalog.goals().get(c.run.goal).dropId(), rng));
        c.run.goal++;
        c.save();
        return new StepDto(null, null, award, List.of(), 0, 0, List.of(), view(c));
    }

    @Transactional
    public StepDto nextLayer() {
        Ctx c = started();
        if (!c.run.dead(BOSS)) throw new IllegalStateException("Phải đánh bại Boss của tầng này.");
        if (c.run.layer >= catalog.maxLayer()) throw new IllegalStateException("Chúc mừng, bạn đã hoàn thành toàn bộ khiêu chiến");
        List<ItemDto> summary = items.items(c.run.layerLoot.entrySet().stream().map(e -> new ItemStack(e.getKey(), e.getValue())).toList());
        c.run.layer++;
        c.run.maxLayer = Math.max(c.run.maxLayer, c.run.layer);
        c.enter();
        return done(c, null, null, 0, 0, summary);
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    /** Lực chiến tài khoản để mở tự trả lời / càn quét: đội đang ra trận. */
    private long power(Ctx c) {
        try {
            return teamBuilder.buildActiveFormationTeam(c.p).totalPower();
        } catch (IllegalArgumentException | IllegalStateException e) {
            return 0L;
        }
    }

    private long powerOf(PlayerProfile p, long heroId) {
        var team = teamBuilder.buildOriginalPreviewTeam(p, Arrays.asList(heroId, null, null, null, null), FormationPattern.APK_RING_WIND);
        return team.units().isEmpty() ? 0L : team.units().get(0).getCombatPower();
    }

    private MazeDto view(Ctx c) {
        Run run = c.run;
        Layer l = catalog.layer(run.layer);
        List<CellDto> cells = new ArrayList<>();
        List<QuizDto> quizzes = new ArrayList<>();
        for (int pos = 1; pos <= 25; pos++) {
            Place p = c.place(pos);
            int state = run.done.contains(pos) ? 2 : c.open(pos) ? 1 : 0;
            cells.add(new CellDto(pos, state, p.type(), p.effect()));
            if (state == 1 && p.type() == OriginalMazeCatalog.QUIZ) {
                Problem q = catalog.problem(p.param());
                quizzes.add(new QuizDto(pos, q.question(), q.answers()));
            }
        }
        List<GuardDto> guards = IntStream.rangeClosed(1, BOSS).mapToObj(i -> {
            Monster m = catalog.book().monster(l.monsters().get(i - 1));
            return new GuardDto(i, OriginalMazeCatalog.GUARD_POS.get(i - 1), m.name(), String.valueOf(m.shapeId()), m.quality(), m.race(), m.star(), m.level(), m.fightValue(),
                    (int) Math.ceil(run.bossHp.get(i - 1) * 100), i < BOSS || run.deadGuards() >= BOSS - 1);
        }).toList();
        Map<Long, OriginalHeroInstance> owned = new HashMap<>();
        heroRepo.findAllById(run.heroes).forEach(h -> owned.put(h.getId(), h));
        List<HeroDto> heroes = run.heroes.stream().filter(owned::containsKey).map(id -> {
            OriginalHeroInstance h = owned.get(id);
            var json = heroCatalog.getHero(h.getOriginalHeroId());
            return new HeroDto(id, h.getOriginalHeroId(), json.path("originalName").asText(), RunTeamService.modelOf(h, json), json.path("quality").asInt(), json.path("race").asInt(),
                    h.getStars(), h.getLevel(), powerOf(c.p, id), (int) Math.ceil(run.hpOf(id) * 100), run.hpOf(id) <= 0, id == run.selected);
        }).toList();
        Map<Integer, Double> sum = new LinkedHashMap<>();
        run.buffs.forEach(id -> sum.merge(id, catalog.buff(id).value(), Double::sum));
        List<GoalDto> goals = new ArrayList<>();
        for (int i = 0; i < catalog.goals().size(); i++) {
            Goal g = catalog.goals().get(i);
            goals.add(new GoalDto(g.name(), g.need(), items.preview(g.dropId()), i < run.goal));
        }
        long power = run.heroes.isEmpty() ? 0 : power(c);
        long left = Duration.between(clock.instant(), LocalDate.ofEpochDay(period() + PERIOD_DAYS).atStartOfDay(GameTime.zone()).toInstant()).toSeconds();
        return new MazeDto(true, "", Math.max(0, left), !run.heroes.isEmpty(), run.layer, Math.max(1, run.maxLayer - catalog.stepBack()), run.maxLayer, catalog.maxLayer(), cells, guards, heroes,
                sum.entrySet().stream().map(e -> new BuffDto(catalog.buff(e.getKey()).name(), catalog.buff(e.getKey()).icon(), e.getValue())).toList(),
                run.potion, catalog.potionUses() - run.usedPotion, run.poison, catalog.poisonUses() - run.usedPoison, catalog.poisonCost(), run.summon, run.keys,
                run.kills, goals, run.goal < goals.size() && run.kills >= goals.get(run.goal).need(), power >= catalog.sweepPower(), catalog.sweeps() - run.swept, catalog.sweeps(),
                catalog.sweepPower(), power >= catalog.autoPower(), Math.max(run.maxLayer, run.layer) > catalog.skipLayer(),
                IntStream.range(0, run.goods.size()).mapToObj(i -> items.goods(i, catalog.shop(run.goods.get(i).shop).get(run.goods.get(i).index), run.goods.get(i).bought)).toList(),
                run.goods.stream().map(g -> g.summoned ? -1 : g.pos - (run.layer - 1) * 25).toList(), quizzes, items.preview(catalog.boxDrop(1)),
                catalog.divines().stream().map(d -> new DivineDto(d.costId(), d.cost())).toList());
    }

}
