package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * PvE gốc: Tháp Vô Tận (TAB_ClimbTower Type 1, 1.500 tầng) + Phó bản ngày (TAB_Instance, 6 loại × 9 độ khó),
 * quái TAB_Monster/kỹ năng TAB_Skill tương ứng, lượt VIP0 (TAB_Vip 10021/10022/10031/10032) và giá TAB_PurchaseTimes.
 */
@Component
public class OriginalPveCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-pve.json";

    public record TowerFloor(int floor, String name, int fightGround, int firstDrop, int resDrop,
                             long fightValueRecommend, List<MonsterSpawn> monsters) { }

    public record Instance(int id, String name, int type, String typeName, int difficulty, int difficultyIcon,
                           long fightValueRecommend, int resDrop, int fightGround, List<MonsterSpawn> monsters) { }

    public record Vip0(int towerFreeSweep, int towerBuySweep, int instanceFree, int instanceBuy) { }

    /** TAB_PurgatoryTower — tầng Cung Hades (master = tầng "đại sư" IsMaster). */
    public record PurgatoryLayer(int layer, String name, boolean master, int fightGround, int firstDrop, int resDrop,
                                 List<Integer> starTasks, long recommend, List<MonsterSpawn> monsters) { }

    /** TAB_PurgatoryTask — điều kiện sao; heroNumber = [[loại(1 hệ/2 nghề), giá trị, số lượng, so sánh(1 ≥ / 2 ≤)]]. */
    public record PurgatoryTask(int id, int type, int progress, String description, List<int[]> heroNumber) { }

    /** TAB_PurgatoryPrice — thưởng theo tổng sao (Type 1 thường / Type 2 Vương Giả). */
    public record PurgatoryStarReward(int id, int type, int dropId, int star, int index) { }

    public record PurgatoryConfig(int openTowerFloor, int masterStars, int freeSweep, int buySweep) { }

    private final TreeMap<Integer, PurgatoryLayer> purLayers = new TreeMap<>();
    private final Map<Integer, PurgatoryTask> purTasks = new HashMap<>();
    private final List<PurgatoryStarReward> purRewards = new ArrayList<>();
    private PurgatoryConfig purConfig;

    private final TreeMap<Integer, TowerFloor> tower = new TreeMap<>();
    private final Map<Integer, List<Instance>> instances = new TreeMap<>();
    private final Map<Long, Monster> monsters = new HashMap<>();
    private final Map<Long, OriginalHeroSkillLevel> skills = new HashMap<>();
    private final Vip0 vip0;
    private final List<Integer> towerSweepPrice = new ArrayList<>();
    private final Map<Integer, List<Integer>> instancePrice = new HashMap<>();

    public OriginalPveCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1) throw new IllegalStateException("original-pve.json không hợp lệ");
            for (JsonNode n : root.path("tower")) {
                tower.put(n.path("floor").asInt(), new TowerFloor(n.path("floor").asInt(), n.path("name").asText(""),
                        n.path("fightGround").asInt(), n.path("firstDrop").asInt(), n.path("resDrop").asInt(),
                        n.path("fightValueRecommend").asLong(), spawns(n.path("monsters"))));
            }
            for (JsonNode n : root.path("instances")) {
                Instance i = new Instance(n.path("id").asInt(), n.path("name").asText(""), n.path("type").asInt(),
                        n.path("typeName").asText(""), n.path("difficulty").asInt(), n.path("difficultyIcon").asInt(),
                        n.path("fightValueRecommend").asLong(), n.path("resDrop").asInt(), n.path("fightGround").asInt(),
                        spawns(n.path("monsters")));
                instances.computeIfAbsent(i.type(), k -> new ArrayList<>()).add(i);
            }
            instances.values().forEach(l -> l.sort(Comparator.comparingInt(Instance::difficulty)));
            root.path("monsters").fields().forEachRemaining(e -> {
                JsonNode n = e.getValue();
                Map<Integer, Long> attrs = new HashMap<>();
                n.path("attributes").fields().forEachRemaining(a -> attrs.put(Integer.parseInt(a.getKey()), a.getValue().asLong()));
                List<Long> sk = new ArrayList<>();
                n.path("skillIds").forEach(x -> sk.add(x.asLong()));
                long id = Long.parseLong(e.getKey());
                monsters.put(id, new Monster(id, n.path("name").asText(""), n.path("level").asInt(),
                        n.path("heroType").asInt(), n.path("quality").asInt(), n.path("star").asInt(),
                        n.path("race").asInt(), n.path("normalAttackId").asLong(), List.copyOf(sk),
                        n.path("shapeId").asLong(), n.path("monsterType").asInt(), n.path("size").asInt(),
                        n.path("fightValue").asLong(), Map.copyOf(attrs)));
            });
            root.path("skills").fields().forEachRemaining(e ->
                    skills.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));
            JsonNode v = root.path("vip0");
            vip0 = new Vip0(v.path("towerFreeSweep").asInt(), v.path("towerBuySweep").asInt(),
                    v.path("instanceFree").asInt(), v.path("instanceBuy").asInt());
            root.path("towerSweepPrice").forEach(x -> towerSweepPrice.add(x.asInt()));
            root.path("instancePrice").fields().forEachRemaining(e -> {
                List<Integer> l = new ArrayList<>();
                e.getValue().forEach(x -> l.add(x.asInt()));
                instancePrice.put(Integer.parseInt(e.getKey()), l);
            });
            JsonNode pur = root.path("purgatory");
            for (JsonNode n : pur.path("layers")) {
                int layer = n.path("layer").asInt();
                if (n.path("id").asInt() != layer || layer > 10_000) continue; // bỏ dòng đặc biệt (vd 900101 Thí Luyện Kaiba)
                List<Integer> st = new ArrayList<>();
                n.path("starTasks").forEach(x -> st.add(x.asInt()));
                purLayers.put(layer, new PurgatoryLayer(layer, n.path("name").asText(""), n.path("master").asInt() == 1,
                        n.path("fightGround").asInt(), n.path("firstDrop").asInt(), n.path("resDrop").asInt(),
                        List.copyOf(st), n.path("recommend").asLong(), spawns(n.path("monsters"))));
            }
            for (JsonNode n : pur.path("tasks")) {
                List<int[]> hn = new ArrayList<>();
                for (JsonNode h : n.path("heroNumber")) {
                    if (h.isArray() && h.size() >= 4) hn.add(new int[]{h.get(0).asInt(), h.get(1).asInt(), h.get(2).asInt(), h.get(3).asInt()});
                }
                purTasks.put(n.path("id").asInt(), new PurgatoryTask(n.path("id").asInt(), n.path("type").asInt(),
                        n.path("progress").asInt(), n.path("description").asText(""), List.copyOf(hn)));
            }
            for (JsonNode n : pur.path("starRewards")) {
                purRewards.add(new PurgatoryStarReward(n.path("id").asInt(), n.path("type").asInt(), n.path("dropId").asInt(),
                        n.path("star").asInt(), n.path("index").asInt()));
            }
            purRewards.sort(Comparator.comparingInt(PurgatoryStarReward::type).thenComparingInt(PurgatoryStarReward::index));
            purConfig = new PurgatoryConfig(pur.path("openTowerFloor").asInt(400), pur.path("masterStars").asInt(375),
                    pur.path("freeSweep").asInt(2), pur.path("buySweep").asInt(3));
            if (tower.isEmpty() || instances.isEmpty()) throw new IllegalStateException("original-pve.json thiếu tháp/phó bản");
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    private static List<MonsterSpawn> spawns(JsonNode arr) {
        List<MonsterSpawn> out = new ArrayList<>();
        arr.forEach(m -> out.add(new MonsterSpawn(m.get(0).asLong(), m.get(1).asInt())));
        return List.copyOf(out);
    }

    public TowerFloor floor(int floor) { return tower.get(floor); }
    public int maxFloor() { return tower.lastKey(); }
    public List<Instance> instances(int type) { return instances.getOrDefault(type, List.of()); }
    public List<Integer> instanceTypes() { return List.copyOf(instances.keySet()); }
    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }
    public Vip0 vip0() { return vip0; }
    public List<Integer> towerSweepPrice() { return towerSweepPrice; }
    public List<Integer> instancePrice(int type) { return instancePrice.getOrDefault(type, List.of()); }
    public PurgatoryLayer purgatoryLayer(int layer) { return purLayers.get(layer); }
    public int purgatoryMaxLayer() { return purLayers.isEmpty() ? 0 : purLayers.lastKey(); }
    public PurgatoryTask purgatoryTask(int id) { return purTasks.get(id); }
    public List<PurgatoryStarReward> purgatoryRewards(int type) {
        return purRewards.stream().filter(r -> r.type() == type).toList();
    }
    public PurgatoryConfig purgatoryConfig() { return purConfig; }
}
