package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Mê Cung Ảo Cảnh (TAB_LabyrinthMap / Mould / Monster / Buff / Problem / Treasure / Goal / Divine, tiệm 15–17). */
@Component
public class OriginalMazeCatalog {

    public static final int QUIZ = 1;
    public static final int BOX = 2;
    public static final int LOOT = 3;
    public static final int BUFF = 4;
    public static final int POTION = 5;
    public static final int POISON = 6;
    public static final int SUMMON = 7;
    public static final int KEY = 8;
    public static final int SHOP = 9;
    public static final int DIVINE = 10;
    public static final int GUARD = 11;

    /** Ô 1..25; auto: tự nhận khi ô mở. effect: uieffect gốc. */
    public record Place(int pos, int type, int param, boolean auto, int effect) { }

    public record Layer(List<Integer> moulds, List<Integer> monsters, int dropId) { }

    /** attr: 10 HP%, 11 Công%, 12 Thủ%, 13 Tốc Độ%, 109..112 cộng thẳng. */
    public record Buff(int id, int attr, double value, String name, int icon) { }

    public record Problem(String question, List<String> answers, int correct, int rightDrop, int wrongDrop) { }

    public record Goal(int need, int dropId, String name) { }

    /** reward: [% nhận lại, tỉ lệ]. */
    public record Divine(int costId, int cost, List<int[]> reward) { }

    /** Ô của 5 Thủ Vệ; số 5 chỉ hiện khi đã hạ 4 người kia. */
    public static final List<Integer> GUARD_POS = List.of(7, 9, 17, 19, 13);

    private final List<Layer> layers = new ArrayList<>();
    private final Map<Integer, Map<Integer, Place>> moulds = new HashMap<>();
    private final Map<Integer, List<Integer>> guards = new HashMap<>();
    private final Map<Integer, Buff> buffs = new HashMap<>();
    private final Map<Integer, Problem> problems = new HashMap<>();
    private final Map<Integer, Integer> boxes = new HashMap<>();
    private final List<Goal> goals = new ArrayList<>();
    private final List<Divine> divines = new ArrayList<>();
    private final Map<Integer, List<ModeGoods>> shops = new HashMap<>();
    private final OriginalMonsterBook book;
    private final JsonNode root;

    public OriginalMazeCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-maze.json");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("layers")) {
            layers.add(new Layer(OriginalMonsterBook.ints(n.path("moulds")), OriginalMonsterBook.ints(n.path("monsters")), n.path("drop").asInt()));
        }
        each("moulds", (id, n) -> {
            Map<Integer, Place> m = new HashMap<>();
            for (JsonNode p : n) m.put(p.get(0).asInt(), new Place(p.get(0).asInt(), p.get(1).asInt(), p.get(2).asInt(), p.get(3).asInt() == 1, p.get(4).asInt()));
            moulds.put(id, m);
        });
        each("guards", (id, n) -> guards.put(id, OriginalMonsterBook.ints(n)));
        each("buffs", (id, n) -> buffs.put(id, new Buff(id, n.path("attr").asInt(), n.path("value").asDouble(), n.path("name").asText(), n.path("icon").asInt())));
        each("problems", (id, n) -> {
            List<String> a = new ArrayList<>();
            n.path("a").forEach(x -> a.add(x.asText()));
            problems.put(id, new Problem(n.path("q").asText(), List.copyOf(a), n.path("correct").asInt(), n.path("right").asInt(), n.path("wrong").asInt()));
        });
        each("boxes", (id, n) -> boxes.put(id, n.path("drop").asInt()));
        each("shops", (id, n) -> shops.put(id, ModeGoods.list(n)));
        for (JsonNode n : root.path("goals")) goals.add(new Goal(n.path("need").asInt(), n.path("drop").asInt(), n.path("name").asText()));
        for (JsonNode n : root.path("divine")) {
            List<int[]> r = new ArrayList<>();
            n.path("reward").forEach(x -> r.add(new int[]{x.get(0).asInt(), x.get(1).asInt()}));
            divines.add(new Divine(n.path("cost").get(0).asInt(), n.path("cost").get(1).asInt(), List.copyOf(r)));
        }
    }

    private void each(String field, java.util.function.BiConsumer<Integer, JsonNode> body) {
        root.path(field).fields().forEachRemaining(e -> body.accept(Integer.parseInt(e.getKey()), e.getValue()));
    }

    public OriginalMonsterBook book() { return book; }
    public int maxLayer() { return layers.size(); }
    public Layer layer(int layer) { return layers.get(layer - 1); }
    public Place place(int mould, int pos) { return moulds.get(mould).get(pos); }
    /** Số thứ tự (1..5) các Thủ Vệ canh ô pos; rỗng với ô của chính Thủ Vệ. */
    public List<Integer> guardsOf(int pos) { return guards.getOrDefault(pos, List.of()); }
    public Buff buff(int id) { return buffs.get(id); }
    public Problem problem(int id) { return problems.get(id); }
    public int boxDrop(int id) { return boxes.get(id); }
    public List<Goal> goals() { return goals; }
    public List<Divine> divines() { return divines; }
    public List<ModeGoods> shop(int id) { return shops.get(id); }
    public int summonShop() { return value("summonShop"); }
    public int openLevel() { return value("openLevel"); }
    public int sweeps() { return value("sweeps"); }
    public long sweepPower() { return value("sweepPower"); }
    public long autoPower() { return value("autoPower"); }
    public double potionHeal() { return root.path("potionHeal").asDouble(); }
    public int potionUses() { return value("potionUses"); }
    public int poisonCost() { return value("poisonCost"); }
    public int poisonUses() { return value("poisonUses"); }
    public int skipLayer() { return value("skipLayer"); }
    public int stepBack() { return value("stepBack"); }
    private int value(String field) { return root.path(field).asInt(); }
}
