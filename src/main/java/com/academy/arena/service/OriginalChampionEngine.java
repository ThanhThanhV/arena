package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalArtifactCatalog;
import com.academy.arena.domain.catalog.OriginalChampionCatalog;
import com.academy.arena.domain.catalog.OriginalChampionCatalog.Round;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalArenaState;
import com.academy.arena.domain.entity.OriginalChampionGuess;
import com.academy.arena.domain.entity.OriginalChampionMatch;
import com.academy.arena.domain.entity.OriginalChampionPlayer;
import com.academy.arena.domain.entity.OriginalChampionTournament;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.OriginalModeLineup;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.BattleEventDto;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalChampionDtos.HeroDto;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalArenaStateRepository;
import com.academy.arena.repository.OriginalChampionGuessRepository;
import com.academy.arena.repository.OriginalChampionMatchRepository;
import com.academy.arena.repository.OriginalChampionPlayerRepository;
import com.academy.arena.repository.OriginalChampionTournamentRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.OriginalModeLineupRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalArenaOpponentFactory.BotSeed;
import com.academy.arena.service.OriginalArenaOpponentFactory.BuiltOpponent;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Supplier;
import java.util.zip.GZIPInputStream;
import java.util.zip.GZIPOutputStream;

/**
 * Chạy Giải Vô Địch Chiến Đấu theo đồng hồ server: 11 vòng TAB_ChampionRule, mỗi vòng chuẩn bị 20s → dự đoán 60s → thi đấu 100s.
 * Trạng thái nằm trong DB nên khởi động lại server giữa giải vẫn chạy tiếp (QUY ƯỚC Q48).
 */
@Component
public class OriginalChampionEngine {

    private static final Logger log = LoggerFactory.getLogger(OriginalChampionEngine.class);

    /** TAB_Mail[21] thưởng tổng kết, TAB_Mail[22] đổi Xu Dự Đoán. */
    static final int MAIL_RANK = 21;
    static final int MAIL_CHIPS = 22;
    /** TAB_GlobleValue[10053]: Xu Dự Đoán đổi thành Danh Vọng Chiến Đấu. */
    static final int ITEM_REPUTATION = 8009;
    static final int SECTIONS = 3;
    static final int KNOCKOUT_FROM = 6;
    private static final int MAX_ENTRANTS = 128;
    private static final int GROUPS = 4;
    private static final int KEEP_DAYS = 7;
    /** Ghép hạt giống trong nhóm 8: 1–8, 4–5 gặp nhau trước, rồi 2–7, 3–6 (nhánh 1,2 → 5; 3,4 → 6; 5,6 → 7). */
    private static final Comparator<Entrant> BY_POWER = Comparator.comparingLong(Entrant::power).reversed().thenComparing(Entrant::key);
    private static final int[][] GROUP_PAIRS = {{0, 7}, {3, 4}, {1, 6}, {2, 5}};
    private static final Set<String> DAMAGE = Set.of("BASIC_ATTACK", "ACTIVE_SKILL", "ULTIMATE", "DOT_TICK", "PASSIVE_TRIGGER");
    private static final List<String> BOT_NAMES = List.of(
            "Hắc Phong", "Lôi Vũ", "Tinh Dạ", "Bạch Hổ", "Thiên Lang", "Huyết Nguyệt", "Phi Ưng", "Lam Băng",
            "Hỏa Vân", "Tử Điện", "Vô Ảnh", "Kim Cang", "Thanh Long", "Mộc Lan", "Tuyết Nhi", "Cuồng Đao");

    /** Tuyển thủ; score = điểm vòng loại + điểm Đấu Trường quy đổi + 1000 mỗi trận thắng vòng trong. */
    public record Entrant(String key, Long playerId, String name, int level, String head, long power, int arenaScore,
                          int score, int fights, int wins, int rank) {
        Entrant withTeam(long newPower, String newHead) {
            return new Entrant(key, playerId, name, level, newHead.isBlank() ? head : newHead, newPower, arenaScore, score, fights, wins, rank);
        }
        Entrant plus(int add, int fight, int win) {
            return new Entrant(key, playerId, name, level, head, power, arenaScore, score + add, fights + fight, wins + win, rank);
        }
        Entrant ranked(int r) {
            return new Entrant(key, playerId, name, level, head, power, arenaScore, score, fights, wins, r);
        }
    }

    /** Đội hình đã khóa của một bên. */
    public record TeamSnap(String pattern, int formationId, List<Long> slots, Long reliefId, long power,
                           int artifactIcon, List<HeroDto> heroes) { }

    private record Side(List<CombatUnit> units, com.academy.arena.dto.FactionAuraDto aura, CombatEngineService.SideLoadout loadout) { }

