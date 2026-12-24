package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalTrialCatalog;
import com.academy.arena.domain.catalog.OriginalTrialCatalog.Buff;
import com.academy.arena.domain.catalog.OriginalTrialCatalog.FirstClear;
import com.academy.arena.domain.catalog.OriginalTrialCatalog.Level;
import com.academy.arena.domain.catalog.OriginalTrialCatalog.RankReward;
import com.academy.arena.domain.entity.OriginalTrialState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.OriginalTrialStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.service.RunTeamService.MemberDto;
import com.academy.arena.service.RunTeamService.RunTeam;
import com.academy.arena.util.GameTime;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.Clock;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.Collectors;

/**
 * Khiêu Chiến Giới Hạn (UIAdventureTrial*.lua, Luật 10): một đội đánh liên tiếp nhiều ải, HP và hồi chiêu giữ nguyên giữa các ải;
 * vào chặng và sau mỗi 5 ải chọn một buff. Quy ước Q51.
 */
@Service
public class OriginalTrialService {

    private static final Logger log = LoggerFactory.getLogger(OriginalTrialService.class);

    /** TAB_Adventure[2]. */
    static final int OPEN_LEVEL = 25;
    private static final String OPEN_TEXT = "Cấp " + OPEN_LEVEL + " mở";
    /** TAB_EndlessLevel.FightGround, TAB_FightGround[3001].Round = 15. */
    private static final int FIGHT_GROUND = 3001;
    /** Luật 10 mục 2: ải khởi điểm lùi 10 ải so với kỷ lục (Q51). */
    private static final int START_BACK = 10;
    private static final int MAIL_RANK = 12;
    private static final int MAIL_DAILY = 41;
    /** TAB_DailyMission loại 8, TAB_Achievement loại 60. */
    private static final int MISSION_JOIN = 8;
    private static final int MISSION_LEVEL = 60;

    static final Comparator<OriginalTrialState> RANK_ORDER = Comparator.comparingInt(OriginalTrialState::getMaxLevel).reversed()
            .thenComparingLong(OriginalTrialState::getRecordAt).thenComparingLong(OriginalTrialState::getPlayerId);

    public record FirstDto(int level, List<ItemDto> reward, boolean claimable) { }

    /**
     * active: đang đi dở một chặng. choices không rỗng: phải chọn buff trước khi đánh.
     * clearedToday: số ải đã cộng thưởng ngày. first null khi đã nhận hết mốc vượt lần đầu.
     */
    public record TrialDto(boolean open, String openText, int maxLevel, int lastLevel, int startLevel, int clearedToday, boolean active,
                           int nextLevel, long nextPower, List<Buff> choices, List<Buff> buffs, List<MemberDto> team, FirstDto first,
                           OriginalHeroLeaseService.LeaseHeroDto borrowed, boolean canLend) { }

    public record BattleDto(boolean victory, int level, boolean over, BattleReportDto battle, List<GrantedItem> award, TrialDto trial) { }

    public record AwardDto(List<GrantedItem> award, TrialDto trial) { }

    public record RewardRow(int from, int to, List<ItemDto> reward) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalTrialStateRepository stateRepo;
    private final OriginalTrialCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final OriginalMonsterBattleService battles;
    private final RunTeamService runTeams;
    private final OriginalHeroLeaseService leases;
    private final OriginalMailService mailService;
    private final TransactionTemplate settleTx;
    private OriginalMissionService missionService;
    private Clock clock = Clock.system(GameTime.zone());

