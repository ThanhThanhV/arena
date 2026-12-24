package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalChessCatalog.RankReward;
import com.academy.arena.domain.catalog.OriginalRebornCatalog;
import com.academy.arena.domain.catalog.OriginalRebornCatalog.Boss;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.OriginalRebornBossState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.BattleReportDto;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.dto.RankDtos.RankEntryDto;
import com.academy.arena.repository.OriginalRebornBossRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalChessService.RewardRow;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.Clock;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Edo Tensei (UIAdventureRebirth*.lua, Luật 109): 9 Boss cả server đánh chung HP, thưởng theo hạng sát thương khi Boss gục hoặc lúc 18 giờ,
 * người ra đòn cuối nhận thưởng kích sát. Quy ước Q58.
 */
@Service
public class OriginalRebornService {

    private static final Logger log = LoggerFactory.getLogger(OriginalRebornService.class);

    static final String MODE = "REBORN";
    /** TAB_FightGround[3004]: 10 hiệp. */
    private static final int FIGHT_GROUND = 3004;
    private static final int ROUNDS = 10;
    private static final int RESET_HOUR = 18;
    private static final int MAIL_KILL = 71;
    private static final int MAIL_RANK = 72;
    private static final int RANK_ROWS = 50;

    public static class Run {
        public int used;
        /** Mốc hồi lượt kế tiếp (ms), 0 khi đủ lượt. */
        public long recoverAt;
        /** Ô → lần đánh gần nhất (ms). */
        public Map<Integer, Long> lastFight = new HashMap<>();
    }

    public record Hurt(long total, long at) { }

    public record BossDto(int slot, String name, String modelId, int level, long hp, long maxHp, String des, int rank, long myHurt, long reviveIn, long cooldownIn, List<ItemDto> killReward) { }

    public record RebornDto(boolean open, String openText, int left, int max, long recoverIn, List<BossDto> bosses) { }

    public record FightDto(long damage, boolean killed, int rank, BattleReportDto battle, List<GrantedItem> award, RebornDto reborn) { }

    public record RankDto(List<RankEntryDto> rows, int myRank, RankEntryDto me, List<RewardRow> rewards) { }

    private final PlayerBootstrapService bootstrap;
    private final PlayerProfileRepository playerRepo;
    private final OriginalRebornBossRepository bossRepo;
    private final OriginalRebornCatalog catalog;
    private final OriginalStrongerService worldLevels;
    private final CombatTeamBuilderService teamBuilder;
    private final OriginalMonsterBattleService battles;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final OriginalDropService drops;
    private final OriginalMailService mailService;
    private final RankService ranks;
    private final ObjectMapper mapper;
    private final TransactionTemplate tx;
    private Clock clock = Clock.system(GameTime.zone());
    private final Random rng = new Random();

    public OriginalRebornService(PlayerBootstrapService bootstrap, PlayerProfileRepository playerRepo, OriginalRebornBossRepository bossRepo, OriginalRebornCatalog catalog,
                                 OriginalStrongerService worldLevels, CombatTeamBuilderService teamBuilder, OriginalMonsterBattleService battles, ModeRunStore store,
                                 ModeItemService items, OriginalDropService drops, OriginalMailService mailService, RankService ranks, ObjectMapper mapper,
                                 PlatformTransactionManager txManager) {
        this.bootstrap = bootstrap;
        this.playerRepo = playerRepo;
        this.bossRepo = bossRepo;
        this.catalog = catalog;
        this.worldLevels = worldLevels;
        this.teamBuilder = teamBuilder;
        this.battles = battles;
        this.store = store;
        this.items = items;
        this.drops = drops;
        this.mailService = mailService;
        this.ranks = ranks;
        this.mapper = mapper;
        this.tx = new TransactionTemplate(txManager);
    }

    public void setClock(Clock clock) { this.clock = clock; }

    // ------------------------------------------------------------------ Boss chung

    /** Ngày bắt đầu của kỳ: 18:00 hôm trước tới 18:00 hôm nay. */
    private long period() { return LocalDateTime.now(clock.withZone(GameTime.zone())).minusHours(RESET_HOUR).toLocalDate().toEpochDay(); }

    @Scheduled(fixedDelayString = "${academy.reborn.tick-ms:60000}")
    public void tick() {
        try {
            settleDue();
        } catch (RuntimeException ex) {
            log.warn("Edo Tensei: chưa phát được thưởng xếp hạng, sẽ thử lại", ex);
        }
    }

