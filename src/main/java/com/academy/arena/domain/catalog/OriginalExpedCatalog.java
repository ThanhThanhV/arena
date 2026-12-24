package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.RunRelicKit.Relic;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Viễn Chinh Bụi Sao (TAB_Expedition*): 15 bản đồ ô lục giác, mỗi ô mang một sự kiện hoặc là đất trống. */
@Component
public class OriginalExpedCatalog {

    public static final int HOSPITAL = 1;
    public static final int FOUNTAIN = 2;
    public static final int BUTTON = 3;
    public static final int BARRIER = 4;
    public static final int NINJA = 5;
    public static final int DEVICE = 6;
    public static final int PORTAL = 7;
    public static final int TRAP = 8;
    public static final int MONSTER = 9;
    public static final int OBSTACLE = 10;
    public static final int CHEST = 11;
    public static final int PHONE = 12;
    /** Hạ xong thì phục binh ở các ô u_Param lộ ra. */
    public static final int MASTER = 13;
    public static final int AMBUSH = 14;
    /** Bất tử cho tới khi bản thể ở ô u_Param[1] bị hạ. */
    public static final int CLONE = 15;
    /** Hạ xong thì chướng ngại ở các ô u_Param biến mất. */
    public static final int GATEKEEPER = 16;

    public record Tileset(int first, String image, int columns, int width, int height) { }

    /** blocks[i] là id sự kiện của ô i + 1 (0 = đất trống). type: 1 quyển Anh Hùng, 2 quyển Linh Thú, 3 quyển Tarot. */
    public record Level(int id, String name, String desc, int clear, int type, int order, int bg, int banner, int story, ItemStack treasure, int w, int h, int birth,
                        List<Tileset> tilesets, List<Integer> tiles, List<Integer> blocks, int landEffect, List<Integer> land) { }

    public record Event(int type, int sub, List<Integer> param, String name, String desc, int story) { }

    public record Enemy(String name, String title, int ground, List<MonsterSpawn> monsters, List<Integer> buffs, long shape, int foot) { }

    public record Buff(Relic relic, String text, int quality, int icon, int typeIcon, int order, int weight, List<Integer> types, List<Integer> races) { }

    public record Story(int group, String name, int drawing, String text) { }

    private static final Event NONE = new Event(0, 0, List.of(), "", "", 0);

    private final OriginalMonsterBook book;
    private final int openStage;
    private final Map<Integer, Level> levels = new TreeMap<>();
    private final Map<Integer, Event> events = new HashMap<>();
    private final Map<Integer, Enemy> enemies = new HashMap<>();
    private final Map<Integer, List<ItemStack>> treasures = new HashMap<>();
    private final Map<Integer, Buff> buffs = new HashMap<>();
    private final Map<Integer, List<Integer>> supports = new HashMap<>();
    private final List<Story> stories = new ArrayList<>();

    public OriginalExpedCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-exped.json.gz");
        book = new OriginalMonsterBook(root);
        openStage = root.path("openStage").asInt();
        root.path("levels").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            List<Tileset> sets = new ArrayList<>();
            n.path("tilesets").forEach(s -> sets.add(new Tileset(s.get(0).asInt(), s.get(1).asText(), s.get(2).asInt(), s.get(3).asInt(), s.get(4).asInt())));
            levels.put(num(e), new Level(num(e), n.path("name").asText(), n.path("desc").asText(), n.path("clear").asInt(), n.path("type").asInt(), n.path("order").asInt(), n.path("bg").asInt(),
                    n.path("banner").asInt(), n.path("story").asInt(), new ItemStack(n.path("treasure").get(0).asInt(), n.path("treasure").get(1).asLong()), n.path("w").asInt(), n.path("h").asInt(),
                    n.path("birth").asInt(), sets, OriginalMonsterBook.ints(n.path("tiles")), OriginalMonsterBook.ints(n.path("blocks")), n.path("landEffect").asInt(),
                    OriginalMonsterBook.ints(n.path("land"))));
        });
        root.path("events").fields().forEachRemaining(e -> events.put(num(e), new Event(e.getValue().path("type").asInt(), e.getValue().path("sub").asInt(),
                OriginalMonsterBook.ints(e.getValue().path("param")), e.getValue().path("name").asText(), e.getValue().path("desc").asText(), e.getValue().path("story").asInt())));
        root.path("enemies").fields().forEachRemaining(e -> enemies.put(num(e), new Enemy(e.getValue().path("name").asText(), e.getValue().path("title").asText(), e.getValue().path("ground").asInt(),
                OriginalMonsterBook.spawns(e.getValue().path("monsters")), OriginalMonsterBook.ints(e.getValue().path("buffs")), e.getValue().path("shape").asLong(), e.getValue().path("foot").asInt())));
        root.path("treasures").fields().forEachRemaining(e -> {
            List<ItemStack> items = new ArrayList<>();
            e.getValue().forEach(i -> items.add(new ItemStack(i.get(0).asInt(), i.get(1).asLong())));
            treasures.put(num(e), items);
        });
        root.path("buffs").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            buffs.put(num(e), new Buff(relic(num(e), n), n.path("text").asText(), n.path("quality").asInt(), n.path("icon").asInt(), n.path("typeIcon").asInt(), n.path("order").asInt(),
                    n.path("weight").asInt(), OriginalMonsterBook.ints(n.path("types")), OriginalMonsterBook.ints(n.path("races"))));
        });
        root.path("supports").fields().forEachRemaining(e -> supports.put(num(e), OriginalMonsterBook.ints(e.getValue())));
        root.path("stories").forEach(n -> stories.add(new Story(n.path("group").asInt(), n.path("name").asText(), n.path("drawing").asInt(), n.path("text").asText())));
    }

    /** Chiến lợi phẩm chỉ có 3 dạng: cả đội, một phái hoặc một hệ. */
    private static Relic relic(int id, JsonNode n) {
        List<double[]> stats = new ArrayList<>();
        n.path("stats").forEach(s -> stats.add(new double[]{s.get(0).asInt(), s.get(1).asDouble()}));
        int type = n.path("types").size() == 1 ? 2 : n.path("races").size() == 1 ? 1 : 0;
        int value = type == 2 ? n.path("types").get(0).asInt() : type == 1 ? n.path("races").get(0).asInt() : 0;
        return new Relic(id, n.path("name").asText(), type, value, stats, null, 0, 0);
    }

    private static int num(Map.Entry<String, ?> e) { return Integer.parseInt(e.getKey()); }

    public OriginalMonsterBook book() { return book; }

    public int openStage() { return openStage; }

    public List<Level> levels() { return List.copyOf(levels.values()); }

    public Level level(int id) {
        Level l = levels.get(id);
        if (l == null) throw new IllegalArgumentException("Không có bản đồ này.");
        return l;
    }

    /** Sự kiện của ô block (tính từ 1). */
    public Event event(Level l, int block) { return events.getOrDefault(l.blocks().get(block - 1), NONE); }

    public Enemy enemy(int id) { return enemies.get(id); }

    public List<ItemStack> treasure(int id) { return treasures.get(id); }

    public Buff buff(int id) { return buffs.get(id); }

    public List<Integer> support(int id) { return supports.get(id); }

    public List<Story> story(int group) { return stories.stream().filter(s -> s.group() == group).toList(); }
}
