package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalNationalCatalog;
import com.academy.arena.domain.catalog.OriginalNationalCatalog.HeroSpec;
import com.academy.arena.domain.catalog.OriginalNationalCatalog.PercentReward;
import com.academy.arena.domain.catalog.OriginalNationalCatalog.Points;
import com.academy.arena.domain.catalog.OriginalNationalCatalog.Talent;
import com.academy.arena.domain.catalog.OriginalNationalCatalog.Tier;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.repository.OriginalModeRunRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.stream.IntStream;

/**
 * Đấu Trường Toàn Dân (UIAllHero*.lua, Luật 78): mọi tướng đều mượn được, cấp và sao theo bậc nên hai bên công bằng; bậc cao thì 2–3 đội đánh luân phiên.
 * Mùa giải tính theo tuần, đối thủ là người chơi khác, thiếu thì máy. Quy ước Q61.
 */
@Service
public class OriginalNationalService {

    private static final Logger log = LoggerFactory.getLogger(OriginalNationalService.class);

    static final String MODE = "NATIONAL";
    private static final int OPEN_AT = 105;
    private static final int CLOSE_AT = 723;
    private static final int ROUNDS = 20;
    private static final int FIGHT_GROUND = 10002;
    private static final int MAIL_RANK = 51;
    private static final int MAIL_TIER = 52;
    private static final int MAX_TEAMS = 3;
    private static final int MAX_LOGS = 20;
    /** TAB_Buffer[1102101]: thua liên tiếp thì công, thủ +5%. */
    private static final double LOSE_BUFF = 0.05;
    /** Nhiệm vụ ngày do server gốc gửi, không có trong bảng: loại 1 = số trận, 2 = số trận thắng. */
    private static final int[][] TASKS = {{1, 1, 10}, {1, 3, 20}, {1, 5, 30}, {2, 1, 15}, {2, 3, 30}, {2, 5, 45}};
    private static final int TASK_ITEM = 1001;
    private static final List<String> BOT_NAMES = List.of("Tinh Hà", "Lưu Quang", "Dạ Vũ", "Phong Linh", "Hàn Nguyệt", "Viêm Dương", "Lạc Anh", "Thanh Vân", "Mặc Vũ", "Băng Tâm", "Cô Lang", "Tử Yên");

    // ------------------------------------------------------------------ dữ liệu lưu

    /** slots, relief: id tướng gốc, 0 là trống; artifact: Thần Khí 1..5 của đội. */
    public record Team(String pattern, List<Integer> slots, int relief, int artifact) { }

    /** Đối thủ đã bắt cặp; playerId null là máy. */
    public record Rival(Long playerId, String name, int level, String avatarKey, int frame, int score, List<Team> teams) { }

    public record Person(String name, int level, String avatarKey, int frame, int score, int delta, long power) { }

    /** Một hiệp luân phiên: đội công a gặp đội thủ d. */
    public record Bout(int attacker, int defender, boolean win, int rounds) { }

    /** Đủ dữ liệu để dựng lại trận khi xem lại: trận đấu chỉ phụ thuộc đội hình, bậc và seed. */
    public record Log(long id, long time, boolean attack, boolean win, Person me, Person foe, List<Team> attackTeams, List<Team> defendTeams, int attackTier, int defendTier, double buff, long seed,
                      List<Bout> bouts) { }

    public static class Run {
        public int score;
        public Set<Integer> boxes = new HashSet<>();
        public List<Team> teams = new ArrayList<>();
        public int loseStreak;
        public Rival rival;
        public int rematches;
        public long matchedAt;
        public List<Log> logs = new ArrayList<>();
        public boolean fought;
        /** Có chiến báo phòng thủ chưa xem. */
        public boolean redLog;
        // theo ngày
        public long day;
        public int fights;
        public int wins;
        public int used;
        public int bought;
        public int defUp;
        public int defDown;
        public Set<Integer> tasks = new HashSet<>();
    }

    // ------------------------------------------------------------------ dữ liệu trả về

    public record TierDto(int id, String name, int from, int to, int pic, int box, int teams, int people, boolean reached, boolean claimed, List<ItemDto> reward) { }

    public record TaskDto(int index, int type, int need, int have, boolean claimed, List<ItemDto> reward) { }

    public record HeroDto(int heroId, String name, String modelId, int quality, int race, int type, int stars, int level) { }

    public record TeamDto(String pattern, int formationId, List<HeroDto> heroes, HeroDto relief, int artifact, long power) { }

    public record RivalDto(Person info, int tier, List<TeamDto> teams, int rematches, long secondsLeft) { }

    public record NationalDto(boolean open, String openText, boolean running, long secondsLeft, int score, int tier, int level, int stars, int tries, int buys, int price, boolean loseBuff,
                              List<TierDto> tiers, List<TaskDto> tasks, List<Team> teams, List<TeamDto> mine, RivalDto rival, boolean redLog, List<ArtifactDto> artifacts, Person self) { }