    /** Qua 18 giờ thì phát thưởng hạng của kỳ cũ; Boss mới đứng lên khi có người vào xem. */
    public void settleDue() {
        for (int slot = 1; slot <= catalog.slots(); slot++) {
            int s = slot;
            tx.executeWithoutResult(status -> bossRepo.findForUpdate(s).filter(b -> b.getPeriodDay() < period()).ifPresent(b -> {
                payRanks(b);
                b.setHurts("{}");
                bossRepo.save(b);
            }));
        }
    }

    private Map<Long, Hurt> hurts(OriginalRebornBossState b) {
        try {
            return mapper.readValue(b.getHurts(), new TypeReference<LinkedHashMap<Long, Hurt>>() { });
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Dữ liệu Boss Edo Tensei bị hỏng", e);
        }
    }

    private List<Long> order(Map<Long, Hurt> hurts) {
        return hurts.entrySet().stream().sorted(Comparator.comparingLong((Map.Entry<Long, Hurt> e) -> e.getValue().total()).reversed().thenComparingLong(e -> e.getValue().at()))
                .map(Map.Entry::getKey).filter(playerRepo::existsById).toList();
    }

    private void payRanks(OriginalRebornBossState b) {
        List<Long> order = order(hurts(b));
        for (RankReward r : catalog.ranks(catalog.boss(b.getBossId()).rankId())) {
            for (int rank = r.from(); rank <= Math.min(r.to(), order.size()); rank++) {
                mailService.sendSystemMail(order.get(rank - 1), MAIL_RANK, List.of(String.valueOf(rank)), drops.preview(r.dropId()));
            }
        }
    }

    /** Khóa ô Boss và làm mới nếu sang kỳ mới hoặc đã đủ giờ hồi sinh. */
    private OriginalRebornBossState boss(int slot) {
        if (slot < 1 || slot > catalog.slots()) throw new IllegalArgumentException("Không có Boss này.");
        OriginalRebornBossState b = bossRepo.findForUpdate(slot).orElse(null);
        boolean fresh = b == null;
        if (fresh) b = new OriginalRebornBossState(slot);
        boolean newPeriod = fresh || b.getPeriodDay() < period();
        boolean revived = !newPeriod && b.getHp() <= 0 && clock.millis() >= b.getDiedAt() + catalog.boss(b.getBossId()).reborn() * 1000L;
        if (newPeriod || revived) {
            if (newPeriod && !fresh) payRanks(b); // Boss gục thì thưởng hạng đã phát lúc đó và bảng đã xóa
            Boss spec = catalog.at(slot, worldLevels.getWorldLevel().worldLevel());
            b.setBossId(spec.id());
            b.setPeriodDay(period());
            b.setHp(maxHp(spec));
            b.setDiedAt(0);
            b.setHurts("{}");
            b = bossRepo.save(b);
        }
        return b;
    }

    private Monster monster(Boss b) { return catalog.book().monster(b.monster().monsterId()); }

    private long maxHp(Boss b) { return monster(b).attributes().getOrDefault(2, 1L); }

    // ------------------------------------------------------------------ người chơi

    private Run run(OriginalModeRun row) {
        Run r = store.read(row, Run.class);
        if (r == null) return new Run();
        long step = catalog.recover() * 1000L;
        while (r.used > 0 && r.recoverAt > 0 && clock.millis() >= r.recoverAt) {
            r.used--;
            r.recoverAt = r.used > 0 ? r.recoverAt + step : 0;
        }
        return r;
    }

    private String openText() { return "Cấp " + catalog.openLevel() + " mở"; }

