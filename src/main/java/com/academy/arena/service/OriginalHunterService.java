package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.domain.catalog.OriginalHunterCatalog;
import com.academy.arena.domain.catalog.OriginalHunterCatalog.Ant;
import com.academy.arena.domain.catalog.OriginalHunterCatalog.Guard;
import com.academy.arena.domain.catalog.OriginalHunterCatalog.Head;
import com.academy.arena.domain.catalog.OriginalHunterCatalog.Trial;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.service.RunTeamService.Member;
import com.academy.arena.service.RunTeamService.MemberDto;
import com.academy.arena.service.RunTeamService.RunTeam;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.stream.IntStream;

/**
 * Thợ Săn × Thí Luyện (UIHookHunter*.lua, HUNTERTRIAL_*) và Thảo Phạt × Vua Kiến (UIHookAntMan*.lua, MULTIPLE_*, Luật 110).
 * Điểm xếp hạng của cả hai là số ải đã vượt. Quy ước Q64.
 */
@Service
public class OriginalHunterService {

    static final String HUNTER = "HUNTER";
    static final String ANT = "ANTMAN";
    private static final int TRIAL_GROUND = 2003;
    private static final int ANT_GROUND = 2004;
    /** TAB_FightGround[2003 / 2004].Round. */
    private static final int ROUNDS = 20;
    private static final int TEAMS = 3;

    public static class HunterRun {
        public long day;
        /** Số lần vượt ải và số lần càn quét trong ngày. */
        public int wins;
        public int sweeps;
    }

    public record Lineup(String pattern, List<Long> slots, Long relief) { }

    public static class AntRun {
        public Lineup[] teams = new Lineup[TEAMS];
    }

    public record FoeDto(String name, String modelId, int quality, int race, int stars, int level) { }

    /** floor: ải đang đánh, 0 khi đã vượt hết; triesLeft −1 là không giới hạn. */
    public record HunterDto(boolean open, String openText, int floor, int passed, int floors, int triesLeft, int tries, int freeAfter, int sweepsLeft, int sweeps,
                            int map, long power, List<FoeDto> foes, List<ItemDto> first, List<ItemDto> clear, List<ItemDto> sweepReward) { }

    public record HunterFightDto(boolean victory, BattleReportDto battle, List<GrantedItem> award, HunterDto hunter) { }

    public record HunterSweepDto(List<GrantedItem> award, HunterDto hunter) { }

    public record GuardDto(String name, int icon, int level, int quality, String text) { }

    public record HeadDto(int level, int icon, int quality, String name, boolean unlocked) { }

    public record AntTeamDto(Lineup lineup, long power, List<MemberDto> heroes) { }

    /** level: ải đang đánh, 0 khi đã vượt hết. */
    public record AntDto(int level, int passed, int levels, int need, int hunterPassed, List<ItemDto> reward, List<GuardDto> guards, List<AntTeamDto> teams, List<HeadDto> heads) { }

    public record AntFightDto(boolean victory, List<BattleReportDto> battles, List<GrantedItem> award, AntDto ant) { }

    private final PlayerBootstrapService bootstrap;
    private final OriginalCampaignStateRepository campaignRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalHunterCatalog catalog;
    private final OriginalMonsterBattleService battles;
    private final RunTeamService runTeams;
    private final ModeRunStore store;
    private final ModeItemService items;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalHunterService(PlayerBootstrapService bootstrap, OriginalCampaignStateRepository campaignRepo, OriginalHeroInstanceRepository heroRepo, OriginalHunterCatalog catalog,
                                 OriginalMonsterBattleService battles, RunTeamService runTeams, ModeRunStore store, ModeItemService items) {
        this.bootstrap = bootstrap;
        this.campaignRepo = campaignRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
        this.battles = battles;
        this.runTeams = runTeams;
        this.store = store;
        this.items = items;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private boolean open(PlayerProfile p) {
        return Math.max(campaignRepo.findByPlayerId(p.getId()).map(OriginalCampaignState::getLevelId).orElse(0), p.getHighestClearedStage()) >= catalog.openStage();
    }

    private String openText() { return "Mở khóa khi vượt ải chính " + catalog.openStage(); }

    private PlayerProfile playing() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (!open(p)) throw new IllegalStateException(openText());
        return p;
    }

    private void passed(OriginalModeRun row, Object run) {
        row.setScore(row.getScore() + 1);
        row.setScoreAt(clock.millis());
        store.save(row, 0, run);
    }

    // ------------------------------------------------------------------ Thợ Săn

    private HunterRun hunterRun(OriginalModeRun row) {
        long today = LocalDate.now(clock.withZone(GameTime.zone())).toEpochDay();
        HunterRun run = store.read(row, HunterRun.class);
        if (run == null || run.day != today) {
            run = new HunterRun();
            run.day = today;
        }
        return run;
    }

