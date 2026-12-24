package com.heroidle.battle;

import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.HeroDef;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.TreeMap;

/** Công cụ cân bằng: cho các đội ngẫu nhiên đánh nhau. Tham số: số trận, seed. */
public final class Simulation {
    /** Thêm tướng vào mô phỏng thì thêm id ở đây. */
    private static final List<String> IDS = List.of("lighthouse_keeper", "bell_guard", "spark_runner", "ember_smith", "moss_healer", "night_tailor");
    private static final int LEVEL = 10;

    private Simulation() { }

    static List<HeroDef> heroes(BattleData data) { return IDS.stream().map(id -> data.hero(BattleData.resource("/battle/heroes/" + id + ".json"))).toList(); }

    /** 5 tướng, được trùng, đặt vào 5 ô ngẫu nhiên. */
    static List<BattleSlot> team(List<HeroDef> heroes, Random r) {
        List<Integer> cells = new ArrayList<>(List.of(0, 1, 2, 3, 4, 5, 6, 7, 8));
        Collections.shuffle(cells, r);
        List<BattleSlot> t = new ArrayList<>();
        for (int i = 0; i < Rules.TEAM_SIZE; i++) t.add(new BattleSlot(heroes.get(r.nextInt(heroes.size())), cells.get(i), LEVEL));
        return t;
    }

    public static void main(String[] args) {
        int n = args.length > 0 ? Integer.parseInt(args[0]) : 10000;
        Random r = new Random(args.length > 1 ? Long.parseLong(args[1]) : 2026);
        BattleData data = BattleData.standard();
        BattleSimulator sim = new BattleSimulator(data);
        List<HeroDef> heroes = heroes(data);
        Map<String, int[]> record = new TreeMap<>();
        Map<String, Long> counters = new TreeMap<>();
        int[] rounds = new int[Rules.MAX_ROUNDS + 1];
        int wins = 0, timeouts = 0;
        long events = 0, start = System.nanoTime();
        for (int i = 0; i < n; i++) {
            List<BattleSlot> a = team(heroes, r), d = team(heroes, r);
            BattleReport p = sim.simulate(a, d, r.nextLong());
            events += p.events().size();
            rounds[p.rounds()]++;
            if (p.attackerWins()) wins++;
            p.counters().forEach((k, v) -> counters.merge(k, (long) v, Long::sum));
            boolean timeout = !p.attackerWins() && p.finalHp().entrySet().stream().anyMatch(e -> e.getKey().startsWith("A") && e.getValue() > 0);
            if (timeout) { timeouts++; continue; }
            tally(record, a, p.attackerWins());
            tally(record, d, !p.attackerWins());
        }
        System.out.printf("%d trận, %.3f ms/trận, %d sự kiện/trận%n", n, (System.nanoTime() - start) / 1e6 / n, events / n);
        System.out.printf("Bên tấn công thắng %.1f%%, hết giờ %.1f%%%nSố hiệp:", 100.0 * wins / n, 100.0 * timeouts / n);
        for (int i = 1; i < rounds.length; i++) if (rounds[i] > 0) System.out.printf(" %d=%.0f%%", i, 100.0 * rounds[i] / n);
        System.out.println("\nTỷ lệ thắng theo tướng, bỏ trận hết giờ:");
        record.forEach((k, w) -> System.out.printf("  %-20s %.1f%%%n", k, 100.0 * w[0] / w[1]));
        System.out.println("Trung bình mỗi trận:");
        counters.forEach((k, v) -> System.out.printf("  %-20s %.2f%n", k, (double) v / n));
    }

    private static void tally(Map<String, int[]> record, List<BattleSlot> team, boolean won) {
        for (BattleSlot s : team) {
            int[] w = record.computeIfAbsent(s.hero().id(), k -> new int[2]);
            if (won) w[0]++;
            w[1]++;
        }
    }
}
