package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalTempleCatalog;
import com.academy.arena.domain.catalog.OriginalTempleCatalog.RoleTitle;
import com.academy.arena.domain.catalog.OriginalTempleCatalog.Seat;
import com.academy.arena.domain.catalog.OriginalTempleCatalog.Skill;
import com.academy.arena.domain.entity.OriginalTempleSeat;
import com.academy.arena.domain.entity.OriginalTempleState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.repository.OriginalTempleSeatRepository;
import com.academy.arena.repository.OriginalTempleStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;

/** Thánh Điện Dũng Sĩ (UITemple*.lua, Luật 16): 6 thần vị chung của server, thắng Boss thì chiếm ghế và Boss mạnh thêm. Quy ước Q52. */
@Service
public class OriginalTempleService {

    /** TAB_Adventure[4]. */
    static final int OPEN_LEVEL = 35;
    private static final String OPEN_TEXT = "Cấp " + OPEN_LEVEL + " mở";
    /** UITempleBoss.lua: checkcount. */
    private static final List<Integer> EVOLVE = List.of(1, 10, 50);
    private static final int MAX_LOGS = 20;
    /** TAB_Mail[50] Đổi tôn hiệu. */
    private static final int MAIL_LOST = 50;
    /** TAB_Achievement loại 28. */
    private static final int MISSION_CHALLENGE = 28;

    public record HeroBrief(String modelId, int race, int level) { }

    public record LogRow(String name, long power, long at, boolean win, int evolve, List<HeroBrief> heroes, Long videoId) { }

    public record HolderDto(Long playerId, String name, int level, String headModelId, boolean me) { }

    public record SeatDto(int pos, String guard, long modelId, int needArena, int titleIcon, String titleName, int evolution, HolderDto holder) { }

    /** arenaRank: hạng Đấu Trường của mình; waitSeconds: thời gian chờ sau khi thua. */
    public record TempleDto(boolean open, String openText, int arenaRank, long waitSeconds, boolean holding, List<SeatDto> seats) { }

    public record BossDto(SeatDto seat, List<Skill> active, List<Skill> passive, List<OriginalTempleCatalog.Attr> attributes,
                          List<Integer> choices, List<Long> power, List<LogRow> logs) { }

    /** title: tôn hiệu vừa nhận khi thắng. */
    public record BattleDto(boolean victory, BattleReportDto battle, RoleTitle title, String titleCode, TempleDto temple) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalTempleSeatRepository seatRepo;
    private final OriginalTempleStateRepository stateRepo;
    private final OriginalTempleCatalog catalog;
    private final OriginalArenaService arena;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final OriginalMailService mailService;
    private final PlayerExtrasService extras;
    private final ObjectMapper mapper;
    private OriginalMissionService missionService;
    private OriginalVideoService videoService;
    private Clock clock = Clock.system(GameTime.zone());

