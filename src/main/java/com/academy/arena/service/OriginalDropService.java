package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalDropCatalog;
import com.academy.arena.domain.catalog.OriginalDropCatalog.DropRow;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Tung TAB_Drop gốc. Quy ước đọc bảng (client gốc chỉ hiển thị, server gốc không có trong APK):
 * <ul>
 *   <li>Các dòng cùng DropID được chia theo DropGroupID; mỗi nhóm tung độc lập.</li>
 *   <li>DropType 2 — mỗi dòng rơi độc lập với xác suất Weight/10000 (10000 = chắc chắn).</li>
 *   <li>DropType 1 — chọn đúng một dòng trong nhóm theo trọng số Weight.</li>
 *   <li>Số lượng ngẫu nhiên đều trong [MinDropNum, MaxDropNum].</li>
 * </ul>
 * Cách đọc này khớp dữ liệu: nhóm DropType 1 luôn có tổng trọng số tuỳ ý (vd 19200), còn nhóm DropType 2
 * dùng thang 10000 (vd 8333 = 83,33%).
 */
@Service
public class OriginalDropService {

    public static final int CERTAIN_WEIGHT = 10_000;

    public record ItemStack(int itemId, long count) { }

    private final OriginalDropCatalog drops;

    public OriginalDropService(OriginalDropCatalog drops) {
        this.drops = drops;
    }

    public boolean exists(int dropId) {
        return drops.contains(dropId);
    }

    /** Tung một lần DropID. */
    public List<ItemStack> roll(int dropId, Random rng) {
        return roll(dropId, 1, rng);
    }

    /** Tung {@code times} lần rồi gộp theo vật phẩm. */
    public List<ItemStack> roll(int dropId, int times, Random rng) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        if (dropId <= 0 || times <= 0) return List.of();
        Map<Integer, List<DropRow>> groups = groups(dropId);
        for (int t = 0; t < times; t++) {
            for (List<DropRow> group : groups.values()) {
                rollGroup(group, rng, acc);
            }
        }
        return toList(acc);
    }

    /**
     * Phần thu "mỗi phút" của TAB_Level.HangUpReward nhân {@code minutes} — các dòng chắc chắn (Weight ≥ 10000,
     * Min = Max) được nhân thẳng, phần còn lại tung từng phút.
     */
    public List<ItemStack> rollPerMinute(int dropId, long minutes, Random rng) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        if (dropId <= 0 || minutes <= 0) return List.of();
        for (List<DropRow> group : groups(dropId).values()) {
            boolean certain = group.stream().allMatch(r -> r.dropType() == 2 && r.weight() >= CERTAIN_WEIGHT && r.min() == r.max());
            if (certain) {
                for (DropRow r : group) acc.merge(r.itemId(), r.min() * minutes, Long::sum);
            } else {
                for (long m = 0; m < minutes; m++) rollGroup(group, rng, acc);
            }
        }
        return toList(acc);
    }

    /** Danh sách xem trước (không ngẫu nhiên): mọi vật phẩm có thể rơi với số lượng tối đa. */
    public List<ItemStack> preview(int dropId) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        for (DropRow r : drops.get(dropId)) acc.merge(r.itemId(), r.max(), Math::max);
        return toList(acc);
    }

    /** Lượng mỗi phút của các dòng chắc chắn (dùng hiển thị "x/m" như UIHookReward gốc). */
    public Map<Integer, Long> perMinuteRates(int dropId) {
        Map<Integer, Long> out = new LinkedHashMap<>();
        for (DropRow r : drops.get(dropId)) {
            if (r.dropType() == 2 && r.weight() >= CERTAIN_WEIGHT) out.merge(r.itemId(), r.min(), Long::sum);
        }
        return out;
    }

    private Map<Integer, List<DropRow>> groups(int dropId) {
        Map<Integer, List<DropRow>> groups = new LinkedHashMap<>();
        for (DropRow r : drops.get(dropId)) groups.computeIfAbsent(r.groupId(), k -> new ArrayList<>()).add(r);
        return groups;
    }

    private static void rollGroup(List<DropRow> group, Random rng, Map<Integer, Long> acc) {
        if (group.isEmpty()) return;
        if (group.get(0).dropType() == 1) {
            long total = 0;
            for (DropRow r : group) total += Math.max(0, r.weight());
            if (total <= 0) return;
            long pick = (long) (rng.nextDouble() * total);
            long run = 0;
            for (DropRow r : group) {
                run += Math.max(0, r.weight());
                if (pick < run) {
                    acc.merge(r.itemId(), qty(r, rng), Long::sum);
                    return;
                }
            }
        } else {
            for (DropRow r : group) {
                if (r.weight() >= CERTAIN_WEIGHT || rng.nextInt(CERTAIN_WEIGHT) < r.weight()) {
                    acc.merge(r.itemId(), qty(r, rng), Long::sum);
                }
            }
        }
    }

    private static long qty(DropRow r, Random rng) {
        long lo = Math.min(r.min(), r.max());
        long hi = Math.max(r.min(), r.max());
        return hi == lo ? lo : lo + (long) (rng.nextDouble() * (hi - lo + 1));
    }

    private static List<ItemStack> toList(Map<Integer, Long> acc) {
        List<ItemStack> out = new ArrayList<>();
        acc.forEach((k, v) -> { if (v > 0) out.add(new ItemStack(k, v)); });
        return out;
    }

    public static List<ItemStack> merge(List<ItemStack> a, List<ItemStack> b) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        a.forEach(s -> acc.merge(s.itemId(), s.count(), Long::sum));
        b.forEach(s -> acc.merge(s.itemId(), s.count(), Long::sum));
        return toList(acc);
    }
}
