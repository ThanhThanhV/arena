package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalChaosCatalog;
import com.academy.arena.domain.catalog.OriginalChaosCatalog.Level;
import com.academy.arena.domain.catalog.OriginalChaosCatalog.RankReward;
import com.academy.arena.domain.catalog.OriginalChaosCatalog.World;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.OriginalChaosState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.OriginalLineupType;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalChaosDtos.AwardDto;
import com.academy.arena.dto.OriginalChaosDtos.BattleDto;
import com.academy.arena.dto.OriginalChaosDtos.ChaosDto;
import com.academy.arena.dto.OriginalChaosDtos.LevelDto;
import com.academy.arena.dto.OriginalChaosDtos.RankRewardDto;
import com.academy.arena.dto.OriginalChaosDtos.SkillDto;
import com.academy.arena.dto.OriginalChaosDtos.WorldDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalChaosStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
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
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.LongStream;

/**
 * Thế Giới Hỗn Loạn (UIChaos*.lua, Luật 32): 5 thế giới mở lần lượt trong tuần, mỗi thế giới 10 tầng, thưởng vật liệu Thánh Văn.
 * Lượt dùng chung, thắng mới trừ; 0h thứ Hai xóa tiến độ và phát thưởng hạng. Phần server gốc không có trong APK ghi ở Q50.
 */
@Service
public class OriginalChaosService {

    private static final Logger log = LoggerFactory.getLogger(OriginalChaosService.class);

    /** TAB_Adventure[8] / TAB_GlobleValue[10480]. */
    static final int OPEN_LEVEL = 78;
    /** TAB_FightGround[6001].Round. */
    private static final int MAX_ROUNDS = 20;
    private static final String OPEN_TEXT = "Cấp " + OPEN_LEVEL + " mở";
    /** TAB_Mail[36] Thưởng xếp hạng Thế Giới Hỗn Loạn. */
    static final int MAIL_RANK = 36;
    /** TAB_Achievement loại 72: Vượt ải Thế Giới Hỗn Loạn N. */
    static final int MISSION_LEVEL = 72;
    private static final String[] DAY = {"Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6"};

    /** Thứ tự xếp hạng tuần: nhiều ải hơn, bằng nhau thì ai đạt trước. */
    static final Comparator<OriginalChaosState> RANK_ORDER = Comparator.comparingInt(OriginalChaosState::getWeekClears).reversed()
            .thenComparingLong(OriginalChaosState::getLastClearAt).thenComparingLong(OriginalChaosState::getPlayerId);

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalChaosStateRepository stateRepo;
    private final OriginalChaosCatalog catalog;
    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final OriginalMailService mailService;
    private final TransactionTemplate settleTx;
    private OriginalMissionService missionService;

    private OriginalPrivilegeService privileges;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    public void setPrivileges(OriginalPrivilegeService privileges) { this.privileges = privileges; }

    private int freeMax(Long playerId) { return catalog.freeCount() + (privileges == null ? 0 : privileges.chaosFree(playerId)); }

    private int buyMax(Long playerId) { return catalog.buyCount() + (privileges == null ? 0 : privileges.chaosBuy(playerId)); }
    private Clock clock = Clock.system(GameTime.zone());

