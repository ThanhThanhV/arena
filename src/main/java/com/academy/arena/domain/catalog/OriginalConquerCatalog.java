package com.academy.arena.domain.catalog;

import com.academy.arena.service.RunRelicKit.Relic;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Xâm Lược Xeno (TAB_ConquerMap / Point / Register / Challenger / Employ / Cave / Skill / Reward, TAB_Goods nhóm 13). */
@Component
public class OriginalConquerCatalog {

    public static final int EMPTY = 0;
    public static final int RIVAL = 1;
    public static final int HIRE = 2;
    public static final int FOUNTAIN = 3;
    public static final int REVIVE = 4;
    public static final int CHIP = 5;
    public static final int SHOP = 6;
    public static final int CAVE = 7;

    /** Chip Khuếch Đại. nature: u_TargetType gốc để vẽ biểu tượng. */
    public record Chip(int id, String name, String desc, int quality, int weight, int pic, List<Integer> nature, Relic relic) { }

    /** Ô bản đồ theo TAB_ConquerRegister; power: % lực chiến phe ta; hire: thứ hạng tướng; level: cấp cộng thêm của Thủ Lĩnh. */
    public record CellDef(int id, int type, int icon, double power, int dropId, int chipKind, List<Integer> pool, List<Integer> hire, int level) { }

    /** floor = độ khó × 100 + tầng. */
    public record Floor(int floor, String show, int dropId, List<List<Integer>> cells) { }

    public record Point(int row, List<Integer> next) { }

    public record Sweep(int dropId, int cost) { }

    private final Map<Integer, Chip> chips = new HashMap<>();
    private final Map<Integer, CellDef> cells = new HashMap<>();
    private final Map<Integer, Floor> floors = new HashMap<>();
    private final List<Point> points = new ArrayList<>();
    private final List<Sweep> sweeps = new ArrayList<>();
    private final List<ModeGoods> goods;
    private final Map<Integer, int[]> bosses = new HashMap<>();
    private final OriginalMonsterBook book;
    private final String bossName;
    private final double fountain;
    private final double revive;
    private final int sweepVip;
    private final int openLevel;

    public OriginalConquerCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-conquer.json");
        book = new OriginalMonsterBook(root);
        root.path("chips").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            int id = Integer.parseInt(e.getKey());
            chips.put(id, new Chip(id, n.path("name").asText(), n.path("desc").asText(), n.path("quality").asInt(), n.path("weight").asInt(),
                    n.path("pic").asInt(), OriginalMonsterBook.ints(n.path("nature")), Relic.of(id, n)));
        });
        List<List<Integer>> pools = new ArrayList<>();
        root.path("pools").forEach(p -> pools.add(OriginalMonsterBook.ints(p)));
        root.path("cells").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            int id = Integer.parseInt(e.getKey());
            cells.put(id, new CellDef(id, n.path("type").asInt(), n.path("icon").asInt(), n.path("power").asInt() / 10_000.0, n.path("drop").asInt(),
                    n.path("chipKind").asInt(), n.has("pool") ? pools.get(n.path("pool").asInt()) : List.of(),
                    OriginalMonsterBook.ints(n.path("hire")), n.path("level").asInt()));
        });
        for (JsonNode n : root.path("floors")) {
            List<List<Integer>> c = new ArrayList<>();
            n.path("cells").forEach(x -> c.add(OriginalMonsterBook.ints(x)));
            floors.put(n.path("floor").asInt(), new Floor(n.path("floor").asInt(), n.path("show").asText(), n.path("drop").asInt(), List.copyOf(c)));
        }
        for (JsonNode n : root.path("points")) points.add(new Point(n.path("row").asInt(), OriginalMonsterBook.ints(n.path("next"))));
        for (JsonNode n : root.path("sweep")) sweeps.add(new Sweep(n.path("drop").asInt(), n.path("cost").asInt()));
        goods = ModeGoods.list(root.path("goods"));
        root.path("bosses").fields().forEachRemaining(e -> bosses.put(Integer.parseInt(e.getKey()), new int[]{e.getValue().get(0).asInt(), e.getValue().get(1).asInt()}));
        bossName = root.path("bossName").asText();
        fountain = root.path("fountain").asDouble();
        revive = root.path("revive").asDouble();
        sweepVip = root.path("sweepVip").asInt();
        openLevel = root.path("openLevel").asInt();
    }

    public Chip chip(int id) { return chips.get(id); }
    public CellDef cell(int id) { return cells.get(id); }
    public Floor floor(int floor) { return floors.get(floor); }
    /** Ô 1..19. */
    public Point point(int cell) { return points.get(cell - 1); }
    public int cellCount() { return points.size(); }
    public Sweep sweep(int difficulty) { return sweeps.get(difficulty - 1); }
    public int maxDifficulty() { return sweeps.size(); }
    public List<ModeGoods> goods() { return goods; }
    /** [id quái, ô 1..9] theo cấp 1..500. */
    public int[] boss(int level) { return bosses.get(Math.max(1, Math.min(bosses.size(), level))); }
    public String bossName() { return bossName; }
    public OriginalMonsterBook book() { return book; }
    public double fountain() { return fountain; }
    public double revive() { return revive; }
    public int sweepVip() { return sweepVip; }
    public int openLevel() { return openLevel; }
}