    private final OriginalChampionCatalog catalog;
    private final OriginalChampionTournamentRepository tournamentRepo;
    private final OriginalChampionMatchRepository matchRepo;
    private final OriginalChampionGuessRepository guessRepo;
    private final OriginalChampionPlayerRepository championPlayerRepo;
    private final OriginalArenaStateRepository arenaRepo;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository heroRepo;
    private final OriginalModeLineupRepository modeLineupRepo;
    private final FormationSlotRepository slotRepo;
    private final OriginalSupportVehicleService vehicleService;
    private final OriginalHeroCatalog heroCatalog;
    private final OriginalArtifactCatalog artifactCatalog;
    private final CombatTeamBuilderService teamBuilder;
    private final CombatEngineService combatEngine;
    private final OriginalArenaOpponentFactory opponentFactory;
    private final OriginalMailService mailService;
    private final ObjectMapper mapper;
    private final TransactionTemplate stepTx;
    private final TransactionTemplate buildTx;
    private final boolean enabled;
    private final int minEntrants;
    private volatile LocalDateTime nextWake = LocalDateTime.MIN;

    public OriginalChampionEngine(OriginalChampionCatalog catalog, OriginalChampionTournamentRepository tournamentRepo,
                                  OriginalChampionMatchRepository matchRepo, OriginalChampionGuessRepository guessRepo,
                                  OriginalChampionPlayerRepository championPlayerRepo, OriginalArenaStateRepository arenaRepo,
                                  PlayerProfileRepository playerRepo, OriginalHeroInstanceRepository heroRepo,
                                  OriginalModeLineupRepository modeLineupRepo, FormationSlotRepository slotRepo,
                                  OriginalSupportVehicleService vehicleService, OriginalHeroCatalog heroCatalog,
                                  OriginalArtifactCatalog artifactCatalog,
                                  CombatTeamBuilderService teamBuilder, CombatEngineService combatEngine,
                                  OriginalArenaOpponentFactory opponentFactory, OriginalMailService mailService,
                                  ObjectMapper mapper, PlatformTransactionManager txManager,
                                  @Value("${academy.champion.enabled:true}") boolean enabled,
                                  @Value("${academy.champion.min-entrants:64}") int minEntrants) {
        this.catalog = catalog;
        this.tournamentRepo = tournamentRepo;
        this.matchRepo = matchRepo;
        this.guessRepo = guessRepo;
        this.championPlayerRepo = championPlayerRepo;
        this.arenaRepo = arenaRepo;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.modeLineupRepo = modeLineupRepo;
        this.slotRepo = slotRepo;
        this.vehicleService = vehicleService;
        this.heroCatalog = heroCatalog;
        this.artifactCatalog = artifactCatalog;
        this.teamBuilder = teamBuilder;
        this.combatEngine = combatEngine;
        this.opponentFactory = opponentFactory;
        this.mailService = mailService;
        this.mapper = mapper;
        this.stepTx = new TransactionTemplate(txManager);
        this.buildTx = new TransactionTemplate(txManager);
        this.buildTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        this.buildTx.setReadOnly(true);
        this.enabled = enabled;
        this.minEntrants = Math.max(32, Math.min(MAX_ENTRANTS, minEntrants));
    }

    // ------------------------------------------------------------------ đồng hồ

    public boolean isEnabled() { return enabled; }

    public LocalTime openTime() { return catalog.openTime(); }

    @Scheduled(fixedDelayString = "${academy.champion.tick-ms:1000}")
    public void tick() {
        if (!enabled) return;
        LocalDateTime now = GameTime.nowDateTime();
        if (now.isBefore(nextWake)) return;
        try {
            advance(now);
        } catch (RuntimeException ex) {
            nextWake = now.plusSeconds(5);
            log.warn("Giải Vô Địch: bước {} lỗi, thử lại sau 5 giây", now, ex);
        }
    }

    /** Chạy mọi giai đoạn đã tới giờ. Tách khỏi tick() để test truyền thời điểm tùy ý. */
    public synchronized void advance(LocalDateTime now) {
        for (OriginalChampionTournament t : tournamentRepo.findByFinishedFalseOrderByPlayDayAsc()) runDue(t.getId(), now);
        LocalDateTime start = now.toLocalDate().atTime(openTime());
        if (!now.isBefore(start) && now.isBefore(start.plusSeconds(catalog.data().durationSeconds()))
                && tournamentRepo.findByPlayDay(now.toLocalDate()).isEmpty()) {
            runDue(create(start), now);
        }
        nextWake = tournamentRepo.findByFinishedFalseOrderByPlayDayAsc().stream()
                .map(t -> sectionStart(t, t.getSectionCount()))
                .min(Comparator.naturalOrder())
                .orElseGet(() -> now.isBefore(start) ? start : start.plusDays(1));
    }

