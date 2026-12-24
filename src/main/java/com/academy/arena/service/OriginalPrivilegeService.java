package com.academy.arena.service;

import com.academy.arena.domain.catalog.EventStoreCatalog;
import com.academy.arena.domain.catalog.EventStoreCatalog.Kind;
import com.academy.arena.domain.catalog.EventStoreCatalog.Product;
import com.academy.arena.domain.entity.OriginalModeRun;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.OriginalChaosStateRepository;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import com.academy.arena.util.GameTime;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;

/** Đặc quyền, thẻ tháng / tuần và gói quà bán bằng Kim Cương (UIRechargeTitle). Hiệu lực đặc quyền theo TAB_Vip loại 2–8. Quy ước Q73. */
@Service
public class OriginalPrivilegeService {

    static final String MODE = "PRIVILEGE";
    private static final int DIAMOND = 8002;
    private static final long DAY = 86_400_000L;
    /** TAB_ActivityChargegift.privilegeType. */
    private static final int FAST = 2;
    private static final int CHAOS = 4;
    private static final int RISK_PURPLE = 5;
    private static final int RISK_ORANGE = 6;
    private static final int CHESS = 8;
    /** TAB_Vip 10011 / 10012, 10071 / 10072, 60004 / 60005: phần cộng thêm của từng đặc quyền. */
    private static final int FAST_FREE = 2;
    private static final int FAST_BUY = 5;
    private static final int CHAOS_FREE = 2;
    private static final int CHAOS_BUY = 8;
    private static final int CHESS_DICE = 1;
    private static final int CHESS_BUY = 6;
    /** TAB_RandType bảo đảm nhiệm vụ Tím / Cam; TAB_GlobleValue 10037 / 10038: ở lượt làm mới trả phí thứ mấy. */
    private static final int PURPLE_ROLL = 4;
    private static final int ORANGE_ROLL = 5;
    private static final int PURPLE_NTH = 1;
    private static final int ORANGE_NTH = 3;

    public static class Owned {
        /** Mua vĩnh viễn. */
        public Set<Integer> ids = new TreeSet<>();
        /** Hết hạn lúc nào (mili giây). */
        public Map<Integer, Long> until = new HashMap<>();
        /** Ngày nhận quà gần nhất. */
        public Map<Integer, Long> gift = new HashMap<>();
        public Map<Integer, Integer> bought = new HashMap<>();
        /** Kỳ của số lượt trong bought. */
        public Map<Integer, Long> period = new HashMap<>();
    }

    /** left: số lượt còn mua được của gói, −1 nếu không giới hạn; leftMs: thời hạn còn lại; claimable: quà ngày chưa nhận. */
    public record ProductDto(int id, String kind, String name, String desc, int icon, int price, int openLevel, int days, boolean active, boolean forever, long leftMs, boolean claimable,
                             int left, String limit, List<ItemDto> items, List<ItemDto> daily) { }

    public record StoreAwardDto(List<GrantedItem> award, List<ProductDto> products) { }

    private final PlayerBootstrapService bootstrap;
    private final EventStoreCatalog catalog;
    private final ModeRunStore store;
    private final ModeItemService items;
    private final OriginalChaosStateRepository chaosRepo;
    private Clock clock = Clock.system(GameTime.zone());

    public OriginalPrivilegeService(PlayerBootstrapService bootstrap, EventStoreCatalog catalog, ModeRunStore store, ModeItemService items, OriginalChaosStateRepository chaosRepo) {
        this.bootstrap = bootstrap;
        this.catalog = catalog;
        this.store = store;
        this.items = items;
        this.chaosRepo = chaosRepo;
    }

    public void setClock(Clock clock) { this.clock = clock; }

    private Owned owned(Long playerId) {
        Owned o = store.read(store.row(playerId, MODE), Owned.class);
        return o == null ? new Owned() : o;
    }

    private LocalDate today() { return LocalDate.now(clock.withZone(GameTime.zone())); }

    private boolean active(Owned o, Product p) { return o.ids.contains(p.id()) || o.until.getOrDefault(p.id(), 0L) > clock.millis(); }

    private long period(Product p) {
        return switch (p.limit()) {
            case WEEK -> today().with(DayOfWeek.MONDAY).toEpochDay();
            case MONTH -> today().withDayOfMonth(1).toEpochDay();
            case ONCE -> 0;
        };
    }

    private int left(Owned o, Product p) {
        if (p.kind() != Kind.PACK) return -1;
        int used = o.period.getOrDefault(p.id(), -1L) == period(p) ? o.bought.getOrDefault(p.id(), 0) : 0;
        return Math.max(0, p.times() - used);
    }

    private boolean claimable(Owned o, Product p) { return !p.daily().isEmpty() && active(o, p) && o.gift.getOrDefault(p.id(), 0L) != today().toEpochDay(); }