    public OriginalTrialService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, OriginalTrialStateRepository stateRepo,
                                OriginalTrialCatalog catalog, OriginalItemCatalog items, OriginalDropService drops,
                                OriginalRewardService rewards, OriginalMonsterBattleService battles, RunTeamService runTeams,
                                OriginalHeroLeaseService leases, OriginalMailService mailService, PlatformTransactionManager txManager) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.battles = battles;
        this.runTeams = runTeams;
        this.leases = leases;
        this.mailService = mailService;
        this.settleTx = new TransactionTemplate(txManager);
        this.settleTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    public void setClock(Clock clock) { this.clock = clock; }

    private LocalDate today() { return GameTime.today(clock); }

    // ------------------------------------------------------------------ sang ngày

    @Scheduled(fixedDelayString = "${academy.trial.tick-ms:60000}")
    public void tick() {
        try {
            settleDay();
        } catch (RuntimeException ex) {
            log.warn("Khiêu Chiến Giới Hạn: chưa tổng kết được ngày, sẽ thử lại", ex);
        }
    }

    /** 0h: chặng đang đi dở được tính thưởng qua thư, phát thưởng hạng cho người có đánh trong ngày, rồi tính lại ải khởi điểm. */
    public synchronized void settleDay() {
        LocalDate day = today();
        if (!stateRepo.existsByPlayDayBefore(day)) return;
        settleTx.executeWithoutResult(status -> {
            List<OriginalTrialState> old = stateRepo.findByPlayDayBefore(day);
            for (OriginalTrialState s : old) {
                if (!s.isActive()) continue;
                List<ItemStack> loot = settleRun(s);
                if (!loot.isEmpty()) mailService.sendSystemMail(s.getPlayerId(), MAIL_DAILY, List.of(String.valueOf(s.getNextLevel() - 1)), loot);
            }
            List<OriginalTrialState> ranked = stateRepo.findAll().stream().filter(s -> s.getMaxLevel() > 0).sorted(RANK_ORDER).toList();
            for (int i = 0; i < ranked.size(); i++) {
                OriginalTrialState s = ranked.get(i);
                RankReward r = catalog.rewardOfRank(i + 1);
                if (!s.isPlayed() || !s.getPlayDay().isBefore(day) || r == null) continue;
                mailService.sendSystemMail(s.getPlayerId(), MAIL_RANK, List.of(String.valueOf(i + 1)), drops.preview(r.dropId()));
            }
            for (OriginalTrialState s : old) {
                s.setPlayDay(day);
                s.setPlayed(false);
                s.setStartLevel(Math.max(1, s.getMaxLevel() - START_BACK));
                s.setRewardLevel(s.getStartLevel() - 1);
                s.setNextLevel(s.getStartLevel());
            }
            stateRepo.saveAll(old);
        });
    }

    private OriginalTrialState stateOf(Long playerId) {
        return stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalTrialState s = new OriginalTrialState();
            s.setPlayerId(playerId);
            s.setPlayDay(today());
            return s;
        });
    }

    // ------------------------------------------------------------------ API

    /** INFINITETRIAL_OPEN. */
    public TrialDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return view(p, stateOf(p.getId()));
    }

    /** Bắt đầu chặng mới từ ải khởi điểm. leaseSlot: ô đặt tướng mượn của bạn bè. */
    @Transactional
    public TrialDto start(OriginalHeroFormationUpdateRequest req, Integer leaseSlot) {
        PlayerProfile p = lockedPlayer();
        OriginalTrialState st = stateOf(p.getId());
        if (st.isActive()) throw new IllegalStateException("Đang có một chặng chưa kết thúc.");
        if (st.getStartLevel() > catalog.maxLevel()) throw new IllegalStateException("Chúc mừng bạn đã vượt qua tất cả các ải");
        Long[] slots = new Long[5];
        for (var s : req.slots()) if (s.slotIndex() >= 0 && s.slotIndex() < 5) slots[s.slotIndex()] = s.originalHeroInstanceId();
        OriginalHeroLeaseService.Borrowed b = leaseSlot == null ? null : leases.selected(p);
        if (leaseSlot != null && b == null) throw new IllegalStateException("Tướng mượn không còn, hãy chọn lại.");
        RunTeam team = runTeams.create(p, req.pattern().name(), Arrays.asList(slots), req.reliefOriginalHeroInstanceId(), leaseSlot,
                b == null ? null : b.owner().getId(), b == null ? null : b.hero().getId());
        if (b != null) leases.thank(p, b);
        st.setTeamJson(runTeams.write(team));
        st.setActive(true);
        st.setPlayed(true);
        st.setNextLevel(st.getStartLevel());
        st.setBuffs("");
        st.setChoices(rollChoices());
        stateRepo.save(st);
        if (missionService != null) missionService.recordProgress(p.getId(), MISSION_JOIN, 1);
        return view(p, st);
    }

    private String rollChoices() {
        List<Buff> all = new ArrayList<>(catalog.buffs());
        Collections.shuffle(all);
        return all.stream().limit(catalog.buffChoices()).map(b -> String.valueOf(b.id())).collect(Collectors.joining(","));
    }

    /** INFINITETRIAL_CHOSESKILL. */
    @Transactional
    public TrialDto choose(int buffId) {
        PlayerProfile p = lockedPlayer();
        OriginalTrialState st = stateOf(p.getId());
        if (!st.isActive() || !idsOf(st.getChoices()).contains(buffId)) throw new IllegalArgumentException("Không có buff này để chọn.");
        Buff b = catalog.buff(buffId);
        if (b.attr() == 0) st.setTeamJson(runTeams.write(runTeams.read(st.getTeamJson()).map(m -> m.healed(b.value()))));
        else st.setBuffs(st.getBuffs() == null || st.getBuffs().isEmpty() ? String.valueOf(buffId) : st.getBuffs() + "," + buffId);
        st.setChoices("");
        stateRepo.save(st);
        return view(p, st);
    }

    /** INFINITETRIAL_CHALLENGE: đánh ải kế tiếp của chặng. */
    @Transactional
    public BattleDto challenge() {
        PlayerProfile p = lockedPlayer();
        OriginalTrialState st = stateOf(p.getId());
        if (!st.isActive()) throw new IllegalStateException("Hãy bày trận để bắt đầu.");
        if (!idsOf(st.getChoices()).isEmpty()) throw new IllegalStateException("Phải chọn 1 Buff mới được khiêu chiến tiếp");
        Level l = catalog.level(st.getNextLevel());
        RunTeamService.Built built = runTeams.build(p, runTeams.read(st.getTeamJson()));
        List<Buff> buffs = idsOf(st.getBuffs()).stream().map(catalog::buff).toList();
        built.all().forEach(u -> buffs.forEach(b -> u.boostStat(b.attr(), b.value())));
        long seed = System.nanoTime() ^ ((long) l.level() << 20);
        BattleReportDto sim = battles.fightWithTeam(built.team(), "Chưa bày trận", l.monsters(), catalog.book()::monster, catalog.book()::skill,
                l.level(), "T" + l.level(), "Khiêu Chiến Giới Hạn - Ải " + l.level(), FIGHT_GROUND, false, seed);
        boolean over = true;
        if (sim.victory()) {
            st.setTeamJson(runTeams.write(built.after()));
            st.setNextLevel(l.level() + 1);
            if (l.level() > st.getMaxLevel()) {
                st.setMaxLevel(l.level());
                st.setRecordAt(clock.millis());
                if (missionService != null) missionService.recordMaxProgress(p.getId(), MISSION_LEVEL, l.level());
            }
            over = l.level() >= catalog.maxLevel();
            if (!over && (l.level() + 1 - st.getStartLevel()) % catalog.buffEvery() == 0) st.setChoices(rollChoices());
        }
        List<GrantedItem> award = over ? grant(p, settleRun(st)) : List.of();
        stateRepo.save(st);
        return new BattleDto(sim.victory(), l.level(), over, sim, award, view(p, st));
    }

    /** INFINITETRIAL_CANCELCHALLENGE: dừng chặng và nhận thưởng tổng kết. */
    @Transactional
    public AwardDto quit() {
        PlayerProfile p = lockedPlayer();
        OriginalTrialState st = stateOf(p.getId());
        if (!st.isActive()) throw new IllegalStateException("Không có chặng nào đang đi.");
        List<GrantedItem> award = grant(p, settleRun(st));
        stateRepo.save(st);
        return new AwardDto(award, view(p, st));
    }

    /** Đóng chặng và tính thưởng ngày: mỗi ải chỉ cộng một lần trong ngày. */
    private List<ItemStack> settleRun(OriginalTrialState st) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        for (int lv = st.getRewardLevel() + 1; lv < st.getNextLevel(); lv++) {
            drops.roll(catalog.level(lv).dropId(), new Random()).forEach(s -> sum.merge(s.itemId(), s.count(), Long::sum));
        }
        st.setRewardLevel(Math.max(st.getRewardLevel(), st.getNextLevel() - 1));
        st.setActive(false);
        st.setChoices("");
        st.setBuffs("");
        st.setTeamJson(null);
        return sum.entrySet().stream().map(e -> new ItemStack(e.getKey(), e.getValue())).toList();
    }

    private List<GrantedItem> grant(PlayerProfile p, List<ItemStack> loot) {
        if (loot.isEmpty()) return List.of();
        List<GrantedItem> out = rewards.grant(p, loot).items();
        playerRepo.save(p);
        return out;
    }

    /** PLAYER_GETREWARD tid 3: thưởng vượt lần đầu, mỗi 5 ải một mốc. */
    @Transactional
    public AwardDto claimFirst() {
        PlayerProfile p = lockedPlayer();
        OriginalTrialState st = stateOf(p.getId());
        FirstClear f = catalog.firstClear(st.getFirstIndex() + 1);
        if (f == null || st.getMaxLevel() < f.level()) throw new IllegalStateException("Chưa có thưởng để nhận.");
        List<GrantedItem> award = grant(p, f.reward().stream().map(r -> new ItemStack(r[0], r[1])).toList());
        st.setFirstIndex(f.index());
        stateRepo.save(st);
        return new AwardDto(award, view(p, st));
    }

    public List<RewardRow> rankRewards() {
        return catalog.rankRewards().stream().map(r -> new RewardRow(r.from(), r.to(), itemsOf(drops.preview(r.dropId())))).toList();
    }

    public List<FirstDto> firstRewards() {
        List<FirstDto> out = new ArrayList<>();
        for (int i = 1; catalog.firstClear(i) != null; i++) out.add(firstDto(catalog.firstClear(i), false));
        return out;
    }

    /** Thưởng ngày của 11 ải kế tiếp chưa cộng hôm nay. */
    public List<RewardRow> dailyRewards() {
        OriginalTrialState st = stateOf(bootstrap.getOrCreateDefaultPlayer().getId());
        int from = Math.max(1, Math.min(st.getRewardLevel() + 1, catalog.maxLevel() - 10));
        return java.util.stream.IntStream.rangeClosed(from, Math.min(from + 10, catalog.maxLevel()))
                .mapToObj(lv -> new RewardRow(lv, lv, itemsOf(drops.preview(catalog.level(lv).dropId())))).toList();
    }

    public OriginalHeroLeaseService.LeaseDto leases() { return leases.view(bootstrap.getOrCreateDefaultPlayer()); }

    @Transactional
    public OriginalHeroLeaseService.LeaseDto lend(long heroId) { return leases.lend(lockedPlayer(), heroId); }

    @Transactional
    public OriginalHeroLeaseService.LeaseDto borrow(Long friendId) { return leases.choose(lockedPlayer(), friendId); }

    // ------------------------------------------------------------------ dùng chung

    private PlayerProfile lockedPlayer() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < OPEN_LEVEL) throw new IllegalStateException(OPEN_TEXT);
        return p;
    }

    private static List<Integer> idsOf(String csv) {
        return csv == null || csv.isBlank() ? List.of() : Arrays.stream(csv.split(",")).map(Integer::parseInt).toList();
    }

    private TrialDto view(PlayerProfile p, OriginalTrialState st) {
        FirstClear f = catalog.firstClear(st.getFirstIndex() + 1);
        Level next = catalog.level(st.getNextLevel());
        return new TrialDto(p.getPlayerLevel() >= OPEN_LEVEL, OPEN_TEXT, st.getMaxLevel(), catalog.maxLevel(), st.getStartLevel(),
                Math.max(0, Math.max(st.getRewardLevel(), st.isActive() ? st.getNextLevel() - 1 : 0) - st.getStartLevel() + 1), st.isActive(), st.getNextLevel(),
                next == null ? 0 : catalog.book().power(next.monsters()), idsOf(st.getChoices()).stream().map(catalog::buff).toList(),
                idsOf(st.getBuffs()).stream().map(catalog::buff).toList(), runTeams.view(runTeams.read(st.getTeamJson())),
                f == null ? null : firstDto(f, st.getMaxLevel() >= f.level()), leases.selectedDto(p), leases.canLend(p));
    }

    private FirstDto firstDto(FirstClear f, boolean claimable) {
        return new FirstDto(f.level(), itemsOf(f.reward().stream().map(r -> new ItemStack(r[0], r[1])).toList()), claimable);
    }

    private List<ItemDto> itemsOf(List<ItemStack> stacks) {
        return stacks.stream().map(s -> {
            var it = items.get(s.itemId());
            return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 1 : it.quality(), it == null ? s.itemId() : it.icon(), s.count());
        }).toList();
    }
}
