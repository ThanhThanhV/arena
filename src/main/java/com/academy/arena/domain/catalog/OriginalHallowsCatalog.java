package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * E2 — Catalog Thánh Đường / Thánh Văn gốc (hallow_pb / TAB_HallowsRule, TAB_HallowsLevel,
 * TAB_HallowsAdv, TAB_HallowStrengthen, TAB_HallowsMisson) đọc từ {@code original-hallows.json}.
 */
@Component
public class OriginalHallowsCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-hallows.json";

    public record Pair(int id, long val) { }

    public record RuleDef(int race, String name, int icon, String desc, String lore) { }

    public record LevelDef(int lv, List<Pair> cost, int stepExp, int maxExp, List<Pair> expAttrs, List<Pair> attrs) { }

    public record AdvDef(int index, int adv, int star, List<Pair> attrs, List<Pair> cost, int needHallLv) { }

    public record StrongDef(int lv, List<Pair> raceAttrs, List<Pair> teamAttrs, List<Pair> cost, List<Pair> extraCost, int needHallLv) { }

    public record MissionDef(int id, int race, int needLv, int rewardItemId, long rewardCount) { }

    private final Map<Integer, RuleDef> rules;
    private final Map<Integer, List<LevelDef>> levelsByRace;
    private final Map<Integer, List<AdvDef>> advsByRace;
    private final Map<Integer, List<StrongDef>> strongsByRace;
    private final Map<Integer, MissionDef> missionsById;

    public OriginalHallowsCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var in = resource.getInputStream()) {
            JsonNode root = mapper.readTree(in);

            Map<Integer, RuleDef> rMap = new LinkedHashMap<>();
            for (JsonNode r : root.path("rules")) {
                int race = r.path("race").asInt(0);
                if (race <= 0) continue;
                rMap.put(race, new RuleDef(
                        race,
                        r.path("name").asText("Thánh Văn #" + race),
                        r.path("icon").asInt(race),
                        r.path("desc").asText(""),
                        r.path("lore").asText("")
                ));
            }

            Map<Integer, List<LevelDef>> lvMap = new LinkedHashMap<>();
            var lvFields = root.path("levels").fields();
            while (lvFields.hasNext()) {
                var e = lvFields.next();
                int race = Integer.parseInt(e.getKey());
                List<LevelDef> list = new ArrayList<>();
                for (JsonNode n : e.getValue()) {
                    list.add(new LevelDef(
                            n.path("lv").asInt(1),
                            pairs(n.path("cost")),
                            n.path("stepExp").asInt(10),
                            n.path("maxExp").asInt(20),
                            pairs(n.path("expAttrs")),
                            pairs(n.path("attrs"))
                    ));
                }
                lvMap.put(race, List.copyOf(list));
            }

            Map<Integer, List<AdvDef>> advMap = new LinkedHashMap<>();
            var advFields = root.path("advances").fields();
            while (advFields.hasNext()) {
                var e = advFields.next();
                int race = Integer.parseInt(e.getKey());
                List<AdvDef> list = new ArrayList<>();
                int idx = 0;
                for (JsonNode n : e.getValue()) {
                    list.add(new AdvDef(
                            idx++,
                            n.path("adv").asInt(0),
                            n.path("star").asInt(0),
                            pairs(n.path("attrs")),
                            pairs(n.path("cost")),
                            n.path("needHallLv").asInt(10)
                    ));
                }
                advMap.put(race, List.copyOf(list));
            }

            Map<Integer, List<StrongDef>> stMap = new LinkedHashMap<>();
            var stFields = root.path("strengthens").fields();
            while (stFields.hasNext()) {
                var e = stFields.next();
                int race = Integer.parseInt(e.getKey());
                List<StrongDef> list = new ArrayList<>();
                for (JsonNode n : e.getValue()) {
                    list.add(new StrongDef(
                            n.path("lv").asInt(0),
                            pairs(n.path("raceAttrs")),
                            pairs(n.path("teamAttrs")),
                            pairs(n.path("cost")),
                            pairs(n.path("extraCost")),
                            n.path("needHallLv").asInt(0)
                    ));
                }
                stMap.put(race, List.copyOf(list));
            }

            Map<Integer, MissionDef> mMap = new LinkedHashMap<>();
            for (JsonNode m : root.path("missions")) {
                int id = m.path("id").asInt(0);
                if (id <= 0) continue;
                mMap.put(id, new MissionDef(
                        id,
                        m.path("race").asInt(1),
                        m.path("needLv").asInt(10),
                        m.path("rewardItemId").asInt(8001),
                        m.path("rewardCount").asLong(0)
                ));
            }

            this.rules = Collections.unmodifiableMap(rMap);
            this.levelsByRace = Collections.unmodifiableMap(lvMap);
            this.advsByRace = Collections.unmodifiableMap(advMap);
            this.strongsByRace = Collections.unmodifiableMap(stMap);
            this.missionsById = Collections.unmodifiableMap(mMap);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original hallows catalog from " + RESOURCE, ex);
        }
    }

    public List<RuleDef> allRules() { return List.copyOf(rules.values()); }
    public RuleDef getRule(int race) { return rules.get(race); }
    public List<LevelDef> getLevels(int race) { return levelsByRace.getOrDefault(race, List.of()); }
    public List<AdvDef> getAdvances(int race) { return advsByRace.getOrDefault(race, List.of()); }
    public List<StrongDef> getStrengthens(int race) { return strongsByRace.getOrDefault(race, List.of()); }
    public List<MissionDef> allMissions() { return List.copyOf(missionsById.values()); }
    public MissionDef getMission(int id) { return missionsById.get(id); }

    private static List<Pair> pairs(JsonNode arr) {
        if (arr == null || !arr.isArray() || arr.isEmpty()) return List.of();
        List<Pair> out = new ArrayList<>(arr.size());
        for (JsonNode p : arr) {
            if (p.isArray() && p.size() >= 2) {
                int id = p.get(0).asInt(0);
                long val = p.get(1).asLong(0);
                if (id > 0 && val > 0) out.add(new Pair(id, val));
            }
        }
        return List.copyOf(out);
    }
}
