package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Mê Cung Bàn Cờ (TAB_ChessFloor / ChessEvent / ChessGoback / ChessRank). */
@Component
public class OriginalChessCatalog {

    public static final int CHEST = 2;
    public static final int PIECE = 3;
    public static final int EXCLUSIVE = 666;
    public static final int LAST_CELL = 17;

    /** cells: 17 mã sự kiện. */
    public record Floor(List<MonsterSpawn> monsters, List<Integer> cells, int dropId) { }

    /** items chỉ có ở rương; attr / value chỉ có ở quân cờ (attr như {@link OriginalMazeCatalog.Buff}). */
    public record Event(int id, int type, int pic, List<int[]> items, int attr, double value, String name) { }

    public record RankReward(int from, int to, int dropId) { }

    private final List<Floor> floors = new ArrayList<>();
    private final Map<Integer, Event> events = new HashMap<>();
    private final List<RankReward> ranks = new ArrayList<>();
    private final List<int[]> back = new ArrayList<>();
    private final List<int[]> vipBuys = new ArrayList<>();
    private final OriginalMonsterBook book;
    private final JsonNode root;

    public OriginalChessCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-chess.json");
        book = new OriginalMonsterBook(root);
        for (JsonNode n : root.path("floors")) {
            floors.add(new Floor(OriginalMonsterBook.spawns(n.path("monsters")), OriginalMonsterBook.ints(n.path("cells")), n.path("drop").asInt()));
        }
        root.path("events").fields().forEachRemaining(e -> {
            JsonNode n = e.getValue();
            List<int[]> items = new ArrayList<>();
            n.path("items").forEach(i -> items.add(new int[]{i.get(0).asInt(), i.get(1).asInt()}));
            int id = Integer.parseInt(e.getKey());
            events.put(id, new Event(id, n.path("type").asInt(), n.path("pic").asInt(), List.copyOf(items), n.path("attr").asInt(), n.path("value").asDouble(), n.path("name").asText()));
        });
        for (JsonNode n : root.path("ranks")) ranks.add(new RankReward(n.path("from").asInt(), n.path("to").asInt(), n.path("dropId").asInt()));
        for (JsonNode n : root.path("back")) back.add(new int[]{n.get(0).asInt(), n.get(1).asInt(), n.get(2).asInt()});
        for (JsonNode n : root.path("vipBuys")) vipBuys.add(new int[]{n.get(0).asInt(), n.get(1).asInt()});
    }

    public OriginalMonsterBook book() { return book; }
    public int maxFloor() { return floors.size(); }
    public Floor floor(int floor) { return floors.get(floor - 1); }
    public Event event(int floor, int cell) { return events.get(floor(floor).cells().get(cell - 1)); }
    public List<RankReward> ranks() { return ranks; }
    public RankReward rewardOfRank(int rank) { return ranks.stream().filter(r -> rank >= r.from() && rank <= r.to()).findFirst().orElse(null); }
    /** Tầng bắt đầu tuần sau (TAB_ChessGoback). */
    public int floorAfterWeek(int floor) {
        return Math.max(1, floor - back.stream().filter(b -> floor >= b[0] && floor <= b[1]).mapToInt(b -> b[2]).findFirst().orElse(0));
    }
    /** TAB_Vip loại 60005: tổng các dòng đã đạt. */
    public int dailyBuys(int vipLevel) { return vipBuys.stream().filter(v -> vipLevel >= v[0]).mapToInt(v -> v[1]).sum(); }
    public int openLevel() { return value("openLevel"); }
    /** Dạng thứ × 100 + giờ. */
    public int openAt() { return value("openAt"); }
    public int closeAt() { return value("closeAt"); }
    public int diceMax() { return value("diceMax"); }
    public int diceStart() { return value("diceStart"); }
    public int autoFloor() { return value("autoFloor"); }
    public int redDice() { return value("redDice"); }
    public int dicePrice() { return value("dicePrice"); }
    private int value(String field) { return root.path(field).asInt(); }
}