    @Transactional(readOnly = true)
    public HunterDto hunter() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        if (!open(p)) return new HunterDto(false, openText(), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, List.of(), List.of(), List.of(), List.of());
        OriginalModeRun row = store.row(p.getId(), HUNTER);
        return hunterView(row, hunterRun(row));
    }

    private HunterDto hunterView(OriginalModeRun row, HunterRun run) {
        int done = (int) row.getScore();
        Trial t = catalog.trial(done + 1);
        Trial last = catalog.trial(done);
        return new HunterDto(true, "", t == null ? 0 : done + 1, done, catalog.trials(), free(done) ? -1 : Math.max(0, catalog.tries() - run.wins), catalog.tries(), catalog.freeAfter(),
                Math.max(0, catalog.sweeps() - run.sweeps), catalog.sweeps(), t == null ? last.map() : t.map(), t == null ? 0 : t.power(), t == null ? List.of() : foes(t.monsters()),
                t == null ? List.of() : items.preview(t.firstDrop()), t == null ? List.of() : items.preview(t.clearDrop()), last == null ? List.of() : items.preview(last.clearDrop()));
    }

    /** Ải đang đánh nằm sau mốc TAB_GlobleValue[10335]. */
    private boolean free(int passed) { return passed + 1 > catalog.freeAfter(); }

    @Transactional
    public HunterFightDto hunterFight() {
        PlayerProfile p = playing();
        OriginalModeRun row = store.row(p.getId(), HUNTER);
        HunterRun run = hunterRun(row);
        int floor = (int) row.getScore() + 1;
        Trial t = catalog.trial(floor);
        if (t == null) throw new IllegalStateException("Đã vượt toàn bộ ải.");
        if (!free(floor - 1) && run.wins >= catalog.tries()) throw new IllegalStateException("Thí luyện hôm nay kết thúc, doanh trại đang nghỉ ngơi……");
        BattleReportDto sim = battles.fight(p, t.monsters(), catalog.book()::monster, catalog.book()::skill, floor, "HUNTER_" + floor, "Thợ Săn × Thí Luyện ải " + floor, TRIAL_GROUND, ROUNDS);
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            run.wins++;
            award = items.grant(p, items.roll(t.firstDrop(), rng));
            passed(row, run);
        }
        return new HunterFightDto(sim.victory(), sim, award, hunterView(row, run));
    }

    /** HUNTERTRIAL_AUTO_CHALLENGE: nhận ClearDrop của ải cao nhất đã vượt. */
    @Transactional
    public HunterSweepDto sweep() {
        PlayerProfile p = playing();
        OriginalModeRun row = store.row(p.getId(), HUNTER);
        HunterRun run = hunterRun(row);
        Trial last = catalog.trial((int) row.getScore());
        if (last == null) throw new IllegalStateException("Khiêu chiến thành công có thể tiến hành càn quét");
        if (run.sweeps >= catalog.sweeps()) throw new IllegalStateException("Hôm nay đã hết lượt càn quét.");
        run.sweeps++;
        store.save(row, 0, run);
        return new HunterSweepDto(items.grant(p, items.roll(last.clearDrop(), rng)), hunterView(row, run));
    }

    // ------------------------------------------------------------------ Vua Kiến

    private AntRun antRun(OriginalModeRun row) { return Objects.requireNonNullElseGet(store.read(row, AntRun.class), AntRun::new); }

    @Transactional(readOnly = true)
    public AntDto ant() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        if (!open(p)) throw new IllegalStateException(openText());
        OriginalModeRun row = store.row(p.getId(), ANT);
        return antView(p, row, antRun(row));
    }

    /** AVA của tuyến Vua Kiến chỉ dùng được khi đã vượt đủ ải. */
    @Transactional(readOnly = true)
    public void checkHead(Long playerId, String icon) {
        for (Head h : catalog.heads()) {
            if (icon.equals(String.valueOf(h.icon())) && store.row(playerId, ANT).getScore() < h.level())
                throw new IllegalStateException("Thông qua ải Vua Kiến " + h.level() + " có thể mở khóa AVA.");
        }
    }

    @Transactional
    public AntDto antLineup(int index, Lineup lineup) {
        PlayerProfile p = playing();
        if (index < 0 || index >= TEAMS || lineup == null || lineup.slots() == null) throw new IllegalArgumentException("Đội hình không hợp lệ.");
        OriginalModeRun row = store.row(p.getId(), ANT);
        AntRun run = antRun(row);
        Set<Long> used = new HashSet<>();
        IntStream.range(0, TEAMS).filter(i -> i != index && run.teams[i] != null).forEach(i -> used.addAll(ids(run.teams[i])));
        if (ids(lineup).stream().anyMatch(id -> !used.add(id))) throw new IllegalArgumentException("Anh Hùng đã ra trận ở đội khác.");
        run.teams[index] = lineup;
        if (toTeam(p, lineup) == null) throw new IllegalArgumentException("Chưa bày trận");
        store.save(row, 0, run);
        return antView(p, row, run);
    }

    /** Button_change: đổi chỗ đội a và đội a + 1. */
    @Transactional
    public AntDto antSwap(int a) {
        PlayerProfile p = playing();
        if (a < 0 || a >= TEAMS - 1) throw new IllegalArgumentException("Đội hình không hợp lệ.");
        OriginalModeRun row = store.row(p.getId(), ANT);
        AntRun run = antRun(row);
        Lineup x = run.teams[a];
        run.teams[a] = run.teams[a + 1];
        run.teams[a + 1] = x;
        store.save(row, 0, run);
        return antView(p, row, run);
    }

    private static List<Long> ids(Lineup l) {
        List<Long> out = new ArrayList<>(l.slots().stream().filter(id -> id != null && id > 0).toList());
        if (l.relief() != null && l.relief() > 0) out.add(l.relief());
        return out;
    }

    /** Bỏ tướng không còn; null khi đội trống. */
    private RunTeam toTeam(PlayerProfile p, Lineup l) {
        if (l == null) return null;
        FormationPattern.valueOf(l.pattern());
        Set<Long> owned = new HashSet<>();
        heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).forEach(h -> owned.add(h.getId()));
        List<Member> members = new ArrayList<>();
        for (int i = 0; i < Math.min(FormationPattern.MAX_TEAM_SIZE, l.slots().size()); i++) {
            Long id = l.slots().get(i);
            if (id != null && owned.contains(id)) members.add(new Member(i, id, null, 1.0, 0, 0));
        }
        if (members.isEmpty()) return null;
        if (l.relief() != null && runTeams.reliefOpen(p) && owned.contains(l.relief())) members.add(new Member(RunTeamService.RELIEF, l.relief(), null, 1.0, 0, 0));
        return new RunTeam(l.pattern(), members);
    }

    @Transactional
    public AntFightDto antFight() {
        PlayerProfile p = playing();
        OriginalModeRun row = store.row(p.getId(), ANT);
        AntRun run = antRun(row);
        int level = (int) row.getScore() + 1;
        Ant a = catalog.ant(level);
        if (a == null) throw new IllegalStateException("Đã vượt toàn bộ ải.");
        long hunter = store.row(p.getId(), HUNTER).getScore();
        if (hunter < a.need()) throw new IllegalStateException("Cần vượt Thợ Săn × Thí Luyện ải " + a.need() + " (hiện tại: " + hunter + ")");
        List<RunTeam> teams = Arrays.stream(run.teams).map(l -> toTeam(p, l)).toList();
        if (teams.stream().anyMatch(Objects::isNull)) throw new IllegalArgumentException("Cần bày trận đủ 3 đội.");
        List<BattleReportDto> sims = new ArrayList<>();
        for (int i = 0; i < TEAMS; i++) {
            Guard g = catalog.guard(a.skills().get(i));
            BattleReportDto sim = battles.fightWithTeam(runTeams.build(p, teams.get(i)).team(), "Chưa bày trận", a.teams().get(i), catalog.book()::monster, catalog.book()::skill, level,
                    "ANTMAN_" + level + "_" + (i + 1), "Vua Kiến ải " + level + " • Đội " + (i + 1), ANT_GROUND, false, System.nanoTime() + i, ROUNDS, u -> RunRelicKit.apply(List.of(u), List.of(g.relic())));
            sims.add(sim);
            if (!sim.victory()) break;
        }
        boolean won = sims.stream().allMatch(BattleReportDto::victory);
        List<GrantedItem> award = List.of();
        if (won) {
            award = items.grant(p, items.roll(a.reward(), rng));
            passed(row, run);
        }
        return new AntFightDto(won, sims, award, antView(p, row, run));
    }

    private AntDto antView(PlayerProfile p, OriginalModeRun row, AntRun run) {
        int done = (int) row.getScore();
        Ant a = catalog.ant(done + 1);
        List<AntTeamDto> teams = Arrays.stream(run.teams).map(l -> {
            RunTeam t = toTeam(p, l);
            return new AntTeamDto(l, t == null ? 0 : runTeams.build(p, t).all().stream().mapToLong(CombatUnit::getCombatPower).sum(), t == null ? List.of() : runTeams.view(t));
        }).toList();
        return new AntDto(a == null ? 0 : done + 1, done, catalog.ants(), a == null ? 0 : a.need(), (int) store.row(p.getId(), HUNTER).getScore(),
                a == null ? List.of() : items.preview(a.reward()), a == null ? List.of() : a.skills().stream().map(catalog::guard)
                .map(g -> new GuardDto(g.name(), g.icon(), g.level(), g.quality(), g.text())).toList(), teams,
                catalog.heads().stream().map(h -> new HeadDto(h.level(), h.icon(), h.quality(), h.name(), done >= h.level())).toList());
    }

    private List<FoeDto> foes(List<MonsterSpawn> spawns) {
        return spawns.stream().map(s -> catalog.book().monster(s.monsterId())).map((Monster m) -> new FoeDto(m.name(), String.valueOf(m.shapeId()), m.quality(), m.race(), m.star(), m.level())).toList();
    }
}
