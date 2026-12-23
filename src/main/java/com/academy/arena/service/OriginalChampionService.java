package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalChampionCatalog;
import com.academy.arena.domain.catalog.OriginalChampionCatalog.Round;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalChampionGuess;
import com.academy.arena.domain.entity.OriginalChampionMatch;
import com.academy.arena.domain.entity.OriginalChampionPlayer;
import com.academy.arena.domain.entity.OriginalChampionTournament;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalChampionDtos.BulletDto;
import com.academy.arena.dto.OriginalChampionDtos.FighterDto;
import com.academy.arena.dto.OriginalChampionDtos.GuessDto;
import com.academy.arena.dto.OriginalChampionDtos.ItemDto;
import com.academy.arena.dto.OriginalChampionDtos.MatchRowDto;
import com.academy.arena.dto.OriginalChampionDtos.MeDto;
import com.academy.arena.dto.OriginalChampionDtos.OverviewDto;
import com.academy.arena.dto.OriginalChampionDtos.PraiseResultDto;
import com.academy.arena.dto.OriginalChampionDtos.RankRowDto;
import com.academy.arena.dto.OriginalChampionDtos.ReplayDto;
import com.academy.arena.dto.OriginalChampionDtos.RewardRowDto;
import com.academy.arena.dto.OriginalChampionDtos.TopDto;
import com.academy.arena.dto.OriginalChampionDtos.VersusDto;
import com.academy.arena.repository.OriginalChampionGuessRepository;
import com.academy.arena.repository.OriginalChampionMatchHead;
import com.academy.arena.repository.OriginalChampionMatchRepository;
import com.academy.arena.repository.OriginalChampionPlayerRepository;
import com.academy.arena.repository.OriginalChampionTournamentRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalChampionEngine.Entrant;
import com.academy.arena.service.OriginalChampionEngine.TeamSnap;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.Deque;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/** Màn Giải Vô Địch Chiến Đấu: xem lịch và nhánh đấu, dự đoán, thích Top 3, bình luận chạy. */
@Service
public class OriginalChampionService {

    /** Kết quả công bố khi còn 60 giây của giai đoạn thi đấu (UIArenaHigh.showFightResultTime). */
    private static final int REVEAL_BEFORE_END = 60;
    private static final int BET_STEP = 10;
    private static final int MAX_BULLETS = 200;
    private static final int BULLET_LENGTH = 40;

    private record Bullet(long id, Long playerId, String text) { }

    /** index = giai đoạn đang chạy (0..32), -1 khi chưa bắt đầu hoặc đã xong. */
    private record Phase(int index, long sectionEndsAt, long revealAt) {
        int round() { return index < 0 ? -1 : index / OriginalChampionEngine.SECTIONS; }
        int section() { return index < 0 ? 0 : index % OriginalChampionEngine.SECTIONS + 1; }
    }

    private final OriginalChampionCatalog catalog;
    private final OriginalChampionEngine engine;
    private final OriginalChampionTournamentRepository tournamentRepo;
    private final OriginalChampionMatchRepository matchRepo;
    private final OriginalChampionGuessRepository guessRepo;
    private final OriginalChampionPlayerRepository championPlayerRepo;
    private final PlayerProfileRepository playerRepo;
    private final PlayerBootstrapService bootstrapService;
    private final OriginalRewardService rewardService;
    private final OriginalItemCatalog itemCatalog;
    private final ObjectMapper mapper;
    private Clock clock = Clock.system(GameTime.zone());

    private final Deque<Bullet> bullets = new ArrayDeque<>();
    private final Map<Long, Long> lastBulletAt = new ConcurrentHashMap<>();
    private long bulletSeq;

    public OriginalChampionService(OriginalChampionCatalog catalog, OriginalChampionEngine engine,
                                   OriginalChampionTournamentRepository tournamentRepo, OriginalChampionMatchRepository matchRepo,
                                   OriginalChampionGuessRepository guessRepo, OriginalChampionPlayerRepository championPlayerRepo,
                                   PlayerProfileRepository playerRepo, PlayerBootstrapService bootstrapService,
                                   OriginalRewardService rewardService, OriginalItemCatalog itemCatalog, ObjectMapper mapper) {
        this.catalog = catalog;
        this.engine = engine;
        this.tournamentRepo = tournamentRepo;
        this.matchRepo = matchRepo;
        this.guessRepo = guessRepo;
        this.championPlayerRepo = championPlayerRepo;
        this.playerRepo = playerRepo;
        this.bootstrapService = bootstrapService;
        this.rewardService = rewardService;
        this.itemCatalog = itemCatalog;
        this.mapper = mapper;
    }