    public record ArtifactDto(int id, String name, int icon) { }

    public record AwardDto(List<GrantedItem> award, NationalDto national) { }

    public record FightDto(boolean victory, List<BattleReportDto> battles, List<Bout> bouts, List<GrantedItem> award, int before, int after, int passed, NationalDto national) { }

    public record LogDto(long id, long time, boolean attack, boolean win, Person me, Person foe, List<TeamDto> mine, List<TeamDto> foes, List<Bout> bouts) { }

    public record RankRewardsDto(int percent, List<PercentDto> rows) { }

    public record PercentDto(int from, int to, List<ItemDto> reward) { }

    public record SkillDto(String name, long icon, int quality, int level, String text) { }

    public record HeroInfoDto(HeroDto hero, int breakthrough, HeroStatsDto stats, List<SkillDto> skills, List<SkillDto> talents) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalModeRunRepository runRepo;
    private final OriginalNationalCatalog catalog;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalArenaOpponentFactory heroFactory;
    private final OriginalHeroCombatProfileService profiles;
    private final OriginalArtifactService artifacts;
    private final StatCalculatorService statCalc;
    private final CombatEngineService combat;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final OriginalMailService mails;
    private final RankService ranks;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalNationalService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, OriginalModeRunRepository runRepo, OriginalNationalCatalog catalog,
                                   OriginalHeroCatalog heroCatalog, OriginalArenaOpponentFactory heroFactory, OriginalHeroCombatProfileService profiles, OriginalArtifactService artifacts,
                                   StatCalculatorService statCalc, CombatEngineService combat, ModeRunStore store, ModeItemService items, OriginalMailService mails, RankService ranks) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.runRepo = runRepo;
        this.catalog = catalog;
        this.heroCatalog = heroCatalog;
        this.heroFactory = heroFactory;
        this.profiles = profiles;
        this.artifacts = artifacts;
        this.statCalc = statCalc;
        this.combat = combat;
        this.store = store;
        this.items = items;
        this.mails = mails;
        this.ranks = ranks;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ mùa giải

    private LocalDateTime now() { return LocalDateTime.now(clock.withZone(GameTime.zone())); }

    private ModeWeek week() { return ModeWeek.of(now(), OPEN_AT, CLOSE_AT); }

    @Scheduled(fixedDelayString = "${academy.national.tick-ms:60000}")
    public void tick() {
        try {
            settleSeason();
        } catch (RuntimeException ex) {
            log.warn("Đấu Trường Toàn Dân: chưa phát được thưởng mùa, sẽ thử lại", ex);
        }
    }

    /** Thư 51 theo % xếp hạng trong số người có đánh, thư 52 bù thưởng bậc chưa nhận. */
    public void settleSeason() {
        long day = week().closedDay();
        int total = runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, day, 0).size();
        store.settle(MODE, day, (row, rank) -> {
            int percent = percentOf(rank, total);
            PercentReward r = catalog.rewardOf(percent);
            mails.sendSystemMail(row.getPlayerId(), MAIL_RANK, List.of(String.valueOf(percent)), items.roll(r.dropId(), rng));
            Run run = store.read(row, Run.class);
            List<ItemStack> missed = new ArrayList<>();
            for (Tier t : catalog.tiers()) if (t.dropId() > 0 && run.score >= t.from() && !run.boxes.contains(t.id())) missed.addAll(items.roll(t.dropId(), rng));
            if (!missed.isEmpty()) mails.sendSystemMail(row.getPlayerId(), MAIL_TIER, List.of(), ModeItemService.merge(missed));
        });
    }

    private static int percentOf(int rank, int total) { return Math.max(1, Math.min(100, (int) Math.ceil(rank * 100.0 / Math.max(1, total)))); }

    private final class Ctx {
        final PlayerProfile p;
        final OriginalModeRun row;
        final Run run;

        Ctx(PlayerProfile p) {
            this.p = p;
            row = store.row(p.getId(), MODE);
            Run old = store.read(row, Run.class);
            if (old == null || row.getPeriodDay() != week().day()) {
                run = new Run();
                run.score = catalog.startScore();
                if (old != null) run.teams = old.teams;
            } else run = old;
            rollDay(run);
        }

        void save() { store(row, run); }
    }

    private void rollDay(Run run) {
        long today = GameTime.today().toEpochDay();
        if (run.day == today) return;
        run.day = today;
        run.fights = run.wins = run.used = run.bought = run.defUp = run.defDown = 0;
        run.tasks = new HashSet<>();
    }

    /** Chỉ người đã đánh hoặc đã bị đánh trong mùa mới có điểm xếp hạng. */
    private void store(OriginalModeRun row, Run run) {
        long score = run.fought ? Math.max(1, run.score) : 0;
        if (row.getScore() != score) {
            row.setScore(score);
            row.setScoreAt(clock.millis());
        }
        store.save(row, week().day(), run);
    }

    private Ctx playing() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        if (!week().running()) throw new IllegalStateException("Mùa giải mới mở lúc 5:00 thứ Hai.");
        return new Ctx(p);
    }

    private String openText() { return "Lv " + catalog.openLevel() + " mở"; }

    @Transactional
    public NationalDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) return new NationalDto(false, openText(), false, 0, 0, 0, 0, 0, 0, 0, 0, false, List.of(), List.of(), List.of(), List.of(), null, false, List.of(), null);
        Ctx c = new Ctx(p);
        c.save();
        return view(c);
    }

    // ------------------------------------------------------------------ đội hình

    /** Mỗi tướng chỉ ra trận ở một đội; tướng vừa xếp vào đội này rời đội khác. */
    @Transactional
    public NationalDto saveTeam(int index, Team team) {
        Ctx c = playing();
        if (index < 0 || index >= MAX_TEAMS || team == null || team.slots() == null) throw new IllegalArgumentException("Đội hình không hợp lệ.");
        String pattern = FormationPattern.valueOf(team.pattern()).name();
        List<Integer> slots = new ArrayList<>(Collections.nCopies(FormationPattern.MAX_TEAM_SIZE, 0));
        Set<Integer> used = new HashSet<>();
        for (int i = 0; i < Math.min(slots.size(), team.slots().size()); i++) {
            int id = Objects.requireNonNullElse(team.slots().get(i), 0);
            if (id == 0) continue;
            if (!catalog.has(id) || !used.add(id)) throw new IllegalArgumentException("Đội hình có tướng không hợp lệ.");
            slots.set(i, id);
        }
        if (used.isEmpty()) throw new IllegalArgumentException("Chưa bày trận");
        int relief = team.relief() != 0 && catalog.has(team.relief()) && used.add(team.relief()) ? team.relief() : 0;
        int artifact = catalog.artifacts().contains(team.artifact()) ? team.artifact() : catalog.artifacts().get(0);
        while (c.run.teams.size() <= index) c.run.teams.add(new Team(FormationPattern.APK_RING_WIND.name(), Collections.nCopies(FormationPattern.MAX_TEAM_SIZE, 0), 0, artifact));
        for (int i = 0; i < c.run.teams.size(); i++) {
            Team t = c.run.teams.get(i);
            if (i != index) c.run.teams.set(i, new Team(t.pattern(), t.slots().stream().map(h -> used.contains(h) ? 0 : h).toList(), used.contains(t.relief()) ? 0 : t.relief(), t.artifact()));
        }
        c.run.teams.set(index, new Team(pattern, slots, relief, artifact));
        c.save();
        return view(c);
    }

    private static boolean filled(Team t) { return t.slots().stream().anyMatch(h -> h != 0); }

    /** Các đội ra trận ở bậc này; thiếu đội nào thì chưa đủ điều kiện đánh. */
    private static List<Team> lineup(Run run, Tier tier) {
        List<Team> out = run.teams.stream().limit(tier.teams()).toList();
        return out.size() == tier.teams() && out.stream().allMatch(OriginalNationalService::filled) ? out : List.of();
    }

    // ------------------------------------------------------------------ bắt cặp

    /** COMPETITION_MATCHING: lần đầu tốn 1 lượt, bắt cặp lại tối đa 3 lần. */
    @Transactional
    public NationalDto match() {
        Ctx c = playing();
        Tier tier = catalog.tierOf(c.run.score);
        if (lineup(c.run, tier).isEmpty()) throw new IllegalStateException("Mọi đội hình ra trận (Bao gồm nhiều đội hình) đều cần bố trí anh hùng cho phe ta");
        if (c.run.rival == null) {
            if (c.run.used >= catalog.freeTries() + c.run.bought) throw new IllegalStateException("Đã hết lượt khiêu chiến");
            c.run.used++;
            c.run.rematches = 0;
        } else {
            if (c.run.rematches >= catalog.rematch()) throw new IllegalStateException("Đã hết lượt bắt cặp lại");
            c.run.rematches++;
        }
        c.run.rival = find(c, tier, c.run.rival);
        c.run.matchedAt = clock.millis();
        c.save();
        return view(c);
    }

    /** Người chơi thật cùng bậc được ưu tiên (TAB_GlobleValue[10230]), điểm càng gần càng dễ gặp; máy bù cho đủ 30 ứng viên. */
    private Rival find(Ctx c, Tier tier, Rival skip) {
        List<Rival> pool = new ArrayList<>();
        List<Integer> weights = new ArrayList<>();
        for (OriginalModeRun row : runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week().day(), 0)) {
            if (row.getPlayerId().equals(c.p.getId()) || skip != null && row.getPlayerId().equals(skip.playerId())) continue;
            Run r = store.read(row, Run.class);
            Tier t = catalog.tierOf(r.score);
            List<Team> teams = lineup(r, t);
            // hai bên phải cùng số đội mới đánh luân phiên cân được
            if (teams.isEmpty() || t.teams() != tier.teams()) continue;
            int w = catalog.searchWeight(r.score - c.run.score) + (t.id() == tier.id() ? catalog.sameTierWeight() : 0);
            if (w <= 0) continue;
            PlayerProfile p = playerRepo.findById(row.getPlayerId()).orElse(null);
            if (p == null) continue;
            RankEntryDto e = ranks.row(p, 0, r.score, false);
            pool.add(new Rival(p.getId(), e.name(), e.level(), e.avatarKey(), e.avatarFrameIcon(), r.score, teams));
            weights.add(w);
        }
        for (int i = pool.size(); i < catalog.pool(); i++) {
            pool.add(null);
            weights.add(Math.max(1, catalog.searchWeight(rng.nextInt(201) - 100)));
        }
        int pick = ModeItemService.weighted(IntStream.range(0, pool.size()).boxed().toList(), weights::get, rng);
        return pool.get(pick) != null ? pool.get(pick) : bot(c, tier);
    }

    /** Máy: mỗi đội một hệ trong u_RobotHero, đỡ đòn đứng trước. */
    private Rival bot(Ctx c, Tier tier) {
        List<List<Integer>> races = new ArrayList<>(catalog.robots());
        Collections.shuffle(races, rng);
        List<FormationPattern> patterns = Arrays.stream(FormationPattern.values()).filter(FormationPattern::isOriginalApkArrangement).toList();
        List<Team> teams = new ArrayList<>();
        for (int i = 0; i < tier.teams(); i++) {
            List<Integer> heroes = new ArrayList<>(races.get(i));
            Collections.shuffle(heroes, rng);
            FormationPattern pattern = patterns.get(rng.nextInt(patterns.size()));
            List<Integer> front = IntStream.range(0, FormationPattern.MAX_TEAM_SIZE).boxed().sorted(java.util.Comparator.comparingInt(s -> pattern.getGridCellForSlot(s) / 3)).toList();
            List<Integer> five = heroes.subList(0, FormationPattern.MAX_TEAM_SIZE).stream().sorted(java.util.Comparator.comparingInt(h -> typeOf(h) == 3 ? 0 : 1)).toList();
            List<Integer> slots = new ArrayList<>(Collections.nCopies(five.size(), 0));
            for (int k = 0; k < five.size(); k++) slots.set(front.get(k), five.get(k));
            teams.add(new Team(pattern.name(), slots, heroes.get(FormationPattern.MAX_TEAM_SIZE), catalog.artifacts().get(rng.nextInt(catalog.artifacts().size()))));
        }
        int score = (int) Math.max(Math.max(1, tier.from()), Math.min(Math.min(tier.to(), 9999), c.run.score + rng.nextInt(201) - 100));
        String head = "herohead_" + heroCatalog.getHero(teams.get(0).slots().stream().filter(h -> h != 0).findFirst().orElseThrow()).path("modelId").asText();
        return new Rival(null, BOT_NAMES.get(rng.nextInt(BOT_NAMES.size())), Math.max(catalog.openLevel(), c.p.getPlayerLevel() + rng.nextInt(21) - 10), head, 1, score, teams);
    }

    private int typeOf(int heroId) { return heroCatalog.getHero(heroId).path("type").asInt(); }

    // ------------------------------------------------------------------ trận đấu

    private record Side(List<CombatUnit> units, CombatUnit relief, FactionAuraDto aura, CombatEngineService.ArtifactCombatSpec artifact) {
        boolean alive() { return units.stream().anyMatch(CombatUnit::isAlive); }
        long power() { return units.stream().mapToLong(CombatUnit::getCombatPower).sum() + (relief == null ? 0L : relief.getCombatPower()); }
    }

    /** Dựng lại cả đội cho mỗi trận, mang HP và hồi chiêu của trận trước (carry: ô → HP, hồi chiêu). */
    private Side build(Team team, int tier, double buff, boolean playerSide, Map<Integer, double[]> carry) {
        Tier t = catalog.tier(tier);
        FormationPattern pattern = FormationPattern.valueOf(team.pattern());
        Map<Integer, Long> attrs = new HashMap<>();
        for (int id : catalog.artifacts()) artifacts.fixedAttrs(id, t.artifactLv(), t.artifactSkill(), t.artifactRefine()).forEach((k, v) -> attrs.merge(k, v, Long::sum));
        CombatEngineService.ArtifactCombatSpec spec = artifacts.fixedSpec(team.artifact(), t.artifactSkill(), t.artifactRefine());
        List<Faction> factions = team.slots().stream().filter(h -> h != 0).map(h -> OriginalHeroStatCalculatorService.mapRaceToFaction(heroCatalog.getHero(h).path("race").asInt())).toList();
        FactionAuraDto aura = statCalc.computeFactionAura(factions);
        List<CombatUnit> units = new ArrayList<>();
        for (int i = 0; i < team.slots().size(); i++) {
            double[] c = carry.getOrDefault(i, FRESH);
            if (team.slots().get(i) != 0 && c[0] > 0) units.add(unit(team.slots().get(i), t, attrs, spec, pattern.getGridCellForSlot(i), pattern, aura, buff, playerSide, c));
        }
        double[] rc = carry.getOrDefault(RunTeamService.RELIEF, FRESH);
        CombatUnit relief = team.relief() == 0 || rc[0] <= 0 ? null : unit(team.relief(), t, attrs, spec, FREE_CELL, pattern, aura, buff, playerSide, rc);
        return new Side(units, relief, aura, spec);
    }

    private static final double[] FRESH = {1.0, 0, 0};
    /** Viện Quân chưa vào sân nên chưa có ô; engine đặt vào ô của tướng ngã xuống. */
    private static final int FREE_CELL = 4;

    private CombatUnit unit(int heroId, Tier t, Map<Integer, Long> attrs, CombatEngineService.ArtifactCombatSpec spec, int cell, FormationPattern pattern, FactionAuraDto aura, double buff,
                            boolean playerSide, double[] carry) {
        HeroSpec h = catalog.hero(heroId, t.id());
        CombatUnit u = heroFactory.heroUnit(heroId, h.level(), h.stars(), h.breakthrough(), h.talents(), attrs, spec, cell, pattern, aura, playerSide);
        if (buff > 0) {
            u.boostStat(3, buff);
            u.boostStat(4, buff);
        }
        if (carry != FRESH) u.carryIn(carry[0], (int) carry[1], (int) carry[2]);
        return u;
    }

    private static Map<Integer, double[]> carry(Team team, Map<Integer, double[]> before, Side side) {
        Map<Integer, double[]> out = new HashMap<>();
        var it = side.units().iterator();
        for (int i = 0; i < team.slots().size(); i++) {
            if (team.slots().get(i) != 0) out.put(i, before.getOrDefault(i, FRESH)[0] > 0 ? state(it.next()) : new double[]{0, 0, 0});
        }
        if (team.relief() != 0) out.put(RunTeamService.RELIEF, side.relief() == null ? new double[]{0, 0, 0} : state(side.relief()));
        return out;
    }

    private static double[] state(CombatUnit u) { return new double[]{RivalSquadService.hpOf(u), u.getSkill1Cd(), u.getSkill2Cd()}; }

    private record Relay(List<BattleReportDto> battles, List<Bout> bouts, boolean victory) { }

    /** Đánh luân phiên: đội thua bị loại, đội thắng giữ HP và hồi chiêu gặp đội kế tiếp. Hết 20 hiệp thì bên gây sát thương cao hơn thắng. */
    private Relay relay(List<Team> attack, int attackTier, double buff, List<Team> defend, int defendTier, long seed) {
        List<BattleReportDto> battles = new ArrayList<>();
        List<Bout> bouts = new ArrayList<>();
        int a = 0;
        int d = 0;
        Map<Integer, double[]> mine = Map.of();
        Map<Integer, double[]> theirs = Map.of();
        while (a < attack.size() && d < defend.size()) {
            Side x = build(attack.get(a), attackTier, buff, true, mine);
            Side y = build(defend.get(d), defendTier, 0, false, theirs);
            BattleReportDto sim = combat.simulateVersus(bouts.size() + 1, "NATIONAL_" + bouts.size(), "Đội " + (a + 1) + " vs Đội " + (d + 1), "fightground_" + FIGHT_GROUND,
                    x.units(), y.units(), x.aura(), y.aura(), seed + bouts.size(), new CombatEngineService.SideLoadout(x.artifact(), null, null, null, x.relief()),
                    new CombatEngineService.SideLoadout(y.artifact(), null, null, null, y.relief()), ROUNDS,
                    CombatEngineService.PVP_BALANCE_ROUND);
            boolean win = x.alive() && y.alive() ? damage(sim, "P_") >= damage(sim, "E_") : x.alive();
            battles.add(win == sim.victory() ? sim : OriginalChampionEngine.withVictory(sim, win));
            bouts.add(new Bout(a, d, win, sim.totalRounds()));
            if (win) {
                mine = carry(attack.get(a), mine, x);
                d++;
                theirs = Map.of();
            } else {
                theirs = carry(defend.get(d), theirs, y);
                a++;
                mine = Map.of();
            }
        }
        return new Relay(battles, bouts, d >= defend.size());
    }

    private static long damage(BattleReportDto sim, String side) {
        return sim.events().stream().filter(e -> e.type() == BattleEventType.BASIC_ATTACK || e.type() == BattleEventType.ACTIVE_SKILL || e.type() == BattleEventType.ULTIMATE
                        || e.type() == BattleEventType.PASSIVE_TRIGGER || e.type() == BattleEventType.DOT_TICK || e.type() == BattleEventType.ARTIFACT_SKILL)
                .filter(e -> e.targetUnitId() != null && !e.targetUnitId().startsWith(side)).mapToLong(e -> Math.max(0, e.amount())).sum();
    }

    /** COMPETITION_CHALLENGE. */
    @Transactional
    public FightDto fight() {
        Ctx c = playing();
        Run run = c.run;
        Rival foe = run.rival;
        if (foe == null) throw new IllegalStateException("Chưa bắt cặp được đối thủ.");
        Tier tier = catalog.tierOf(run.score);
        List<Team> mine = lineup(run, tier);
        if (mine.isEmpty()) throw new IllegalStateException("Mọi đội hình ra trận (Bao gồm nhiều đội hình) đều cần bố trí anh hùng cho phe ta");
        Tier foeTier = catalog.tierOf(foe.score());
        double buff = run.loseStreak >= catalog.loseStreak() ? LOSE_BUFF : 0;
        long seed = rng.nextLong() >>> 8;
        Relay r = relay(mine, tier.id(), buff, foe.teams(), foeTier.id(), seed);
        Points pts = catalog.points(run.score, foe.score());
        int before = run.score;
        run.score = Math.max(0, run.score + (r.victory() ? pts.win() : -pts.lose()));
        run.loseStreak = r.victory() ? 0 : run.loseStreak + 1;
        run.fights++;
        if (r.victory()) run.wins++;
        run.fought = true;
        run.rival = null;
        RankEntryDto e = ranks.row(c.p, 0, run.score, true);
        Person me = new Person(e.name(), e.level(), e.avatarKey(), e.avatarFrameIcon(), run.score, run.score - before, power(mine, tier.id()));
        Person other = new Person(foe.name(), foe.level(), foe.avatarKey(), foe.frame(), foe.score(), 0, power(foe.teams(), foeTier.id()));
        if (foe.playerId() != null) other = defend(foe, other, me, r, pts, mine, tier.id(), foeTier.id(), buff, seed);
        addLog(run, new Log(clock.millis(), clock.millis(), true, r.victory(), me, other, mine, foe.teams(), tier.id(), foeTier.id(), buff, seed, r.bouts()));
        List<GrantedItem> award = items.grant(c.p, items.roll(r.victory() ? tier.winDrop() : tier.loseDrop(), rng));
        long above = Math.max(0, passed(before, run.score, c.p.getId()));
        c.save();
        return new FightDto(r.victory(), r.battles(), r.bouts(), award, before, run.score, (int) above, view(c));
    }

    /** Số người chơi vừa vượt qua khi lên điểm (UIAllHeroWin: Text_player_num). */
    private long passed(int before, int after, Long me) {
        return runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week().day(), 0).stream()
                .filter(r -> !r.getPlayerId().equals(me) && r.getScore() >= before && r.getScore() < after).count();
    }

    private long power(List<Team> teams, int tier) { return teams.stream().mapToLong(t -> build(t, tier, 0, true, Map.of()).power()).sum(); }

    /** Bên thủ cũng đổi điểm nhưng mỗi ngày tăng, giảm tối đa 600. */
    private Person defend(Rival foe, Person info, Person attacker, Relay r, Points pts, List<Team> attack, int attackTier, int defendTier, double buff, long seed) {
        OriginalModeRun row = store.row(foe.playerId(), MODE);
        Run run = store.read(row, Run.class);
        if (run == null || row.getPeriodDay() != week().day()) return info;
        rollDay(run);
        int delta;
        if (r.victory()) {
            delta = -Math.min(Math.min(pts.defLose(), catalog.defDown() - run.defDown), run.score);
            run.defDown -= delta;
        } else {
            delta = Math.min(pts.defWin(), catalog.defUp() - run.defUp);
            run.defUp += delta;
        }
        run.score += delta;
        Person me = new Person(info.name(), info.level(), info.avatarKey(), info.frame(), run.score, delta, info.power());
        addLog(run, new Log(clock.millis(), clock.millis(), false, !r.victory(), me, attacker, attack, foe.teams(), attackTier, defendTier, buff, seed, r.bouts()));
        run.redLog = true;
        store(row, run);
        return me;
    }

    private static void addLog(Run run, Log log) {
        run.logs.add(0, log);
        while (run.logs.size() > MAX_LOGS) run.logs.remove(run.logs.size() - 1);
    }

    // ------------------------------------------------------------------ lượt, thưởng

    @Transactional
    public NationalDto buy() {
        Ctx c = playing();
        if (c.run.bought >= catalog.buyTries()) throw new IllegalStateException("Lượt mua không đủ");
        int cost = catalog.price(c.run.bought);
        if (c.p.getGems() < cost) throw new IllegalStateException("Kim Cương không đủ (cần " + cost + ").");
        c.p.setGems(c.p.getGems() - cost);
        playerRepo.save(c.p);
        c.run.bought++;
        c.save();
        return view(c);
    }

    @Transactional
    public AwardDto claimBox(int tierId) {
        Ctx c = playing();
        Tier t = catalog.tiers().stream().filter(x -> x.id() == tierId && x.dropId() > 0).findFirst().orElseThrow(() -> new IllegalArgumentException("Bậc này không có rương."));
        if (c.run.score < t.from()) throw new IllegalStateException("Chưa đạt " + t.name() + ".");
        if (!c.run.boxes.add(tierId)) throw new IllegalStateException("Đã nhận thưởng này.");
        List<GrantedItem> award = items.grant(c.p, items.roll(t.dropId(), rng));
        c.save();
        return new AwardDto(award, view(c));
    }

    @Transactional
    public AwardDto claimTask(int index) {
        Ctx c = playing();
        if (index < 0 || index >= TASKS.length) throw new IllegalArgumentException("Không có nhiệm vụ này.");
        int[] t = TASKS[index];
        if ((t[0] == 1 ? c.run.fights : c.run.wins) < t[1]) throw new IllegalStateException("Chưa hoàn thành nhiệm vụ.");
        if (!c.run.tasks.add(index)) throw new IllegalStateException("Đã nhận thưởng này.");
        List<GrantedItem> award = items.grant(c.p, List.of(new ItemStack(TASK_ITEM, t[2])));
        c.save();
        return new AwardDto(award, view(c));
    }

    // ------------------------------------------------------------------ xem

    @Transactional
    public List<LogDto> logs() {
        Ctx c = new Ctx(bootstrap.getOrCreateDefaultPlayerForUpdate());
        c.run.redLog = false;
        c.save();
        return c.run.logs.stream().map(l -> {
            List<TeamDto> atk = teamDtos(l.attackTeams(), l.attackTier());
            List<TeamDto> def = teamDtos(l.defendTeams(), l.defendTier());
            return new LogDto(l.id(), l.time(), l.attack(), l.win(), l.me(), l.foe(), l.attack() ? atk : def, l.attack() ? def : atk, l.bouts());
        }).toList();
    }

    /** Dựng lại trận từ đội hình và seed đã lưu; bên công luôn ở bên trái. */
    @Transactional(readOnly = true)
    public BattleReportDto replay(long logId, int bout) {
        Run run = store.read(store.row(bootstrap.getOrCreateDefaultPlayer().getId(), MODE), Run.class);
        Log l = run == null ? null : run.logs.stream().filter(x -> x.id() == logId).findFirst().orElse(null);
        if (l == null) throw new IllegalArgumentException("Không còn ghi hình trận này.");
        List<BattleReportDto> all = relay(l.attackTeams(), l.attackTier(), l.buff(), l.defendTeams(), l.defendTier(), l.seed()).battles();
        if (bout < 0 || bout >= all.size()) throw new IllegalArgumentException("Không có trận này.");
        return all.get(bout);
    }

    /** COMPETITION_RANK: người chơi đang ở một bậc, điểm cao trước. */
    @Transactional
    public List<RankEntryDto> people(int tierId) {
        Tier t = catalog.tier(tierId);
        long me = bootstrap.getOrCreateDefaultPlayer().getId();
        List<RankEntryDto> out = new ArrayList<>();
        for (OriginalModeRun r : runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week().day(), 0)) {
            if (r.getScore() < t.from() || r.getScore() > t.to() || out.size() >= 100) continue;
            playerRepo.findById(r.getPlayerId()).ifPresent(p -> out.add(ranks.row(p, out.size() + 1, r.getScore(), p.getId() == me)));
        }
        return out;
    }

    @Transactional
    public RankRewardsDto rankRewards() {
        long me = bootstrap.getOrCreateDefaultPlayer().getId();
        List<Long> order = runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week().day(), 0).stream().map(OriginalModeRun::getPlayerId).toList();
        int at = order.indexOf(me);
        return new RankRewardsDto(at < 0 ? 100 : percentOf(at + 1, order.size()), catalog.rewards().stream().map(r -> new PercentDto(r.from(), r.to(), items.preview(r.dropId()))).toList());
    }

    /** Thư viện: mọi tướng ở bậc hiện tại. */
    @Transactional
    public List<HeroDto> heroes() {
        int tier = catalog.tierOf(new Ctx(bootstrap.getOrCreateDefaultPlayer()).run.score).id();
        return catalog.heroIds().stream().filter(heroCatalog::contains).map(h -> heroDto(h, tier)).toList();
    }

    @Transactional
    public HeroInfoDto hero(int heroId) {
        if (!catalog.has(heroId)) throw new IllegalArgumentException("Không có Anh Hùng này.");
        Tier tier = catalog.tierOf(new Ctx(bootstrap.getOrCreateDefaultPlayer()).run.score);
        HeroSpec h = catalog.hero(heroId, tier.id());
        CombatUnit u = build(new Team(FormationPattern.APK_RING_WIND.name(), List.of(heroId), 0, catalog.artifacts().get(0)), tier.id(), 0, true, Map.of()).units().get(0);
        List<SkillDto> skills = profiles.buildSyntheticProfile(heroId, h.level(), h.stars(), h.breakthrough()).skills().stream().filter(s -> s.sourceSkill() != null)
                .map(s -> new SkillDto(s.sourceSkill().name(), s.sourceSkill().iconId(), s.sourceSkill().quality(), s.unlocked() ? s.unlockedLevel() : 0, s.sourceSkill().description())).toList();
        List<SkillDto> talents = h.talents().stream().map(catalog::talent).map((Talent t) -> new SkillDto(t.name(), t.icon(), t.quality(), t.level(), t.text())).toList();
        return new HeroInfoDto(heroDto(heroId, tier.id()), h.breakthrough(), u.getInitialStats(), skills, talents);
    }

    private HeroDto heroDto(int heroId, int tier) {
        var j = heroCatalog.getHero(heroId);
        HeroSpec h = catalog.hero(heroId, tier);
        return new HeroDto(heroId, j.path("originalName").asText(), j.path("modelId").asText(), j.path("quality").asInt(), j.path("race").asInt(), j.path("type").asInt(), h.stars(), h.level());
    }

    private List<TeamDto> teamDtos(List<Team> teams, int tier) {
        return teams.stream().map(t -> new TeamDto(t.pattern(), FormationPattern.valueOf(t.pattern()).getOriginalArrangementId(), t.slots().stream().map(h -> h == 0 ? null : heroDto(h, tier)).toList(),
                t.relief() == 0 ? null : heroDto(t.relief(), tier), t.artifact(), filled(t) ? build(t, tier, 0, true, Map.of()).power() : 0)).toList();
    }

    private NationalDto view(Ctx c) {
        Run run = c.run;
        ModeWeek week = week();
        Tier tier = catalog.tierOf(run.score);
        List<OriginalModeRun> all = runRepo.findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(MODE, week.day(), 0);
        List<TierDto> tiers = catalog.tiers().stream().map(t -> new TierDto(t.id(), t.name(), t.from(), t.to(), t.pic(), t.box(), t.teams(),
                (int) all.stream().filter(r -> r.getScore() >= t.from() && r.getScore() <= t.to()).count(), run.score >= t.from(), run.boxes.contains(t.id()), items.preview(t.dropId()))).toList();
        List<TaskDto> tasks = IntStream.range(0, TASKS.length).mapToObj(i -> new TaskDto(i, TASKS[i][0], TASKS[i][1], Math.min(TASKS[i][1], TASKS[i][0] == 1 ? run.fights : run.wins),
                run.tasks.contains(i), items.items(List.of(new ItemStack(TASK_ITEM, TASKS[i][2]))))).toList();
        RivalDto rival = null;
        if (run.rival != null) {
            Rival r = run.rival;
            int rt = catalog.tierOf(r.score()).id();
            rival = new RivalDto(new Person(r.name(), r.level(), r.avatarKey(), r.frame(), r.score(), 0, 0), rt, teamDtos(r.teams(), rt), catalog.rematch() - run.rematches,
                    Math.max(0, catalog.waitSeconds() - (clock.millis() - run.matchedAt) / 1000));
        }
        RankEntryDto self = ranks.row(c.p, 0, run.score, true);
        return new NationalDto(true, "", week.running(), week.secondsLeft(), run.score, tier.id(), tier.level(), tier.stars(), catalog.freeTries() + run.bought - run.used,
                catalog.buyTries() - run.bought, catalog.price(run.bought), run.loseStreak >= catalog.loseStreak(), tiers, tasks, run.teams, teamDtos(run.teams.stream().limit(tier.teams()).toList(), tier.id()),
                rival, run.redLog, catalog.artifacts().stream().map(id -> new ArtifactDto(id, artifacts.fixedSpec(id, 1, 0).name(), artifacts.fixedSpec(id, 1, 0).shape())).toList(),
                new Person(self.name(), self.level(), self.avatarKey(), self.avatarFrameIcon(), run.score, 0, 0));
    }
}