    private List<ProductDto> view(Owned o) {
        return catalog.products().stream().map(p -> new ProductDto(p.id(), p.kind().name(), p.name(), p.desc(), p.icon(), p.price(), p.level(), p.days(), active(o, p), o.ids.contains(p.id()),
                Math.max(0, o.until.getOrDefault(p.id(), 0L) - clock.millis()), claimable(o, p), left(o, p), p.limit() == null ? "" : p.limit().name(), items.items(p.items()), items.items(p.daily()))).toList();
    }

    @Transactional(readOnly = true)
    public List<ProductDto> list() { return view(owned(bootstrap.getOrCreateDefaultPlayer().getId())); }

    /** Có quà ngày chưa nhận, dùng cho chấm đỏ. */
    public boolean anyClaimable(Long playerId) {
        Owned o = owned(playerId);
        return catalog.products().stream().anyMatch(p -> claimable(o, p));
    }

    /** Mua lại khi còn hạn thì cộng dồn ngày. */
    @Transactional
    public StoreAwardDto buy(int id) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        Product v = catalog.product(id);
        if (p.getPlayerLevel() < v.level()) throw new IllegalStateException("Cấp " + v.level() + " mở.");
        Owned o = owned(p.getId());
        boolean fresh = !active(o, v);
        if (o.ids.contains(id)) throw new IllegalStateException("Đã có đặc quyền này.");
        if (v.kind() == Kind.PACK) {
            if (left(o, v) <= 0) throw new IllegalStateException("Đã hết lượt mua gói này.");
            o.bought.put(id, v.times() - left(o, v) + 1);
            o.period.put(id, period(v));
        } else if (v.days() == 0) {
            o.ids.add(id);
        } else {
            o.until.put(id, Math.max(clock.millis(), o.until.getOrDefault(id, 0L)) + v.days() * DAY);
        }
        items.pay(p, DIAMOND, v.price());
        List<GrantedItem> award = items.grant(p, v.items());
        // Lượt Hỗn Loạn trong ngày đã chia từ trước nên cộng ngay phần thêm
        if (v.type() == CHAOS && fresh) chaosRepo.findByPlayerId(p.getId()).filter(s -> today().equals(s.getResetDate())).ifPresent(s -> {
            s.setFreeCount(s.getFreeCount() + CHAOS_FREE);
            chaosRepo.save(s);
        });
        save(p, o);
        return new StoreAwardDto(award, view(o));
    }

    private void save(PlayerProfile p, Owned o) {
        OriginalModeRun row = store.row(p.getId(), MODE);
        store.save(row, 0, o);
    }

    @Transactional
    public StoreAwardDto claim(int id) {
        PlayerProfile p = bootstrap.getOrCreateDefaultPlayerForUpdate();
        Product v = catalog.product(id);
        Owned o = owned(p.getId());
        if (!claimable(o, v)) throw new IllegalStateException(active(o, v) ? "Hôm nay đã nhận." : "Chưa kích hoạt.");
        o.gift.put(id, today().toEpochDay());
        List<GrantedItem> award = items.grant(p, v.daily());
        save(p, o);
        return new StoreAwardDto(award, view(o));
    }

    // ------------------------------------------------------------------ hiệu lực

    private boolean has(Long playerId, int type) {
        Owned o = owned(playerId);
        return catalog.products().stream().anyMatch(p -> p.kind() == Kind.PRIVILEGE && p.type() == type && active(o, p));
    }

    public int fastFree(Long playerId) { return has(playerId, FAST) ? FAST_FREE : 0; }
    public int fastBuy(Long playerId) { return has(playerId, FAST) ? FAST_BUY : 0; }
    public int chaosFree(Long playerId) { return has(playerId, CHAOS) ? CHAOS_FREE : 0; }
    public int chaosBuy(Long playerId) { return has(playerId, CHAOS) ? CHAOS_BUY : 0; }
    public int chessDice(Long playerId) { return has(playerId, CHESS) ? CHESS_DICE : 0; }
    public int chessBuy(Long playerId) { return has(playerId, CHESS) ? CHESS_BUY : 0; }
    public boolean riskPurple(Long playerId) { return has(playerId, RISK_PURPLE); }
    public boolean riskOrange(Long playerId) { return has(playerId, RISK_ORANGE); }

    /** Nhóm nhiệm vụ Lịch Luyện được bảo đảm ở lượt làm mới trả phí thứ {@code nth} trong ngày, 0 nếu không có. */
    public int guaranteedRiskType(Long playerId, int nth) {
        if (nth == PURPLE_NTH && riskPurple(playerId)) return PURPLE_ROLL;
        return nth == ORANGE_NTH && riskOrange(playerId) ? ORANGE_ROLL : 0;
    }
}