    /** Chỉ dùng trong test. */
    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ xem

    @Transactional
    public OverviewDto overview() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        OriginalChampionTournament live = tournamentRepo.findFirstByOrderByPlayDayDesc().filter(t -> !t.isFinished()).orElse(null);
        if (live != null) enroll(me.getId(), live.getId());
        return buildOverview(me);
    }

    /** Vào xem giữa giải thì nhận Xu Dự Đoán từ vòng hiện tại trở đi. */
    private void enroll(Long playerId, Long tournamentId) {
        if (championPlayerRepo.findByPlayerId(playerId).filter(p -> tournamentId.equals(p.getTournamentId())).isPresent()) return;
        OriginalChampionTournament t = tournamentRepo.findByIdForUpdate(tournamentId).orElseThrow();
        if (t.isFinished() || t.getSectionCount() == 0) return;
        OriginalChampionPlayer p = engine.playerState(playerId);
        p.setTournamentId(tournamentId);
        p.setChips(catalog.rounds().get((t.getSectionCount() - 1) / OriginalChampionEngine.SECTIONS).chips());
        championPlayerRepo.saveAndFlush(p);
    }

    private OverviewDto buildOverview(PlayerProfile me) {
        LocalDateTime now = now();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().orElse(null);
        boolean live = t != null && !t.isFinished() && t.getSectionCount() > 0;
        Phase phase = live ? phase(t) : new Phase(-1, 0, 0);
        LocalDateTime start = live ? t.getStartAt() : now.toLocalDate().atTime(engine.openTime());
        if (!live && !now.isBefore(start)) start = start.plusDays(1);

        OriginalChampionPlayer state = championPlayerRepo.findByPlayerId(me.getId()).orElse(null);
        Entrant mine = t == null ? null : engine.readEntrants(t).stream().filter(e -> me.getId().equals(e.playerId())).findFirst().orElse(null);
        MeDto meDto = new MeDto(mine != null, mine == null ? 0 : mine.rank(), mine == null ? 0 : mine.score(),
                mine == null ? 0 : mine.fights(), mine == null ? 0 : mine.wins(), state == null ? 0 : state.getBestRank());

        Long myMatch = null;
        VersusDto featured = null;
        GuessDto myGuess = null;
        if (t != null && t.getSectionCount() > 0) {
            myMatch = matchRepo.headsOfPlayer(t.getId(), me.getId()).stream().findFirst().map(OriginalChampionMatchHead::id).orElse(null);
        }
        if (live) {
            var head = matchRepo.featured(t.getId(), phase.round()).orElse(null);
            if (head != null) {
                featured = versus(t, matchRepo.findById(head.id()).orElseThrow());
                myGuess = guessRepo.findByPlayerIdAndMatchId(me.getId(), head.id()).map(OriginalChampionService::guessDto).orElse(null);
            }
        }
        Round rule = live ? catalog.rounds().get(phase.round()) : null;
        List<String> praised = praisedToday(state);
        return new OverviewDto(millis(now), live ? "RUNNING" : "WAIT", millis(start),
                millis(start.plusSeconds(catalog.data().durationSeconds())),
                rule == null ? 0 : rule.stage(), rule == null ? 0 : rule.round(), phase.section(), phase.sectionEndsAt(), phase.revealAt(),
                meDto, live && state != null && t.getId().equals(state.getTournamentId()) ? state.getChips() : 0,
                catalog.data().maxBet(), myMatch, featured, myGuess, top(me, praised),
                Math.max(0, catalog.data().praise().limit() - praised.size()),
                t == null ? null : t.getPlayDay().toString(), t == null ? null : t.getId());
    }

    /** Top 3 của kỳ gần nhất đã kết thúc. */
    private List<TopDto> top(PlayerProfile me, List<String> praised) {
        OriginalChampionTournament last = tournamentRepo.findFirstByFinishedTrueOrderByPlayDayDesc().orElse(null);
        if (last == null) return List.of();
        Map<String, Integer> counts = praiseCounts(last);
        return engine.readEntrants(last).stream().sorted(Comparator.comparingInt(Entrant::rank)).limit(catalog.data().praise().topNum())
                .map(e -> new TopDto(e.rank(), e.key(), e.playerId(), e.name(), e.level(), e.head(), e.power(),
                        counts.getOrDefault(e.key(), 0), praised.contains(e.key()), me.getId().equals(e.playerId())))
                .toList();
    }

    /** Nhánh Top 32 → Chung kết của kỳ mới nhất đã vào vòng trong. */
    @Transactional(readOnly = true)
    public List<MatchRowDto> bracket() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().orElse(null);
        return t == null ? List.of() : rows(t, matchRepo.headsFrom(t.getId(), OriginalChampionEngine.KNOCKOUT_FROM), me.getId(), Map.of());
    }

    @Transactional(readOnly = true)
    public VersusDto match(Long id) {
        OriginalChampionMatch m = matchRepo.findById(id).orElseThrow(() -> new IllegalArgumentException("Không tìm thấy trận đấu."));
        return versus(tournamentRepo.findById(m.getTournamentId()).orElseThrow(), m);
    }

    @Transactional(readOnly = true)
    public ReplayDto replay(Long id) {
        OriginalChampionMatch m = matchRepo.findById(id).filter(x -> x.getReportGz() != null)
                .orElseThrow(() -> new IllegalArgumentException("Trận này chưa có dữ liệu phát lại."));
        VersusDto v = versus(tournamentRepo.findById(m.getTournamentId()).orElseThrow(), m);
        return new ReplayDto("Giải Vô Địch Chiến Đấu", v.atk().name(), v.def().name(),
                catalog.rounds().get(m.getRoundIndex()).fightGround(), engine.readReport(m.getReportGz()));
    }

    @Transactional(readOnly = true)
    public List<RankRowDto> rank() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().orElse(null);
        if (t == null) return List.of();
        return engine.readEntrants(t).stream().sorted(Comparator.comparingInt(Entrant::rank))
                .map(e -> new RankRowDto(e.rank(), e.key(), e.playerId(), e.name(), e.level(), e.head(), e.power(), e.score(),
                        me.getId().equals(e.playerId())))
                .toList();
    }

    public List<RewardRowDto> rewards() {
        return catalog.data().rewards().stream().map(r -> new RewardRowDto(r.rankMin(), r.rankMax(), items(r.items()))).toList();
    }

    @Transactional(readOnly = true)
    public List<MatchRowDto> logs() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().orElse(null);
        if (t == null) return List.of();
        return rows(t, matchRepo.headsOfPlayer(t.getId(), me.getId()), me.getId(), Map.of()).stream().filter(r -> r.atkWin() != null).toList();
    }

    @Transactional(readOnly = true)
    public List<MatchRowDto> guesses() {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayer();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().orElse(null);
        if (t == null) return List.of();
        Map<Long, GuessDto> mine = new HashMap<>();
        guessRepo.findByPlayerIdAndTournamentIdOrderByIdDesc(me.getId(), t.getId()).forEach(g -> mine.put(g.getMatchId(), guessDto(g)));
        List<OriginalChampionMatchHead> heads = matchRepo.heads(t.getId()).stream().filter(h -> mine.containsKey(h.id()))
                .sorted(Comparator.comparingInt(OriginalChampionMatchHead::roundIndex).reversed()).toList();
        return rows(t, heads, me.getId(), mine);
    }

    // ------------------------------------------------------------------ thao tác

    @Transactional
    public OverviewDto guess(Long matchId, boolean pickAtk, int amount) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalChampionTournament t = tournamentRepo.findFirstByOrderByPlayDayDesc().filter(x -> !x.isFinished())
                .flatMap(x -> tournamentRepo.findByIdForUpdate(x.getId()))
                .orElseThrow(() -> new IllegalStateException("Giai đoạn hiện tại không thể dự đoán"));
        Phase phase = phase(t);
        if (phase.section() != 2 || millis(now()) >= phase.sectionEndsAt()) {
            throw new IllegalStateException("Giai đoạn hiện tại không thể dự đoán");
        }
        var match = matchRepo.featured(t.getId(), phase.round()).filter(h -> h.id().equals(matchId))
                .orElseThrow(() -> new IllegalArgumentException("Vòng này không dự đoán trận đó."));
        if (guessRepo.findByPlayerIdAndMatchId(me.getId(), match.id()).isPresent()) throw new IllegalStateException("Đã dự đoán");
        OriginalChampionPlayer p = championPlayerRepo.findByPlayerId(me.getId()).filter(x -> t.getId().equals(x.getTournamentId()))
                .orElseThrow(() -> new IllegalStateException("Xu Dự Đoán không đủ"));
        if (amount < BET_STEP || amount % BET_STEP != 0 || amount > catalog.data().maxBet()) {
            throw new IllegalArgumentException("Số xu dự đoán phải là bội của " + BET_STEP + ", tối đa " + catalog.data().maxBet() + ".");
        }
        if (amount > p.getChips()) throw new IllegalStateException("Xu Dự Đoán không đủ");
        p.setChips(p.getChips() - amount);
        championPlayerRepo.save(p);
        OriginalChampionGuess g = new OriginalChampionGuess();
        g.setPlayerId(me.getId());
        g.setTournamentId(t.getId());
        g.setMatchId(match.id());
        g.setPickAtk(pickAtk);
        g.setAmount(amount);
        guessRepo.save(g);
        return buildOverview(me);
    }

    @Transactional
    public PraiseResultDto praise(String key) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        TopDto target = top(me, List.of()).stream().filter(x -> x.key().equals(key)).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Chỉ thích được Top 3 của giải."));
        if (target.self()) throw new IllegalStateException("Không thể nhấn like cho bản thân");
        OriginalChampionPlayer state = engine.playerState(me.getId());
        List<String> praised = new ArrayList<>(praisedToday(state));
        if (praised.contains(key) || praised.size() >= catalog.data().praise().limit()) {
            throw new IllegalStateException("Lượt like hôm nay đã dùng hết");
        }
        praised.add(key);
        state.setPraiseDay(today());
        state.setPraisedKeys(String.join(",", praised));
        championPlayerRepo.save(state);
        OriginalChampionTournament last = tournamentRepo.findFirstByFinishedTrueOrderByPlayDayDesc()
                .flatMap(x -> tournamentRepo.findByIdForUpdate(x.getId())).orElseThrow();
        Map<String, Integer> counts = praiseCounts(last);
        counts.merge(key, 1, Integer::sum);
        last.setPraiseJson(engine.write(counts));
        tournamentRepo.save(last);
        var items = catalog.data().praise().items();
        rewardService.grant(me, items.stream().map(i -> new ItemStack(i.get(0), i.get(1))).toList());
        playerRepo.save(me);
        return new PraiseResultDto("Tán Dương thành công!", items(items), buildOverview(me));
    }

    @Transactional(readOnly = true)
    public List<BulletDto> bullets(long after) {
        return bulletsFor(bootstrapService.getOrCreateDefaultPlayer().getId(), after);
    }

    @Transactional
    public List<BulletDto> sendBullet(String raw) {
        PlayerProfile me = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        String text = raw == null ? "" : raw.replaceAll("\\p{Cntrl}", " ").trim();
        if (text.isEmpty() || text.codePointCount(0, text.length()) > BULLET_LENGTH) {
            throw new IllegalArgumentException("Giới hạn " + BULLET_LENGTH + " ký tự");
        }
        long wait = lastBulletAt.getOrDefault(me.getId(), 0L) + catalog.data().bulletCooldownSeconds() * 1000L - millis(now());
        if (wait > 0) throw new IllegalStateException("Chờ " + (wait / 1000 + 1) + " giây nữa mới gửi tiếp được.");
        int cost = catalog.data().bulletGold();
        if (me.getGold() < cost) throw new IllegalStateException("Không đủ Vàng (cần " + cost + ").");
        me.setGold(me.getGold() - cost);
        playerRepo.save(me);
        lastBulletAt.put(me.getId(), millis(now()));
        synchronized (bullets) {
            bullets.addLast(new Bullet(++bulletSeq, me.getId(), text));
            while (bullets.size() > MAX_BULLETS) bullets.removeFirst();
        }
        return bulletsFor(me.getId(), 0);
    }

    // ------------------------------------------------------------------ phụ

    private List<BulletDto> bulletsFor(Long me, long after) {
        synchronized (bullets) {
            return bullets.stream().filter(b -> b.id() > after).map(b -> new BulletDto(b.id(), me.equals(b.playerId()), b.text())).toList();
        }
    }

    private Phase phase(OriginalChampionTournament t) {
        int index = t.getSectionCount() - 1;
        long end = millis(engine.sectionStart(t, index + 1));
        return new Phase(index, end, index % OriginalChampionEngine.SECTIONS == 2 ? end - REVEAL_BEFORE_END * 1000L : 0);
    }

    /** Trận của vòng đang đánh chỉ lộ kết quả khi còn 60 giây; vòng đã qua thì lộ hẳn. */
    private boolean revealed(OriginalChampionTournament t, int roundIndex) {
        if (t.isFinished()) return true;
        Phase phase = phase(t);
        return roundIndex < phase.round() || (roundIndex == phase.round() && phase.section() == 3 && millis(now()) >= phase.revealAt());
    }

    private VersusDto versus(OriginalChampionTournament t, OriginalChampionMatch m) {
        Map<String, Entrant> byKey = new HashMap<>();
        engine.readEntrants(t).forEach(e -> byKey.put(e.key(), e));
        Round rule = catalog.rounds().get(m.getRoundIndex());
        return new VersusDto(m.getId(), rule.stage(), rule.round(), fighter(byKey.get(m.getAtkKey()), m.getAtkTeamJson()),
                fighter(byKey.get(m.getDefKey()), m.getDefTeamJson()), m.getAtkOdds(), m.getDefOdds(),
                revealed(t, m.getRoundIndex()) ? m.getAtkWin() : null, m.isHasReport());
    }

    private FighterDto fighter(Entrant e, String teamJson) {
        TeamSnap s = engine.readTeam(teamJson);
        return new FighterDto(e.key(), e.playerId(), e.name(), e.level(), e.head(), s.power(), s.formationId(), s.artifactIcon(), s.heroes());
    }

    private List<MatchRowDto> rows(OriginalChampionTournament t, List<OriginalChampionMatchHead> heads, Long me, Map<Long, GuessDto> mine) {
        Map<String, Entrant> byKey = new HashMap<>();
        engine.readEntrants(t).forEach(e -> byKey.put(e.key(), e));
        return heads.stream().map(h -> {
            Round rule = catalog.rounds().get(h.roundIndex());
            Entrant a = byKey.get(h.atkKey());
            Entrant d = byKey.get(h.defKey());
            boolean show = revealed(t, h.roundIndex());
            boolean won = Boolean.TRUE.equals(h.atkWin()) ? me.equals(h.atkPlayerId()) : me.equals(h.defPlayerId());
            return new MatchRowDto(h.id(), rule.stage(), rule.round(), h.groupNo(), h.slotNo(), a.name(), d.name(), a.head(), d.head(),
                    me.equals(h.atkPlayerId()), me.equals(h.defPlayerId()), show ? h.atkWin() : null, h.hasReport(),
                    show && won ? rule.winScore() : 0, mine.get(h.id()));
        }).toList();
    }

    private List<ItemDto> items(List<List<Integer>> raw) {
        return raw.stream().map(i -> {
            var item = itemCatalog.get(i.get(0));
            return new ItemDto(i.get(0), item == null ? "" : item.name(), item == null ? 0 : item.quality(), item == null ? i.get(0) : item.icon(), i.get(1));
        }).toList();
    }

    private List<String> praisedToday(OriginalChampionPlayer p) {
        if (p == null || !today().equals(p.getPraiseDay()) || p.getPraisedKeys() == null || p.getPraisedKeys().isBlank()) return List.of();
        return Arrays.asList(p.getPraisedKeys().split(","));
    }

    private Map<String, Integer> praiseCounts(OriginalChampionTournament t) {
        try {
            return t.getPraiseJson() == null ? new HashMap<>() : mapper.readValue(t.getPraiseJson(), new TypeReference<HashMap<String, Integer>>() { });
        } catch (JsonProcessingException ex) {
            return new HashMap<>();
        }
    }

    private static GuessDto guessDto(OriginalChampionGuess g) {
        return new GuessDto(g.getMatchId(), g.isPickAtk(), g.getAmount(), g.getAward());
    }

    private LocalDateTime now() { return GameTime.nowDateTime(clock); }

    private LocalDate today() { return GameTime.today(clock); }

    private static long millis(LocalDateTime t) { return t.atZone(GameTime.zone()).toInstant().toEpochMilli(); }
}
