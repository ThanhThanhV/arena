package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.service.RunRelicKit.Relic;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Suton Oshan (TAB_StoneOcean*): 26 độ khó, mỗi độ khó 10 tầng, mỗi tầng 3 đường × 4 ải và 1 Boss. */
@Component
public class OriginalOceanCatalog {

    public record Cell(String name, List<MonsterSpawn> monsters, int dropId, int limitId) { }

    /** types: nhóm buff được chọn (mỗi nhóm 1 buff), max: số buff tối đa; starDrops[i] là thưởng của sao i + 1. */
    public record Boss(String name, List<MonsterSpawn> monsters, int dropId, int max, List<Integer> types, List<Integer> starDrops, int supportId) { }

    /** skills: id kỹ năng của 1, 2, 3, 4 sao. */
    public record Buff(int type, String group, String desc, List<Integer> skills) { }

    public record BuffSkill(Relic relic, int icon, int quality, String text) { }

    /** rules: [1 theo hệ | 2 theo phái, giá trị, số lượng, 1 ít nhất | 2 nhiều nhất]. */
    public record Limit(List<Integer> races, List<int[]> rules, String text) { }

    public record Support(int heroId, int level, int stars, int breakthrough) { }

    public record Story(String name, String text, int drawing) { }

    private final Map<Integer, Cell> cells = new HashMap<>();
    private final Map<Integer, Boss> bosses = new HashMap<>();
    private final List<Buff> buffs = new ArrayList<>();
    private final Map<Integer, BuffSkill> skills = new HashMap<>();
    private final Map<Integer, Limit> limits = new HashMap<>();
    private final Map<Integer, Support> supports = new HashMap<>();
    private final List<Story> story = new ArrayList<>();
    private final List<Integer> power;
    private final OriginalMonsterBook book;
    private final JsonNode root;

    public OriginalOceanCatalog(ObjectMapper mapper) {
        root = OriginalMonsterBook.read(mapper, "original-ocean.json.gz");
        book = new OriginalMonsterBook(root);
        power = OriginalMonsterBook.ints(root.path("power"));
        root.path("cells").fields().forEachRemaining(d -> d.getValue().fields().forEachRemaining(m -> m.getValue().fields().forEachRemaining(c -> {
            JsonNode n = c.getValue();
            cells.put(key(num(d), num(m), num(c)), new Cell(n.path("name").asText(), OriginalMonsterBook.spawns(n.path("monsters")), n.path("drop").asInt(), n.path("limit").asInt()));
        })));
        root.path("bosses").fields().forEachRemaining(d -> d.getValue().fields().forEachRemaining(m -> {
            JsonNode n = m.getValue();
            List<Integer> stars = new ArrayList<>();
            n.path("stars").forEach(s -> stars.add(s.get(1).asInt()));
            bosses.put(key(num(d), num(m), 0), new Boss(n.path("name").asText(), OriginalMonsterBook.spawns(n.path("monsters")), n.path("drop").asInt(), n.path("max").asInt(),
                    OriginalMonsterBook.ints(n.path("types")), stars, n.path("support").asInt()));
        }));
        for (JsonNode n : root.path("buffs")) buffs.add(new Buff(n.path("type").asInt(), n.path("group").asText(), n.path("desc").asText(), OriginalMonsterBook.ints(n.path("skills"))));
        root.path("skillsOfBuff").fields().forEachRemaining(e -> skills.put(num(e), new BuffSkill(Relic.of(num(e), e.getValue()), e.getValue().path("icon").asInt(),
                e.getValue().path("quality").asInt(), e.getValue().path("text").asText())));
        root.path("limits").fields().forEachRemaining(e -> {
            List<int[]> rules = new ArrayList<>();
            e.getValue().path("rules").forEach(r -> rules.add(new int[]{r.get(0).asInt(), r.get(1).asInt(), r.get(2).asInt(), r.get(3).asInt()}));
            limits.put(num(e), new Limit(OriginalMonsterBook.ints(e.getValue().path("races")), rules, e.getValue().path("text").asText()));
        });
        root.path("supports").fields().forEachRemaining(e -> supports.put(num(e),
                new Support(e.getValue().get(0).asInt(), e.getValue().get(1).asInt(), e.getValue().get(2).asInt(), e.getValue().get(3).asInt())));
        for (JsonNode n : root.path("story")) story.add(new Story(n.path("name").asText(), n.path("text").asText(), n.path("drawing").asInt()));
    }

    private static int num(Map.Entry<String, JsonNode> e) { return Integer.parseInt(e.getKey()); }

    /** cell = đường × 10 + ải; 0 là Boss. */
    private static int key(int difficulty, int module, int cell) { return difficulty * 10_000 + module * 100 + cell; }

    public OriginalMonsterBook book() { return book; }
    public Cell cell(int difficulty, int module, int road, int level) { return cells.get(key(difficulty, module, road * 10 + level)); }
    public Boss boss(int difficulty, int module) { return bosses.get(key(difficulty, module, 0)); }
    public int modules(int difficulty) { return (int) bosses.keySet().stream().filter(k -> k / 10_000 == difficulty).count(); }
    public List<Buff> buffs(Boss boss) { return buffs.stream().filter(b -> boss.types().contains(b.type())).toList(); }
    public BuffSkill skill(int id) { return skills.get(id); }
    public Limit limit(int id) { return limits.get(id); }
    public Support support(int id) { return supports.get(id); }
    public List<Story> story() { return story; }
    /** Độ khó theo lực chiến (TAB_StoneOceanDifficulty). */
    public int difficultyOf(long fightPower) {
        for (int i = 0; i < power.size(); i++) if (fightPower <= power.get(i)) return i + 1;
        return power.size();
    }
    public int openLevel() { return root.path("openLevel").asInt(); }
    public int daily() { return root.path("daily").asInt(); }
    public int max() { return root.path("max").asInt(); }
    /** Số ngày cuối tháng không giới hạn lượt. */
    public int freeDays() { return root.path("freeDays").asInt(); }
}
