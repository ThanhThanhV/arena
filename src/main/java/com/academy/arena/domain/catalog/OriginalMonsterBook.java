package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.Monster;
import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;

import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Quái và kỹ năng quái đi kèm trong file dữ liệu của một chế độ (khối "monsters" / "skills" của hvbv_mode_lib.py). */
public final class OriginalMonsterBook {

    private final Map<Long, Monster> monsters = new HashMap<>();
    private final Map<Long, OriginalHeroSkillLevel> skills = new HashMap<>();

    public OriginalMonsterBook(JsonNode root) {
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
    }

    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }

    public long power(List<MonsterSpawn> spawns) {
        return spawns.stream().map(s -> monster(s.monsterId())).filter(java.util.Objects::nonNull).mapToLong(Monster::fightValue).sum();
    }

    public static JsonNode read(ObjectMapper mapper, String file) {
        String path = "static/classic/data/" + file;
        try (var in = new ClassPathResource(path).getInputStream()) {
            return mapper.readTree(file.endsWith(".gz") ? new java.util.zip.GZIPInputStream(in) : in);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + path, e);
        }
    }

    public static List<MonsterSpawn> spawns(JsonNode n) {
        List<MonsterSpawn> out = new ArrayList<>();
        for (JsonNode m : n) out.add(new MonsterSpawn(m.get(0).asInt(), m.get(1).asInt()));
        return List.copyOf(out);
    }

    public static List<Integer> ints(JsonNode n) {
        List<Integer> out = new ArrayList<>();
        n.forEach(x -> out.add(x.asInt()));
        return List.copyOf(out);
    }
}
