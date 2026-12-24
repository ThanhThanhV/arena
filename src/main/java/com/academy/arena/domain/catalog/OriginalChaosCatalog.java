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

/** Thế Giới Hỗn Loạn (TAB_ChaosType / TAB_ChaosLevel / TAB_ChaosReward), xuất bằng {@code hvbv_chaos_export.py}. */
@Component
public class OriginalChaosCatalog {

    private static final String RESOURCE = "static/classic/data/original-chaos.json";

    public record ShowSkill(long id, long icon, int level, String name, String desc) { }

    /** days: 1 = thứ Hai … 7 = Chủ nhật. boostRace: hệ của phe người chơi được cộng công. */
    public record World(int race, String name, String describe, int boostRace, double boostPct, long heroId, String heroName,
                        List<Integer> days, List<ShowSkill> skills) { }

    public record Level(int id, int race, int level, String name, List<MonsterSpawn> monsters, int fightGround,
                        int firstDrop, int sweepDrop, long power) { }

    public record RankReward(int from, int to, int dropId) { }

    private final TreeMap<Integer, World> worlds = new TreeMap<>();
    private final Map<Integer, List<Level>> levels = new HashMap<>();
    private final List<RankReward> rankRewards = new ArrayList<>();
    private final Map<Long, Monster> monsters = new HashMap<>();
    private final Map<Long, OriginalHeroSkillLevel> skills = new HashMap<>();
    private final List<Integer> buyPrice = new ArrayList<>();
    private final int freeCount;
    private final int buyCount;

    public OriginalChaosCatalog(ObjectMapper mapper) {
        try (var in = new ClassPathResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            for (JsonNode n : root.path("worlds")) {
                List<ShowSkill> show = new ArrayList<>();
                for (JsonNode s : n.path("skills")) {
                    show.add(new ShowSkill(s.path("id").asLong(), s.path("icon").asLong(), s.path("level").asInt(),
                            s.path("name").asText(), s.path("desc").asText()));
                }
                worlds.put(n.path("race").asInt(), new World(n.path("race").asInt(), n.path("name").asText(), n.path("describe").asText(),
                        n.path("boostRace").asInt(), n.path("boostPct").asDouble(), n.path("heroId").asLong(), n.path("heroName").asText(),
                        ints(n.path("days")), List.copyOf(show)));
            }
            for (JsonNode n : root.path("levels")) {
                List<MonsterSpawn> spawns = new ArrayList<>();
                for (JsonNode m : n.path("monsters")) spawns.add(new MonsterSpawn(m.get(0).asInt(), m.get(1).asInt()));
                levels.computeIfAbsent(n.path("race").asInt(), k -> new ArrayList<>()).add(new Level(n.path("id").asInt(),
                        n.path("race").asInt(), n.path("level").asInt(), n.path("name").asText(), List.copyOf(spawns),
                        n.path("fightGround").asInt(), n.path("firstDrop").asInt(), n.path("sweepDrop").asInt(), n.path("power").asLong()));
            }
            for (JsonNode n : root.path("rankRewards")) {
                rankRewards.add(new RankReward(n.path("from").asInt(), n.path("to").asInt(), n.path("dropId").asInt()));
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

    private static List<Integer> ints(JsonNode n) {
        List<Integer> out = new ArrayList<>();
        n.forEach(x -> out.add(x.asInt()));
        return List.copyOf(out);
    }

    public World world(int race) { return worlds.get(race); }
    public List<World> worlds() { return List.copyOf(worlds.values()); }
    public List<Level> levels(int race) { return levels.getOrDefault(race, List.of()); }
    public Level level(int race, int level) {
        return levels(race).stream().filter(l -> l.level() == level).findFirst().orElse(null);
    }
    public List<RankReward> rankRewards() { return rankRewards; }
    public RankReward rewardOfRank(int rank) {
        return rankRewards.stream().filter(r -> rank >= r.from() && rank <= r.to()).findFirst().orElse(null);
    }
    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }
    public int freeCount() { return freeCount; }
    public int buyCount() { return buyCount; }
    /** Giá lượt mua thứ bought + 1 trong ngày. */
    public long buyPrice(int bought) { return buyPrice.get(Math.min(bought, buyPrice.size() - 1)); }
}