    private void runDue(Long id, LocalDateTime now) {
        boolean more = true;
        while (more) {
            more = Boolean.TRUE.equals(stepTx.execute(status -> {
                OriginalChampionTournament t = tournamentRepo.findByIdForUpdate(id).orElse(null);
                if (t == null || t.isFinished() || now.isBefore(sectionStart(t, t.getSectionCount()))) return false;
                step(t);
                return true;
            }));
        }
    }

    /** Thời điểm bắt đầu giai đoạn thứ {@code index} (0..33; 33 = kết thúc giải). */
    LocalDateTime sectionStart(OriginalChampionTournament t, int index) {
        long sec = 0;
        List<Round> rounds = catalog.rounds();
        for (int i = 0; i < index; i++) sec += rounds.get(i / SECTIONS).sections().get(i % SECTIONS);
        return t.getStartAt().plusSeconds(sec);
    }

    private void step(OriginalChampionTournament t) {
        int index = t.getSectionCount();
        int round = index / SECTIONS;
        int section = index % SECTIONS;
        List<Entrant> entrants = readEntrants(t);
        if (index >= catalog.rounds().size() * SECTIONS) {
            entrants = applyRound(t, entrants, round - 1);
            finish(t, entrants);
            t.setFinished(true);
        } else {
            if (section == 0) {
                if (round > 0) entrants = applyRound(t, entrants, round - 1);
                entrants = openRound(t, entrants, round);
            } else if (section == 1) {
                lockRound(t, round);
            } else {
                fightRound(t, entrants, round);
            }
            t.setSectionCount(index + 1);
        }
        t.setEntrantsJson(write(entrants));
        tournamentRepo.save(t);
    }

    // ------------------------------------------------------------------ lập giải

    private Long create(LocalDateTime start) {
        List<Entrant> list = new ArrayList<>();
        for (OriginalArenaState st : arenaRepo.findAllByOrderByScoreDescIdAsc()) {
            if (list.size() >= MAX_ENTRANTS) break;
            PlayerProfile p = playerRepo.findById(st.getPlayerId()).orElse(null);
            if (p == null) continue;
            TeamSnap snap = build(() -> snapPlayer(p));
            if (snap == null || snap.heroes().isEmpty()) continue;
            String name = p.getUsername() == null || p.getUsername().isBlank() ? "Học Viên #" + p.getId() : p.getUsername();
            list.add(new Entrant("PLAYER_" + p.getId(), p.getId(), name, p.getPlayerLevel(), leadModel(snap), snap.power(),
                    st.getScore(), 0, 0, 0, 0));
        }
        for (BotSeed bot : bots(Math.max(0, minEntrants - list.size()))) {
            BuiltOpponent built = opponentFactory.buildBotOpponent(bot, 0);
            list.add(new Entrant(bot.key(), null, bot.name(), bot.level(), built.summary().headModelId(), built.summary().power(),
                    bot.score(), 0, 0, 0, 0));
        }
        return stepTx.execute(status -> {
            OriginalChampionTournament t = new OriginalChampionTournament();
            t.setPlayDay(start.toLocalDate());
            t.setStartAt(start);
            t.setEntrantsJson(write(rank(list)));
            for (OriginalChampionTournament old : tournamentRepo.findByPlayDayBefore(start.toLocalDate().minusDays(KEEP_DAYS))) {
                matchRepo.deleteOfTournament(old.getId());
                guessRepo.deleteOfTournament(old.getId());
                tournamentRepo.delete(old);
            }
            return tournamentRepo.save(t).getId();
        });
    }

    /** 12 bot của bảng Đấu Trường, thiếu thì thêm bot cùng khung sức mạnh nhưng khác đội tướng. */
    private List<BotSeed> bots(int count) {
        List<BotSeed> roster = opponentFactory.botRoster();
        List<BotSeed> out = new ArrayList<>(roster.subList(0, Math.min(count, roster.size())));
        for (int i = 0; out.size() < count; i++) out.add(extraBot(i));
        return out;
    }

    private BotSeed extraBot(int i) {
        List<BotSeed> roster = opponentFactory.botRoster();
        BotSeed b = roster.get(i % roster.size());
        int lap = i / roster.size() + 1;
        String name = BOT_NAMES.get(i % BOT_NAMES.size()) + (i < BOT_NAMES.size() ? "" : " " + (i / BOT_NAMES.size() + 1));
        return new BotSeed("CHAMP_BOT_" + i, name, b.title(), b.score() - 7 * lap, b.level(), Math.max(1, b.heroLevel() - 2 * lap),
                b.heroStars(), b.heroBreakthrough(), b.squadSize(), b.heroOffset() + 7 * lap);
    }

