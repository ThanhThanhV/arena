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
import java.util.zip.GZIPInputStream;

/**
 * C5 — Tháp Hệ gốc (racetower_pb): đọc 100% số liệu từ {@code original-race-tower.json.gz}
 * (xuất từ TAB_RaceTowerOpen, TAB_ClimbTower Type 2..6 = 5.000 tầng, TAB_MonsterEX = 22.150 quái, TAB_Skill).
 */
@Component
public class OriginalRaceTowerCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-race-tower.json.gz";

    public record RaceTowerSpec(
            int id,
            int raceType,        // TAB_ClimbTower.Type (2..6)
            int heroRace,        // TAB_Hero.HeroRace (1..5; Hỗn Loạn 7 cũng hợp lệ)
            int stageClearType,  // TAB_StageClear.Type (12..16)
            String name,
            int openLevel,
            int banner,
            List<Integer> openDays,
            String openDesc,
            int dailyLimit
    ) { }

    public record RaceTowerFloor(
            int raceType,
            int floor,
            int formationId,
            int fightGround,
            int firstDrop,
            long fightValueRecommend,
            List<MonsterSpawn> monsters
    ) { }

    private final List<RaceTowerSpec> towers;
    private final Map<Integer, RaceTowerSpec> towerByRace = new TreeMap<>();
    private final Map<Integer, TreeMap<Integer, RaceTowerFloor>> floorsByRace = new HashMap<>();
    private final Map<Long, Monster> monsters = new HashMap<>();
    private final Map<Long, OriginalHeroSkillLevel> skills = new HashMap<>();

    public OriginalRaceTowerCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var raw = resourceLoader.getResource(RESOURCE).getInputStream();
             var gz = new GZIPInputStream(raw)) {
            JsonNode root = mapper.readTree(gz);
            if (root.path("schemaVersion").asInt() != 1) {
                throw new IllegalStateException("original-race-tower.json.gz không hợp lệ");
            }
            List<RaceTowerSpec> list = new ArrayList<>();
            for (JsonNode n : root.path("towers")) {
                List<Integer> days = new ArrayList<>();
                n.path("openDays").forEach(x -> days.add(x.asInt()));
                RaceTowerSpec spec = new RaceTowerSpec(
                        n.path("id").asInt(),
                        n.path("race").asInt(),
                        n.path("heroRace").asInt(),
                        n.path("stageClearType").asInt(),
                        n.path("name").asText(""),
                        n.path("openLevel").asInt(140),
                        n.path("banner").asInt(1),
                        List.copyOf(days),
                        cleanRichText(n.path("openDesc").asText("")),
                        n.path("dailyLimit").asInt(15)
                );
                list.add(spec);
                towerByRace.put(spec.raceType(), spec);
            }
            list.sort(Comparator.comparingInt(RaceTowerSpec::id));
            this.towers = List.copyOf(list);

            for (JsonNode f : root.path("floors")) {
                if (!f.isArray() || f.size() < 7) continue;
                int raceType = f.get(0).asInt();
                int floor = f.get(1).asInt();
                int formationId = f.get(2).asInt();
                int fightGround = f.get(3).asInt();
                int firstDrop = f.get(4).asInt();
                long fvRec = f.get(5).asLong();
                List<MonsterSpawn> spawns = new ArrayList<>();
                for (JsonNode m : f.get(6)) {
                    if (m.isArray() && m.size() >= 2) {
                        spawns.add(new MonsterSpawn(m.get(0).asLong(), m.get(1).asInt()));
                    }
                }
                floorsByRace.computeIfAbsent(raceType, k -> new TreeMap<>())
                        .put(floor, new RaceTowerFloor(raceType, floor, formationId, fightGround, firstDrop, fvRec, List.copyOf(spawns)));
            }

            root.path("monsters").fields().forEachRemaining(e -> {
                JsonNode a = e.getValue();
                if (!a.isArray() || a.size() < 13) return;
                long id = Long.parseLong(e.getKey());
                List<Long> sk = new ArrayList<>();
                a.get(7).forEach(x -> sk.add(x.asLong()));
                Map<Integer, Long> attrs = new HashMap<>();
                for (JsonNode pair : a.get(12)) {
                    if (pair.isArray() && pair.size() >= 2) {
                        attrs.put(pair.get(0).asInt(), pair.get(1).asLong());
                    }
                }
                monsters.put(id, new Monster(
                        id,
                        a.get(0).asText(""),
                        a.get(1).asInt(),
                        a.get(2).asInt(),
                        a.get(3).asInt(),
                        a.get(4).asInt(),
                        a.get(5).asInt(),
                        a.get(6).asLong(),
                        List.copyOf(sk),
                        a.get(8).asLong(),
                        a.get(9).asInt(),
                        a.get(10).asInt(),
                        a.get(11).asLong(),
                        Map.copyOf(attrs)
                ));
            });

            root.path("skills").fields().forEachRemaining(e ->
                    skills.put(Long.parseLong(e.getKey()), OriginalHeroSkillLevel.from(e.getValue())));

            if (towers.isEmpty() || floorsByRace.isEmpty() || monsters.isEmpty()) {
                throw new IllegalStateException("original-race-tower.json.gz thiếu dữ liệu Tháp Hệ");
            }
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    private static String cleanRichText(String raw) {
        if (raw == null) return "";
        return raw.replaceAll("#C\\([^)]*\\)", "").replaceAll("\\s+", " ").trim();
    }

    public List<RaceTowerSpec> towers() { return towers; }
    public RaceTowerSpec tower(int raceType) { return towerByRace.get(raceType); }

    public RaceTowerFloor floor(int raceType, int floor) {
        TreeMap<Integer, RaceTowerFloor> map = floorsByRace.get(raceType);
        return map == null ? null : map.get(floor);
    }

    public int maxFloor(int raceType) {
        TreeMap<Integer, RaceTowerFloor> map = floorsByRace.get(raceType);
        return (map == null || map.isEmpty()) ? 0 : map.lastKey();
    }

    public Monster monster(long id) { return monsters.get(id); }
    public OriginalHeroSkillLevel skill(long id) { return skills.get(id); }
}