    public OriginalChaosService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo,
                                OriginalChaosStateRepository stateRepo, OriginalChaosCatalog catalog, OriginalItemCatalog items,
                                OriginalDropService drops, OriginalRewardService rewards, CombatTeamBuilderService teamBuilder,
                                OriginalMonsterBattleService battles, OriginalMailService mailService,
                                PlatformTransactionManager txManager) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.mailService = mailService;
        this.settleTx = new TransactionTemplate(txManager);
        this.settleTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) { this.missionService = missionService; }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ ngày / tuần

    private LocalDate today() { return GameTime.today(clock); }

    private static LocalDate mondayOf(LocalDate day) { return day.with(DayOfWeek.MONDAY); }

    @Scheduled(fixedDelayString = "${academy.chaos.tick-ms:60000}")
    public void tick() {
        try {
            settleWeek();
        } catch (RuntimeException ex) {
            log.warn("Thế Giới Hỗn Loạn: chưa tổng kết được tuần, sẽ thử lại", ex);
        }
    }

    /**
     * Sang tuần mới: gửi thưởng hạng tuần cũ rồi xóa tiến độ. Chạy theo lịch và trước mỗi API, nên không người chơi nào
     * bị xóa tiến độ khi chưa được xếp hạng; server tắt qua thứ Hai thì bật lại vẫn phát.
     */
    public synchronized void settleWeek() {
        LocalDate monday = mondayOf(today());
        if (!stateRepo.existsByWeekStartBefore(monday)) return;
        settleTx.executeWithoutResult(status -> {
            List<OriginalChaosState> old = stateRepo.findByWeekStartBefore(monday);
            old.stream().map(OriginalChaosState::getWeekStart).distinct().forEach(week -> {
                List<OriginalChaosState> ranked = old.stream()
                        .filter(s -> week.equals(s.getWeekStart()) && s.getWeekClears() > 0).sorted(RANK_ORDER).toList();
                for (int i = 0; i < ranked.size(); i++) {
                    RankReward r = catalog.rewardOfRank(i + 1);
                    if (r == null) break;
                    mailService.sendSystemMail(ranked.get(i).getPlayerId(), MAIL_RANK, List.of(String.valueOf(i + 1)), drops.preview(r.dropId()));
                }
            });
            for (OriginalChaosState s : old) {
                s.setWeekStart(monday);
                s.setWeekClears(0);
                s.setLastClearAt(0);
                s.clearLevels();
            }
            stateRepo.saveAll(old);
        });
    }

    private OriginalChaosState stateOf(Long playerId) {
        LocalDate today = today();
        OriginalChaosState st = stateRepo.findByPlayerId(playerId).orElseGet(() -> {
            OriginalChaosState s = new OriginalChaosState();
            s.setPlayerId(playerId);
            s.setWeekStart(mondayOf(today));
            return s;
        });
        if (!today.equals(st.getResetDate())) {
            st.setResetDate(today);
            st.setFreeCount(freeMax(playerId));
            st.setBuyCount(0);
        }
        return st;
    }

    private boolean openToday(World w) { return w.days().contains(today().getDayOfWeek().getValue()); }

    private static String openText(World w) {
        return DAY[w.days().stream().filter(d -> d <= 5).findFirst().orElse(1) - 1] + ", cuối tuần mở";
    }

    // ------------------------------------------------------------------ API

    /** CHAOS_INIT. */
    public ChaosDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayer();
        return view(p, stateOf(p.getId()));
    }

    /** CHAOS_BATTLE: đánh tầng kế tiếp trong tuần; thua không mất lượt. */
    @Transactional
    public BattleDto challenge(int race, int level) {
        PlayerProfile p = lockedPlayer();
        OriginalChaosState st = stateOf(p.getId());
        World w = requireWorld(race);
        Level l = catalog.level(race, level);
        if (l == null) throw new IllegalArgumentException("Không có tầng " + level + ".");
        if (level <= st.level(race)) throw new IllegalStateException("Tầng này đã vượt, hãy dùng càn quét.");
        if (level > st.level(race) + 1) throw new IllegalStateException("Cần vượt tầng " + (st.level(race) + 1) + " trước.");
        if (st.getFreeCount() <= 0) throw new IllegalStateException("Chưa đủ lượt khiêu chiến");

        CombatTeamBuilderService.TeamBuild team = teamBuilder.buildModeFormationTeam(p, OriginalLineupType.CHAOS.getCode());
        boostTeam(team, w);
        long seed = System.nanoTime() ^ ((long) l.id() << 24);
        BattleReportDto sim = battles.fightWithTeam(team, "Chưa bày trận", l.monsters(), catalog::monster, catalog::skill, l.id(),
                "H" + race + "-" + level, l.name(), l.fightGround(), false, seed, MAX_ROUNDS, u -> { });
        List<GrantedItem> award = List.of();
        if (sim.victory()) {
            st.setFreeCount(st.getFreeCount() - 1);
            passLevel(p, st, race, level);
            award = rewards.grant(p, drops.roll(l.firstDrop(), new Random(seed))).items();
            playerRepo.save(p);
        }
        stateRepo.save(st);
        return new BattleDto(sim.victory(), race, level, sim, award, view(p, st));
    }

    /** CHAOS_LEVEL_AUTO: càn quét một tầng đã vượt trong tuần. */
    @Transactional
    public AwardDto sweep(int race, int level, int count) {
        PlayerProfile p = lockedPlayer();
        OriginalChaosState st = stateOf(p.getId());
        requireWorld(race);
        Level l = catalog.level(race, level);
        if (l == null || level > st.level(race)) throw new IllegalStateException("Vượt tầng này trong tuần rồi mới càn quét được.");
        if (count < 1) throw new IllegalArgumentException("Số lượt phải từ 1 trở lên.");
        if (st.getFreeCount() < count) throw new IllegalStateException("Chưa đủ lượt khiêu chiến");
        List<ItemStack> loot = new ArrayList<>();
        for (int i = 0; i < count; i++) loot.addAll(drops.roll(l.sweepDrop(), new Random()));
        return finishAuto(p, st, 0, count, loot);
    }

    /** CHAOS_AUTO (Khiêu chiến nhanh): từng vượt hết 10 tầng thì dùng cả số lượt để qua tầng, dư lượt thì càn quét tầng đỉnh. */
    @Transactional
    public AwardDto fast(int race) {
        PlayerProfile p = lockedPlayer();
        OriginalChaosState st = stateOf(p.getId());
        requireWorld(race);
        List<Level> all = catalog.levels(race);
        if (st.maxLevel(race) < all.size()) throw new IllegalStateException("Vượt hết " + all.size() + " tầng một lần để mở Khiêu chiến nhanh.");
        int count = st.getFreeCount();
        if (count <= 0) throw new IllegalStateException("Chưa đủ lượt khiêu chiến");
        int first = Math.min(count, all.size() - st.level(race));
        List<ItemStack> loot = new ArrayList<>();
        for (int i = 0; i < first; i++) {
            int level = st.level(race) + 1;
            loot.addAll(drops.roll(catalog.level(race, level).firstDrop(), new Random()));
            passLevel(p, st, race, level);
        }
        for (int i = first; i < count; i++) loot.addAll(drops.roll(all.get(all.size() - 1).sweepDrop(), new Random()));
        return finishAuto(p, st, first, count - first, loot);
    }

    private AwardDto finishAuto(PlayerProfile p, OriginalChaosState st, int first, int sweeps, List<ItemStack> loot) {
        st.setFreeCount(st.getFreeCount() - first - sweeps);
        Map<Integer, Long> sum = new LinkedHashMap<>();
        loot.forEach(s -> sum.merge(s.itemId(), s.count(), Long::sum));
        List<GrantedItem> award = rewards.grant(p, sum.entrySet().stream().map(e -> new ItemStack(e.getKey(), e.getValue())).toList()).items();
        playerRepo.save(p);
        stateRepo.save(st);
        return new AwardDto(first, sweeps, award, view(p, st));
    }

    /** CHAOS_BUY_COUNT. */
    @Transactional
    public ChaosDto buy(int count) {
        PlayerProfile p = lockedPlayer();
        OriginalChaosState st = stateOf(p.getId());
        if (count < 1) throw new IllegalArgumentException("Số lượt phải từ 1 trở lên.");
        if (st.getFreeCount() >= freeMax(p.getId())) throw new IllegalStateException("Lượt khiêu chiến hiện tại đã đầy");
        if (count > buyMax(p.getId()) - st.getBuyCount() || count > freeMax(p.getId()) - st.getFreeCount()) {
            throw new IllegalStateException("Lượt mua không đủ");
        }
        long cost = LongStream.range(st.getBuyCount(), st.getBuyCount() + count).map(i -> catalog.buyPrice((int) i)).sum();
        if (p.getGems() < cost) throw new IllegalStateException("Kim Cương không đủ (cần " + cost + ").");
        p.setGems(p.getGems() - cost);
        st.setBuyCount(st.getBuyCount() + count);
        st.setFreeCount(st.getFreeCount() + count);
        playerRepo.save(p);
        stateRepo.save(st);
        return view(p, st);
    }

    /** Thưởng hạng tuần (TAB_ChaosReward) cho thẻ "Xem thưởng". */
    public List<RankRewardDto> rankRewards() {
        return catalog.rankRewards().stream().map(r -> new RankRewardDto(r.from(), r.to(), preview(r.dropId()))).toList();
    }

    // ------------------------------------------------------------------ dùng chung

    private PlayerProfile lockedPlayer() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < OPEN_LEVEL) throw new IllegalStateException(OPEN_TEXT);
        return p;
    }

    private World requireWorld(int race) {
        World w = catalog.world(race);
        if (w == null) throw new IllegalArgumentException("Không có thế giới này.");
        if (!openToday(w)) throw new IllegalStateException(openText(w));
        return w;
    }

    private void passLevel(PlayerProfile p, OriginalChaosState st, int race, int level) {
        st.setLevel(race, level);
        st.setWeekClears(st.getWeekClears() + 1);
        st.setLastClearAt(clock.millis());
        if (missionService != null) missionService.recordMaxProgress(p.getId(), MISSION_LEVEL, level);
    }

    /** Kỹ năng sân 51001 / 52001… trên quái: tướng phe ta đúng hệ được cộng công suốt trận. */
    static void boostTeam(CombatTeamBuilderService.TeamBuild team, World w) {
        Faction boosted = OriginalHeroStatCalculatorService.mapRaceToFaction(w.boostRace());
        List<CombatUnit> units = new ArrayList<>(team.units());
        if (team.reinforcementUnit() != null) units.add(team.reinforcementUnit());
        units.stream().filter(u -> u.getTemplate().faction() == boosted).forEach(u -> u.setFieldAtkPct(w.boostPct()));
    }

    private ChaosDto view(PlayerProfile p, OriginalChaosState st) {
        int buyLeft = Math.max(0, buyMax(p.getId()) - st.getBuyCount());
        LocalDateTime now = GameTime.nowDateTime(clock);
        List<WorldDto> worlds = catalog.worlds().stream().map(w -> new WorldDto(w.race(), w.name(), w.describe(), w.heroName(),
                openToday(w), openText(w), st.level(w.race()), st.maxLevel(w.race()),
                w.skills().stream().map(s -> new SkillDto(s.id(), s.icon(), s.level(), s.name(), s.desc())).toList(),
                catalog.levels(w.race()).stream().map(l -> new LevelDto(l.level(), l.power(), preview(l.firstDrop()), preview(l.sweepDrop()))).toList()
        )).toList();
        return new ChaosDto(p.getPlayerLevel() >= OPEN_LEVEL, OPEN_TEXT, st.getFreeCount(), freeMax(p.getId()), buyLeft,
                LongStream.range(st.getBuyCount(), Math.max(st.getBuyCount(), buyMax(p.getId()))).map(i -> catalog.buyPrice((int) i)).boxed().toList(),
                Duration.between(now, now.toLocalDate().plusDays(1).atStartOfDay()).toSeconds(), st.getWeekClears(), worlds);
    }

    private List<ItemDto> preview(int dropId) {
        return drops.preview(dropId).stream().map(s -> {
            var it = items.get(s.itemId());
            return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 1 : it.quality(), it == null ? s.itemId() : it.icon(), s.count());
        }).toList();
    }
}