    private BotSeed bot(String key) {
        return key.startsWith("CHAMP_BOT_") ? extraBot(Integer.parseInt(key.substring(10))) : opponentFactory.findBot(key);
    }

    // ------------------------------------------------------------------ từng giai đoạn

    /** Chuẩn bị: ghép cặp, phát Xu Dự Đoán, chọn trận dự đoán. */
    private List<Entrant> openRound(OriginalChampionTournament t, List<Entrant> entrants, int round) {
        Map<String, Entrant> byKey = new LinkedHashMap<>();
        entrants.forEach(e -> byKey.put(e.key(), e));
        List<OriginalChampionMatch> matches = round < KNOCKOUT_FROM ? pairQualifier(t, entrants, round) : pairKnockout(t, entrants, round);
        for (OriginalChampionMatch m : matches) {
            snapshot(m);
            for (String key : List.of(m.getAtkKey(), m.getDefKey())) {
                TeamSnap s = readTeam(key.equals(m.getAtkKey()) ? m.getAtkTeamJson() : m.getDefTeamJson());
                byKey.computeIfPresent(key, (k, e) -> e.withTeam(s.power(), leadModel(s)));
            }
        }
        // Trận dự đoán: ưu tiên có người chơi thật, rồi cặp ngang sức, rồi tổng lực chiến cao (Q48)
        matches.stream().max(Comparator.<OriginalChampionMatch>comparingInt(m ->
                        (m.getAtkPlayerId() != null ? 1 : 0) + (m.getDefPlayerId() != null ? 1 : 0))
                .thenComparingInt(m -> Math.abs(leftPercent(m) - 50) <= 20 ? 1 : 0)
                .thenComparingLong(m -> readTeam(m.getAtkTeamJson()).power() + readTeam(m.getDefTeamJson()).power()))
                .ifPresent(m -> m.setFeatured(true));
        matchRepo.saveAll(matches);

        int chips = catalog.rounds().get(round).chips();
        List<OriginalChampionPlayer> holders = championPlayerRepo.findByTournamentId(t.getId());
        holders.forEach(p -> p.setChips(p.getChips() + chips));
        championPlayerRepo.saveAll(holders);
        return new ArrayList<>(byKey.values());
    }

