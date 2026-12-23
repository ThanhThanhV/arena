package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * Trận Chiến Chén Thánh (TAB_TreasureStage / TAB_TreasureLevel), Kho Báu Đế Vương (TAB_TreasureLottery*) và
 * Cửa Hàng Bảo Khí (TAB_Goods nhóm 26..37). Dữ liệu do {@code art-src/tools/hvbv_grail_export.py} xuất.
 */
@Component
public class OriginalGrailCatalog {

    private static final String RESOURCE = "static/classic/data/original-grail.json";

    /** starReward: {sao cần, DropID}. */
    public record Stage(int id, String name, int progress, int banner, int background, boolean show, List<int[]> starReward) { }

    /** waves: ải Boss có 2 đội quái, phải diệt cả hai. */
    public record Level(int id, String name, int stage, int level, boolean boss, List<List<MonsterSpawn>> waves, int fightGround,
                        int firstDrop, int resDrop, List<Integer> starTasks, long recommend, int picture) { }

    public record LotteryType(int[] item, int[] cost, int[] ret, int free) { }

    /** type 1 Thường và vật phẩm, 2 Ưu Tú, 3 Hoàn Mỹ. */
    public record Prize(int id, int itemId, int num, int group, int type, int weight, boolean valuable, int show) { }

    public record Box(int id, int num, List<int[]> reward) { }

    public record Goods(int id, int suit, int position, int itemId, int num, int drop, int showId, int priceItemId, long price,
                        int limitType, int buyLimit) { }

    private final TreeMap<Integer, Stage> stages = new TreeMap<>();
    private final Map<Integer, List<Level>> levels = new HashMap<>();
    private final Map<Integer, LotteryType> lotteryTypes = new HashMap<>();
    private final Map<Integer, Prize> prizes = new TreeMap<>();
    private final Map<Integer, List<Prize>> prizeGroups = new HashMap<>();
    private final List<Box> boxes = new ArrayList<>();
    private final List<Integer> showItems = new ArrayList<>();
    private final Map<Integer, Goods> goods = new TreeMap<>();
    private final Map<Long, Monster> monsters = new HashMap<>();
    private final Map<Long, OriginalHeroSkillLevel> skills = new HashMap<>();
    private final List<Integer> buyPrice = new ArrayList<>();
    private final int freeCount;
    private final int buyCount;
    private final int purpleMust;
    private final int orangeMust;
    private final int personalLog;
    private final int serverLog;
    private final int gemDailyLimit;