    @Transactional
    public RebornDto overview() {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) return new RebornDto(false, openText(), 0, 0, 0, List.of());
        return view(p, run(store.row(p.getId(), MODE)));
    }

    @Transactional
    public FightDto fight(int slot) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        if (p.getPlayerLevel() < catalog.openLevel()) throw new IllegalStateException(openText());
        OriginalModeRun row = store.row(p.getId(), MODE);
        Run run = run(row);
        if (run.used >= catalog.times()) throw new IllegalStateException("Chưa đủ lượt khiêu chiến");
        OriginalRebornBossState b = boss(slot);
        Boss spec = catalog.boss(b.getBossId());
        if (b.getHp() <= 0) throw new IllegalStateException("Boss đang chờ hồi sinh.");
        if (cooldown(run, slot, spec) > 0) throw new IllegalStateException("Vừa khiêu chiến Boss này, hãy chờ một lát.");
        long before = b.getHp();
        CombatUnit[] foe = new CombatUnit[1];
        BattleReportDto sim = battles.fightWithTeam(teamBuilder.buildActiveFormationTeam(p), "Chưa bày trận", List.of(spec.monster()), catalog.book()::monster, catalog.book()::skill,
                slot, "REBORN_" + spec.id(), monster(spec).name(), FIGHT_GROUND, true, System.nanoTime(), ROUNDS, u -> {
                    u.carryIn((double) before / u.getMaxHp(), 0, 0);
                    foe[0] = u;
                });
        // Boss tự hồi HP trong trận không được tính lại vào HP chung
        long dealt = sim.events().stream().filter(CombatEngineService::isPlayerDamageAgainstEnemy).mapToLong(e -> Math.max(0, e.amount())).sum();
        long damage = foe[0].isAlive() ? Math.min(before, dealt) : before;
        long left = before - damage;
        Map<Long, Hurt> hurts = hurts(b);
        if (damage > 0) hurts.merge(p.getId(), new Hurt(damage, clock.millis()), (x, y) -> new Hurt(x.total() + y.total(), y.at()));
        int rank = order(hurts).indexOf(p.getId()) + 1;
        b.setHp(left);
        write(b, hurts);
        if (left <= 0) {
            b.setDiedAt(clock.millis());
            payRanks(b);
            write(b, Map.of());
            mailService.sendSystemMail(p.getId(), MAIL_KILL, List.of(), drops.preview(spec.killDrop()));
        }
        bossRepo.save(b);
        run.used++;
        if (run.recoverAt == 0) run.recoverAt = clock.millis() + catalog.recover() * 1000L;
        run.lastFight.put(slot, clock.millis());
        store.save(row, period(), run);
        List<GrantedItem> award = items.grant(p, items.roll(spec.joinDrop(), rng));
        return new FightDto(damage, left <= 0, rank, sim, award, view(p, run));
    }

    private void write(OriginalRebornBossState b, Map<Long, Hurt> hurts) {
        try {
            b.setHurts(mapper.writeValueAsString(hurts));
        } catch (JsonProcessingException e) {
            throw new IllegalStateException(e);
        }
    }

    private long cooldown(Run run, int slot, Boss spec) {
        return Math.max(0, (run.lastFight.getOrDefault(slot, 0L) + spec.cooldown() * 1000L - clock.millis() + 999) / 1000);
    }

    @Transactional
    public RankDto rank(int slot) {
        PlayerProfile me = bootstrap.getOrCreateDefaultPlayer();
        OriginalRebornBossState b = boss(slot);
        Map<Long, Hurt> hurts = hurts(b);
        List<Long> order = order(hurts);
        List<RankEntryDto> rows = new ArrayList<>();
        for (int i = 0; i < Math.min(RANK_ROWS, order.size()); i++) {
            rows.add(ranks.row(playerRepo.findById(order.get(i)).orElseThrow(), i + 1, hurts.get(order.get(i)).total(), order.get(i).equals(me.getId())));
        }
        int mine = order.indexOf(me.getId()) + 1;
        return new RankDto(rows, mine, ranks.row(me, mine, mine == 0 ? 0 : hurts.get(me.getId()).total(), true),
                catalog.ranks(catalog.boss(b.getBossId()).rankId()).stream().map(r -> new RewardRow(r.from(), r.to(), items.preview(r.dropId()))).toList());
    }

    private RebornDto view(PlayerProfile p, Run run) {
        List<BossDto> out = new ArrayList<>();
        for (int slot = 1; slot <= catalog.slots(); slot++) {
            OriginalRebornBossState b = boss(slot);
            Boss spec = catalog.boss(b.getBossId());
            Monster m = monster(spec);
            Map<Long, Hurt> hurts = hurts(b);
            Hurt mine = hurts.get(p.getId());
            out.add(new BossDto(slot, m.name(), String.valueOf(m.shapeId()), m.level(), b.getHp(), maxHp(spec), spec.des(), mine == null ? 0 : order(hurts).indexOf(p.getId()) + 1,
                    mine == null ? 0 : mine.total(), b.getHp() > 0 ? 0 : Math.max(0, (b.getDiedAt() + spec.reborn() * 1000L - clock.millis()) / 1000), cooldown(run, slot, spec),
                    items.preview(spec.killDrop())));
        }
        return new RebornDto(true, "", catalog.times() - run.used, catalog.times(), run.recoverAt == 0 ? 0 : Math.max(0, (run.recoverAt - clock.millis()) / 1000), out);
    }
}