    /** Hết giờ đổi đội hình: chụp lại đội và tính tỉ lệ cược. */
    private void lockRound(OriginalChampionTournament t, int round) {
        List<OriginalChampionMatch> matches = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), round);
        matches.forEach(this::snapshot);
        matchRepo.saveAll(matches);
    }

    private void fightRound(OriginalChampionTournament t, List<Entrant> entrants, int round) {
        Map<String, String> names = new HashMap<>();
        entrants.forEach(e -> names.put(e.key(), e.name()));
        Round rule = catalog.rounds().get(round);
        for (OriginalChampionMatch m : matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), round)) {
            Side atk = build(() -> side(m.getAtkKey(), m.getAtkPlayerId(), readTeam(m.getAtkTeamJson()), true));
            Side def = build(() -> side(m.getDefKey(), m.getDefPlayerId(), readTeam(m.getDefTeamJson()), false));
            if (atk == null || def == null) { // đội không còn tướng nào: bên kia thắng
                m.setAtkWin(def == null);
                continue;
            }
            BattleReportDto report = combatEngine.simulateVersus(0, "CHAMPION_" + m.getId(),
                    names.get(m.getAtkKey()) + " vs " + names.get(m.getDefKey()), "fightground_" + rule.fightGround(),
                    atk.units(), def.units(), atk.aura(), def.aura(), 31L * m.getId() + 7L, atk.loadout(), def.loadout(),
                    CombatEngineService.MAX_ROUNDS, CombatEngineService.PVP_BALANCE_ROUND);
            boolean win = report.victory();
            if (atk.units().stream().anyMatch(CombatUnit::isAlive) && def.units().stream().anyMatch(CombatUnit::isAlive)) {
                win = damage(report, "P_") > damage(report, "E_"); // Luật 18 mục 4: quá giờ thì tổng sát thương cao hơn thắng
            }
            m.setAtkWin(win);
            if (m.isFeatured() || round >= KNOCKOUT_FROM || m.getAtkPlayerId() != null || m.getDefPlayerId() != null) {
                m.setReportGz(gzip(win == report.victory() ? report : withVictory(report, win)));
            }
        }
    }

    /** Cộng điểm, trả thưởng dự đoán của vòng vừa xong. */
    private List<Entrant> applyRound(OriginalChampionTournament t, List<Entrant> entrants, int round) {
        Map<String, Entrant> byKey = new LinkedHashMap<>();
        entrants.forEach(e -> byKey.put(e.key(), e));
        int winScore = catalog.rounds().get(round).winScore();
        List<OriginalChampionMatch> matches = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), round);
        Set<String> fought = new HashSet<>();
        for (OriginalChampionMatch m : matches) {
            boolean win = Boolean.TRUE.equals(m.getAtkWin());
            byKey.computeIfPresent(m.getAtkKey(), (k, e) -> e.plus(win ? winScore : 0, 1, win ? 1 : 0));
            byKey.computeIfPresent(m.getDefKey(), (k, e) -> e.plus(win ? 0 : winScore, 1, win ? 0 : 1));
            for (String key : List.of(m.getAtkKey(), m.getDefKey())) { // lực chiến của đội đã khóa ở vòng này, dùng để ghép vòng sau
                TeamSnap s = readTeam(key.equals(m.getAtkKey()) ? m.getAtkTeamJson() : m.getDefTeamJson());
                byKey.computeIfPresent(key, (k, e) -> e.withTeam(s.power(), leadModel(s)));
                fought.add(key);
            }
            if (m.isFeatured()) settle(t, m, win);
        }
        if (round < KNOCKOUT_FROM) { // số người lẻ: người lẻ cặp được tính thắng
            byKey.replaceAll((k, e) -> fought.contains(k) ? e : e.plus(winScore, 0, 0));
        }
        if (round == KNOCKOUT_FROM - 1) { // Luật 18: tổng điểm = điểm vòng loại + một phần điểm Đấu Trường
            byKey.replaceAll((k, e) -> e.plus(e.arenaScore() * catalog.data().arenaScoreRatio() / 10000, 0, 0));
        }
        return rank(new ArrayList<>(byKey.values()));
    }

    private void settle(OriginalChampionTournament t, OriginalChampionMatch m, boolean atkWin) {
        for (OriginalChampionGuess g : guessRepo.findByMatchIdAndAwardIsNull(m.getId())) {
            int award = g.isPickAtk() == atkWin ? (int) ((long) g.getAmount() * (atkWin ? m.getAtkOdds() : m.getDefOdds()) / 10000) : 0;
            g.setAward(award);
            guessRepo.save(g);
            if (award > 0) {
                championPlayerRepo.findByPlayerId(g.getPlayerId()).filter(p -> t.getId().equals(p.getTournamentId())).ifPresent(p -> {
                    p.setChips(p.getChips() + award);
                    championPlayerRepo.save(p);
                });
            }
        }
    }

    private void finish(OriginalChampionTournament t, List<Entrant> ranked) {
        for (Entrant e : ranked) {
            if (e.playerId() == null || !playerRepo.existsById(e.playerId())) continue;
            OriginalChampionPlayer state = playerState(e.playerId());
            if (state.getBestRank() == 0 || e.rank() < state.getBestRank()) state.setBestRank(e.rank());
            championPlayerRepo.save(state);
            var reward = catalog.rewardForRank(e.rank());
            if (reward != null) {
                mailService.sendSystemMail(e.playerId(), MAIL_RANK, List.of(String.valueOf(e.rank())),
                        reward.items().stream().map(i -> new ItemStack(i.get(0), i.get(1))).toList());
            }
        }
        for (OriginalChampionPlayer p : championPlayerRepo.findByTournamentId(t.getId())) {
            if (p.getChips() > 0 && playerRepo.existsById(p.getPlayerId())) {
                mailService.sendSystemMail(p.getPlayerId(), MAIL_CHIPS, List.of(new ItemStack(ITEM_REPUTATION, (int) Math.min(Integer.MAX_VALUE, p.getChips()))));
            }
            p.setChips(0);
            championPlayerRepo.save(p);
        }
    }

    OriginalChampionPlayer playerState(Long playerId) {
        return championPlayerRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalChampionPlayer p = new OriginalChampionPlayer();
            p.setPlayerId(playerId);
            return p;
        });
    }

    // ------------------------------------------------------------------ ghép cặp

    /** Vòng loại: người bằng điểm gặp nhau, không gặp lại đối thủ cũ. */
    private List<OriginalChampionMatch> pairQualifier(OriginalChampionTournament t, List<Entrant> entrants, int round) {
        Map<String, Set<String>> met = new HashMap<>();
        matchRepo.heads(t.getId()).forEach(h -> {
            met.computeIfAbsent(h.atkKey(), k -> new HashSet<>()).add(h.defKey());
            met.computeIfAbsent(h.defKey(), k -> new HashSet<>()).add(h.atkKey());
        });
        List<OriginalChampionMatch> out = new ArrayList<>();
        for (Entrant[] p : qualifierPairs(entrants, met, round)) out.add(match(t, round, 0, out.size(), p[0], p[1]));
        return out;
    }

    /** Q48: vòng 1 nửa mạnh gặp nửa yếu (1–33, 2–34…); vòng sau cùng điểm gặp nhau, trong đó ghép lực chiến sát nhau và tránh gặp lại. */
    static List<Entrant[]> qualifierPairs(List<Entrant> entrants, Map<String, Set<String>> met, int round) {
        List<Entrant> queue = new ArrayList<>(entrants);
        List<Entrant[]> out = new ArrayList<>();
        if (round == 0) {
            queue.sort(BY_POWER);
            int half = queue.size() / 2;
            for (int i = 0; i < half; i++) out.add(new Entrant[]{queue.get(i), queue.get(i + half)});
            return out;
        }
        queue.sort(Comparator.comparingInt(Entrant::score).reversed().thenComparing(BY_POWER));
        while (queue.size() > 1) {
            Entrant a = queue.remove(0);
            Set<String> old = met.getOrDefault(a.key(), Set.of());
            int j = 0;
            while (j < queue.size() - 1 && old.contains(queue.get(j).key())) j++;
            out.add(new Entrant[]{a, queue.remove(j)});
        }
        return out;
    }

    private List<OriginalChampionMatch> pairKnockout(OriginalChampionTournament t, List<Entrant> ranked, int round) {
        List<OriginalChampionMatch> out = new ArrayList<>();
        Map<String, Entrant> byKey = new HashMap<>();
        ranked.forEach(e -> byKey.put(e.key(), e));
        if (round == KNOCKOUT_FROM) {
            // 32 người điểm cao nhất đi tiếp, hạt giống xếp theo lực chiến đội (Q48)
            List<Entrant> seeds = new ArrayList<>(ranked.subList(0, 32));
            seeds.sort(BY_POWER);
            for (int g = 0; g < GROUPS; g++) {
                List<Entrant> group = new ArrayList<>(); // hạt giống rải theo hình rắn: 1,8,9,16… / 2,7,10,15…
                for (int row = 0; row < 8; row++) group.add(seeds.get(row * GROUPS + (row % 2 == 0 ? g : GROUPS - 1 - g)));
                for (int s = 0; s < GROUP_PAIRS.length; s++) {
                    out.add(match(t, round, g, s, group.get(GROUP_PAIRS[s][0]), group.get(GROUP_PAIRS[s][1])));
                }
            }
            return out;
        }
        List<Entrant> winners = matchRepo.findByTournamentIdAndRoundIndexOrderByGroupNoAscSlotNoAsc(t.getId(), round - 1).stream()
                .map(m -> byKey.get(Boolean.TRUE.equals(m.getAtkWin()) ? m.getAtkKey() : m.getDefKey())).toList();
        if (winners.size() == GROUPS) { // Bán kết A–D, B–C: hạt giống 1 và 2 chỉ gặp nhau ở Chung kết
            winners = List.of(winners.get(0), winners.get(3), winners.get(1), winners.get(2));
        }
        boolean inGroup = catalog.rounds().get(round).stage() == 2;
        int perGroup = winners.size() / 2 / GROUPS;
        for (int i = 0; i + 1 < winners.size(); i += 2) {
            int n = i / 2;
            out.add(match(t, round, inGroup ? n / perGroup : 0, inGroup ? n % perGroup : n, winners.get(i), winners.get(i + 1)));
        }
        return out;
    }

    private OriginalChampionMatch match(OriginalChampionTournament t, int round, int group, int slot, Entrant a, Entrant b) {
        boolean swap = a.playerId() == null && b.playerId() != null; // người chơi thật đứng bên trái khi gặp bot
        Entrant atk = swap ? b : a;
        Entrant def = swap ? a : b;
        OriginalChampionMatch m = new OriginalChampionMatch();
        m.setTournamentId(t.getId());
        m.setRoundIndex(round);
        m.setGroupNo(group);
        m.setSlotNo(slot);
        m.setAtkKey(atk.key());
        m.setDefKey(def.key());
        m.setAtkPlayerId(atk.playerId());
        m.setDefPlayerId(def.playerId());
        return m;
    }

    private static List<Entrant> rank(List<Entrant> list) {
        List<Entrant> sorted = new ArrayList<>(list);
        sorted.sort(Comparator.comparingInt(Entrant::score).thenComparingLong(Entrant::power).thenComparingInt(Entrant::arenaScore).reversed()
                .thenComparing(Entrant::key));
        List<Entrant> out = new ArrayList<>(sorted.size());
        for (Entrant e : sorted) out.add(e.ranked(out.size() + 1));
        return out;
    }

    // ------------------------------------------------------------------ đội hình

    private void snapshot(OriginalChampionMatch m) {
        m.setAtkTeamJson(write(snap(m.getAtkKey(), m.getAtkPlayerId())));
        m.setDefTeamJson(write(snap(m.getDefKey(), m.getDefPlayerId())));
        var odds = catalog.oddsFor(leftPercent(m));
        m.setAtkOdds(odds.left());
        m.setDefOdds(odds.right());
    }

    private int leftPercent(OriginalChampionMatch m) {
        long a = readTeam(m.getAtkTeamJson()).power();
        long d = readTeam(m.getDefTeamJson()).power();
        return a + d <= 0 ? 50 : (int) Math.round(100.0 * a / (a + d));
    }

    private TeamSnap snap(String key, Long playerId) {
        TeamSnap s = playerId == null ? snapBot(bot(key))
                : build(() -> playerRepo.findById(playerId).map(this::snapPlayer).orElse(null));
        return s != null ? s : new TeamSnap(FormationPattern.APK_RING_WIND.name(), 1, List.of(), null, 0L, 0, List.of());
    }

    private TeamSnap snapBot(BotSeed bot) {
        FormationPattern pattern = FormationPattern.APK_RING_WIND;
        var summary = opponentFactory.buildBotOpponent(bot, 0).summary();
        List<HeroDto> heroes = new ArrayList<>();
        for (int i = 0; i < summary.heroes().size(); i++) {
            var h = summary.heroes().get(i);
            heroes.add(new HeroDto(pattern.getGridCellForSlot(i), null, h.originalHeroId(), h.name(), h.modelId(),
                    heroCatalog.getHero(h.originalHeroId()).path("quality").asInt(0), h.race(), h.level(), h.stars(), false));
        }
        return new TeamSnap(pattern.name(), pattern.getOriginalArrangementId(), List.of(), null, summary.power(), 0, heroes);
    }

    /** Đội Giải Đấu (LINEUPTYPE.CHAMPION = 7) nếu đã xếp, không thì đội Ra Trận. */
    private TeamSnap snapPlayer(PlayerProfile p) {
        FormationPattern pattern = p.getFormationPattern();
        List<Long> slots = new ArrayList<>(Collections.nCopies(FormationPattern.MAX_TEAM_SIZE, null));
        Long relief;
        OriginalModeLineup saved = modeLineupRepo.findByPlayerIdAndLineupType(p.getId(), OriginalLineupType.CHAMPION.getCode()).orElse(null);
        if (saved != null && saved.hasAnyHero()) {
            pattern = saved.getFormationPattern();
            for (int i = 0; i < slots.size(); i++) slots.set(i, saved.getSlotInstanceId(i));
            relief = saved.getReliefInstanceId();
        } else {
            for (FormationSlot s : slotRepo.findByPlayerIdOrderBySlotIndexAsc(p.getId())) {
                if (s.getSlotIndex() >= 0 && s.getSlotIndex() < slots.size()) slots.set(s.getSlotIndex(), s.getOriginalHeroInstanceId());
            }
            relief = vehicleService.getMainReliefHeroInstanceId(p.getId());
        }
        if (pattern == null || !pattern.isOriginalApkArrangement()) pattern = FormationPattern.APK_RING_WIND;
        Map<Long, OriginalHeroInstance> owned = new LinkedHashMap<>();
        heroRepo.findByPlayerIdOrderByIdAsc(p.getId()).forEach(h -> owned.put(h.getId(), h));
        if (slots.stream().noneMatch(owned::containsKey)) { // chưa xếp đội lần nào: dùng tướng mặc định như đội Ra Trận
            for (CombatUnit u : teamBuilder.buildActiveFormationTeam(p).units()) {
                owned.values().stream().filter(h -> u.getTemplate().code().equals("ORIGINAL_" + h.getOriginalHeroId())).findFirst()
                        .ifPresent(h -> slots.set(0, h.getId()));
            }
        }
        var team = teamBuilder.buildOriginalPreviewTeam(p, slots, pattern, relief);
        List<HeroDto> heroes = new ArrayList<>();
        for (int i = 0; i < slots.size(); i++) {
            OriginalHeroInstance h = slots.get(i) == null ? null : owned.get(slots.get(i));
            if (h != null) heroes.add(hero(h, pattern.getGridCellForSlot(i), false));
        }
        if (relief != null && owned.containsKey(relief) && !slots.contains(relief)) heroes.add(hero(owned.get(relief), -1, true));
        return new TeamSnap(pattern.name(), pattern.getOriginalArrangementId(), slots, relief, team.totalPower(), artifactIcon(team.artifactSpec()), heroes);
    }

    private int artifactIcon(CombatEngineService.ArtifactCombatSpec spec) {
        if (spec == null || spec.code() == null || !spec.code().startsWith("ORIG_ART_")) return 0;
        var def = artifactCatalog.artifact(Integer.parseInt(spec.code().substring(9)));
        return def == null ? 0 : def.icon();
    }

    private HeroDto hero(OriginalHeroInstance h, int cell, boolean relief) {
        var source = heroCatalog.getHero(h.getOriginalHeroId());
        String model = h.getSelectedModelId() == null || h.getSelectedModelId().isBlank() ? source.path("modelId").asText("") : h.getSelectedModelId();
        return new HeroDto(cell, h.getId(), h.getOriginalHeroId(), source.path("originalName").asText(source.path("name").asText("")),
                model, source.path("quality").asInt(0), source.path("race").asInt(0), h.getLevel(), h.getStars(), relief);
    }

    private Side side(String key, Long playerId, TeamSnap snap, boolean left) {
        if (playerId == null) {
            BuiltOpponent b = opponentFactory.buildBotOpponent(bot(key), 0, left);
            return new Side(b.enemyUnits(), b.enemyAura(), b.loadout());
        }
        PlayerProfile p = playerRepo.findById(playerId).orElse(null);
        if (p == null || snap.heroes().isEmpty()) return null;
        FormationPattern pattern = FormationPattern.valueOf(snap.pattern());
        var team = left ? teamBuilder.buildOriginalPreviewTeam(p, snap.slots(), pattern, snap.reliefId())
                : teamBuilder.buildOriginalDefenseEnemyTeam(p, pattern, snap.slots(), snap.reliefId(), true);
        return team == null || team.units().isEmpty() ? null : new Side(team.units(), team.aura(), CombatEngineService.SideLoadout.of(team));
    }

    /** Dựng đội trong transaction riêng: đội của một người chơi lỗi không làm hỏng cả vòng đấu. */
    private <T> T build(Supplier<T> work) {
        try {
            return buildTx.execute(status -> work.get());
        } catch (RuntimeException ex) {
            log.warn("Giải Vô Địch: không dựng được đội hình", ex);
            return null;
        }
    }

    private static String leadModel(TeamSnap s) {
        return s.heroes().stream().filter(h -> !h.relief()).max(Comparator.comparingInt(HeroDto::stars).thenComparingInt(HeroDto::level))
                .map(HeroDto::modelId).orElse("");
    }

    private static long damage(BattleReportDto report, String side) {
        long sum = 0;
        for (BattleEventDto ev : report.events()) {
            if (ev.amount() > 0 && ev.actorUnitId() != null && ev.actorUnitId().startsWith(side) && DAMAGE.contains(ev.type().name())) sum += ev.amount();
        }
        return sum;
    }

    static BattleReportDto withVictory(BattleReportDto r, boolean victory) {
        return new BattleReportDto(r.stageNumber(), r.stageCode(), r.stageTitle(), r.backgroundKey(), victory, r.totalRounds(),
                r.playerAura(), r.enemyAura(), r.initialUnits(), r.events(), r.rewards(), r.playerVehicle(), r.playerReinforcement(),
                r.enemyVehicle(), r.enemyReinforcement(), r.enemyLoadout());
    }

    // ------------------------------------------------------------------ JSON

    List<Entrant> readEntrants(OriginalChampionTournament t) {
        try {
            return new ArrayList<>(mapper.readValue(t.getEntrantsJson(), new TypeReference<List<Entrant>>() { }));
        } catch (IOException ex) {
            throw new IllegalStateException("Dữ liệu Giải Vô Địch bị hỏng.", ex);
        }
    }

    TeamSnap readTeam(String json) {
        try {
            return mapper.readValue(json, TeamSnap.class);
        } catch (IOException ex) {
            throw new IllegalStateException("Dữ liệu đội hình Giải Vô Địch bị hỏng.", ex);
        }
    }

    BattleReportDto readReport(byte[] gz) {
        try (GZIPInputStream in = new GZIPInputStream(new ByteArrayInputStream(gz))) {
            return mapper.readValue(in, BattleReportDto.class);
        } catch (IOException ex) {
            throw new IllegalStateException("Dữ liệu phát lại trận đấu bị hỏng.", ex);
        }
    }

    String write(Object o) {
        try {
            return mapper.writeValueAsString(o);
        } catch (IOException ex) {
            throw new IllegalStateException(ex);
        }
    }

    private byte[] gzip(BattleReportDto report) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        try (GZIPOutputStream gz = new GZIPOutputStream(out)) {
            mapper.writeValue(gz, report);
        } catch (IOException ex) {
            throw new IllegalStateException(ex);
        }
        return out.toByteArray();
    }
}