    public OriginalTempleService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, OriginalTempleSeatRepository seatRepo,
                                 OriginalTempleStateRepository stateRepo, OriginalTempleCatalog catalog, OriginalArenaService arena,
                                 CombatTeamBuilderService teamBuilder, OriginalMonsterBattleService battles, OriginalMailService mailService,
                                 PlayerExtrasService extras, ObjectMapper mapper) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.seatRepo = seatRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.arena = arena;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.mailService = mailService;
        this.extras = extras;
        this.mapper = mapper;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    @Autowired(required = false)
    public void setVideoService(OriginalVideoService videoService) { this.videoService = videoService; }

    public void setClock(Clock clock) { this.clock = clock; }

    private OriginalTempleSeat seatState(int pos) {
        return seatRepo.findById(pos).orElseGet(() -> new OriginalTempleSeat(pos));
    }

    private Seat requireSeat(int pos) {
        Seat s = catalog.seat(pos);
        if (s == null) throw new IllegalArgumentException("Không có thần vị này.");
        return s;
    }

    private long waitSeconds(Long playerId, int cooldown) {
        long failed = stateRepo.findById(playerId).map(OriginalTempleState::getFailedAt).orElse(0L);
        return failed == 0 ? 0 : Math.max(0, (failed + cooldown * 1000L - clock.millis() + 999) / 1000);
    }

    // ------------------------------------------------------------------ API

    /** TEMPLE_OPEN. */
    @Transactional(readOnly = true)
    public TempleDto overview() { return view(bootstrap.getOrCreateDefaultPlayer()); }

    /** TEMPLE_BOSSINFO. */
    @Transactional(readOnly = true)
    public BossDto boss(int pos) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        Seat s = requireSeat(pos);
        OriginalTempleSeat st = seatState(pos);
        return new BossDto(dto(s, st, me), s.active(), s.passive(), catalog.title(s.titleId()).attributes(), EVOLVE,
                EVOLVE.stream().map(n -> s.monsters().stream().map(m -> evolved(s, st.getEvolution() + n).apply(m.monsterId()))
                        .mapToLong(Monster::fightValue).sum()).toList(), logs(st));
    }

    /** TEMPLE_CHALLENGE: khóa toàn bộ vì ghế là chung của server. */
    @Transactional
    public synchronized BattleDto challenge(int pos, int evolve) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < OPEN_LEVEL) throw new IllegalStateException(OPEN_TEXT);
        Seat s = requireSeat(pos);
        if (!EVOLVE.contains(evolve)) throw new IllegalArgumentException("Vui lòng chọn lượt tiến hóa khiêu chiến");
        OriginalTempleSeat st = seatState(pos);
        if (p.getId().equals(st.getHolderId())) throw new IllegalStateException("Đã chiếm Thần Vị");
        if (arenaRank(p) > s.needArena()) throw new IllegalStateException("Đấu Trường cần đạt Top " + s.needArena() + " xếp hạng");
        long wait = waitSeconds(p.getId(), s.cooldown());
        if (wait > 0) throw new IllegalStateException("Sau " + (wait + 59) / 60 + " phút có thể khiêu chiến");

        var team = teamBuilder.buildActiveFormationTeam(p);
        int target = st.getEvolution() + evolve;
        long seed = System.nanoTime() ^ ((long) pos << 32);
        BattleReportDto sim = battles.fightWithTeam(team, "Chưa bày trận", s.monsters(), evolved(s, target), catalog.book()::skill, pos,
                "E" + pos, "Thánh Điện Dũng Sĩ - " + catalog.title(s.titleId()).name(), s.fightGround(), false, seed);
        if (missionService != null) missionService.recordProgress(p.getId(), MISSION_CHALLENGE, 1);
        Long video = videoService == null ? null
                : videoService.recordBattle(p, "BOSS", "Thánh Điện Dũng Sĩ", catalog.title(s.titleId()).name(), sim);
        addLog(st, new LogRow(p.getUsername(), team.totalPower(), clock.millis(), sim.victory(), evolve,
                team.units().stream().map(u -> new HeroBrief(modelOf(u), raceOf(u), u.getLevel())).toList(), video));
        if (sim.victory()) {
            Long old = st.getHolderId();
            for (OriginalTempleSeat mine : seatRepo.findByHolderId(p.getId())) {
                mine.setHolderId(null);
                seatRepo.save(mine);
            }
            st.setHolderId(p.getId());
            st.setEvolution(target);
            if (old != null && playerRepo.existsById(old)) mailService.sendSystemMail(old, MAIL_LOST, List.of(p.getUsername()), List.of());
        } else {
            OriginalTempleState ps = stateRepo.findById(p.getId()).orElseGet(() -> new OriginalTempleState(p.getId()));
            ps.setFailedAt(clock.millis());
            stateRepo.save(ps);
        }
        seatRepo.saveAndFlush(st);
        return new BattleDto(sim.victory(), sim, sim.victory() ? catalog.title(s.titleId()) : null,
                OriginalRoleTitleService.codeOf(s.titleId()), view(p));
    }

    // ------------------------------------------------------------------ dùng chung

    private static String modelOf(CombatUnit u) {
        String key = u.getTemplate().assetKey();
        return key == null ? "" : key.replaceAll("^.*?_", "");
    }

    private static int raceOf(CombatUnit u) {
        for (int r = 1; r <= 5; r++) if (OriginalHeroStatCalculatorService.mapRaceToFaction(r) == u.getTemplate().faction()) return r;
        return 6;
    }

    private int arenaRank(PlayerProfile p) { return Math.max(1, arena.getOverviewSnapshotForRank(p).rank()); }

    /** Boss sau n lần tiến hóa: cấp = n / 2 + cấp gốc, mỗi thuộc tính nhân lũy tiến theo TAB_Temple.u_Evolution. */
    private LongFunction<Monster> evolved(Seat s, int n) {
        return id -> {
            Monster m = catalog.book().monster(id);
            Map<Integer, Long> attrs = new HashMap<>(m.attributes());
            double power = 1.0;
            for (int[] e : s.evolution()) {
                double k = Math.pow(e[1] / 10_000.0, n);
                attrs.computeIfPresent(e[0], (a, v) -> (long) Math.min(4.0e15, Math.ceil(v * k)));
                if (e[0] != 5) power *= Math.sqrt(k);
            }
            return new Monster(m.id(), m.name(), catalog.bossBaseLevel() + n / 2, m.heroType(), m.quality(), m.star(), m.race(), m.normalAttackId(),
                    m.skillIds(), m.shapeId(), m.monsterType(), m.size(), Math.round(m.fightValue() * power), attrs);
        };
    }

    private TempleDto view(PlayerProfile me) {
        List<SeatDto> seats = catalog.seats().stream().map(s -> dto(s, seatState(s.pos()), me)).toList();
        return new TempleDto(me.getPlayerLevel() >= OPEN_LEVEL, OPEN_TEXT, arenaRank(me), waitSeconds(me.getId(), catalog.seats().get(0).cooldown()),
                seats.stream().anyMatch(s -> s.holder() != null && s.holder().me()), seats);
    }

    private SeatDto dto(Seat s, OriginalTempleSeat st, PlayerProfile me) {
        RoleTitle t = catalog.title(s.titleId());
        PlayerProfile h = st.getHolderId() == null ? null : playerRepo.findById(st.getHolderId()).orElse(null);
        return new SeatDto(s.pos(), s.guard(), s.modelId(), s.needArena(), t.icon(), t.name(), st.getEvolution(), h == null ? null
                : new HolderDto(h.getId(), h.getUsername(), h.getPlayerLevel(), extras.headModelOf(h), h.getId().equals(me.getId())));
    }

    private List<LogRow> logs(OriginalTempleSeat st) {
        if (st.getLogJson() == null || st.getLogJson().isBlank()) return List.of();
        try {
            return mapper.readValue(st.getLogJson(), new TypeReference<List<LogRow>>() { });
        } catch (JsonProcessingException e) {
            return List.of();
        }
    }

    private void addLog(OriginalTempleSeat st, LogRow row) {
        List<LogRow> all = new ArrayList<>(logs(st));
        all.add(0, row);
        while (all.size() > MAX_LOGS) all.remove(all.size() - 1);
        try {
            st.setLogJson(mapper.writeValueAsString(all));
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }
}