    public OriginalGrailCatalog(ObjectMapper mapper) {
        try (var in = new ClassPathResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            for (JsonNode n : root.path("stages")) {
                stages.put(n.path("id").asInt(), new Stage(n.path("id").asInt(), n.path("name").asText(), n.path("progress").asInt(),
                        n.path("banner").asInt(), n.path("background").asInt(), n.path("show").asInt() == 1, arrays(n.path("starReward"))));
            }
            for (JsonNode n : root.path("levels")) {
                List<List<MonsterSpawn>> waves = new ArrayList<>();
                for (JsonNode w : n.path("waves")) waves.add(arrays(w).stream().map(a -> new MonsterSpawn(a[0], a[1])).toList());
                levels.computeIfAbsent(n.path("stage").asInt(), k -> new ArrayList<>()).add(new Level(n.path("id").asInt(),
                        n.path("name").asText(), n.path("stage").asInt(), n.path("level").asInt(), n.path("boss").asInt() == 1,
                        List.copyOf(waves), n.path("fightGround").asInt(), n.path("firstDrop").asInt(), n.path("resDrop").asInt(),
                        ints(n.path("starTasks")), n.path("recommend").asLong(), n.path("picture").asInt()));
            }
            JsonNode lot = root.path("lottery");
            lot.path("types").fields().forEachRemaining(e -> lotteryTypes.put(Integer.parseInt(e.getKey()), new LotteryType(
                    array(e.getValue().path("item")), array(e.getValue().path("cost")), array(e.getValue().path("ret")),
                    e.getValue().path("free").asInt())));
            for (JsonNode n : lot.path("weights")) {
                Prize p = new Prize(n.path("id").asInt(), n.path("itemId").asInt(), n.path("num").asInt(), n.path("group").asInt(),
                        n.path("type").asInt(), n.path("weight").asInt(), n.path("value").asInt() == 1, n.path("show").asInt());
                prizes.put(p.id(), p);
                prizeGroups.computeIfAbsent(p.group(), k -> new ArrayList<>()).add(p);
            }
            for (JsonNode n : lot.path("boxes")) boxes.add(new Box(n.path("id").asInt(), n.path("num").asInt(), arrays(n.path("reward"))));
            showItems.addAll(ints(lot.path("showItems")));
            purpleMust = lot.path("purpleMust").asInt();
            orangeMust = lot.path("orangeMust").asInt();
            personalLog = lot.path("personalLog").asInt();
            serverLog = lot.path("serverLog").asInt();
            gemDailyLimit = lot.path("gemDailyLimit").asInt();
            for (JsonNode n : root.path("shopGoods")) {
                goods.put(n.path("id").asInt(), new Goods(n.path("id").asInt(), n.path("suit").asInt(), n.path("position").asInt(),
                        n.path("itemId").asInt(), n.path("num").asInt(), n.path("drop").asInt(), n.path("showId").asInt(),
                        n.path("priceItemId").asInt(), n.path("price").asLong(), n.path("limitType").asInt(), n.path("buyLimit").asInt()));
            }
            freeCount = root.path("freeCount").asInt();
            buyCount = root.path("buyCount").asInt();
            buyPrice.addAll(ints(root.path("buyPrice")));
            root.path("monsters").fields().forEachRemaining(e -> {
                JsonNode n = e.getValue();
                Map<Integer, Long> attrs = new HashMap<>();
                n.path("attributes").fields().forEachRemaining(a -> attrs.put(Integer.parseInt(a.getKey()), a.getValue().asLong()));
                List<Long> sk = new ArrayList<>();
                n.path("skillIds").forEach(x -> sk.add(x.asLong()));
                long id = Long.parseLong(e.getKey());
                monsters.put(id, new Monster(id, n.path("name").asText(""), n.path("level").asInt(), n.path("heroType").asInt(),
                        n.path("quality").asInt(), n.path("star").asInt(), n.path("race").asInt(), n.path("normalAttackId").asLong(),
                        List.copyOf(sk), n.path("shapeId").asLong(), n.path("monsterType").asInt(), n.path("size").asInt(),
                        n.path("fightValue").asLong(), Map.copyOf(attrs)));
            });
            root.path("skills").fields().forEachRemaining(e ->
                    skills.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    private static int[] array(JsonNode n) {
        int[] out = new int[n.size()];
        for (int i = 0; i < out.length; i++) out[i] = n.get(i).asInt();
        return out;
    }

    private static List<int[]> arrays(JsonNode n) {
        List<int[]> out = new ArrayList<>();
        n.forEach(x -> out.add(array(x)));
        return List.copyOf(out);
    }

    private static List<Integer> ints(JsonNode n) {
        List<Integer> out = new ArrayList<>();
        n.forEach(x -> out.add(x.asInt()));
        return List.copyOf(out);
    }

    public Stage stage(int id) { return stages.get(id); }
    public List<Stage> allStages() { return List.copyOf(stages.values()); }
    public List<Level> levels(int stage) { return levels.getOrDefault(stage, List.of()); }
    public Level level(int stage, int level) {
        return levels(stage).stream().filter(l -> l.level() == level).findFirst().orElse(null);
    }
    public LotteryType lotteryType(int count) { return lotteryTypes.get(count); }
    public Prize prize(int id) { return prizes.get(id); }
    public List<Prize> prizeGroup(int group) { return prizeGroups.getOrDefault(group, List.of()); }
    public List<Box> boxes() { return boxes; }
    public List<Integer> showItems() { return showItems; }
    public Goods goods(int id) { return goods.get(id); }
    public List<Goods> goodsOfSuit(int suit) { return goods.values().stream().filter(g -> g.suit() == suit).toList(); }
    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }
    public int freeCount() { return freeCount; }
    public int buyCount() { return buyCount; }
    public long buyPrice(int bought) { return buyPrice.get(Math.min(bought, buyPrice.size() - 1)); }
    public int purpleMust() { return purpleMust; }
    public int orangeMust() { return orangeMust; }
    public int personalLog() { return personalLog; }
    public int serverLog() { return serverLog; }
    public int gemDailyLimit() { return gemDailyLimit; }
}
