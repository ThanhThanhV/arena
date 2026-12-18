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
 * C8 — Catalog Thám Hiểm / Phái Cử gốc (adventure_pb: TAB_AdventureMission 69 nhiệm vụ + TAB_AdventureType 7 hàng)
 * đọc 100% số liệu từ {@code static/classic/data/original-risks.json}.
 */
@Component
public class OriginalRisksCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-risks.json";

    public record MissionDef(
            int id,
            String name,
            int randType,
            int quality,
            List<Integer> needStars,
            List<Integer> needRaces,
            int needHero,
            int costItemId,
            int costAmount,
            int lastHours,
            int rewardDropId,
            int speedUpGemCost,
            int weight,
            String explain
    ) { }

    public record WeightedEntry(int key, int weight) { }

    public record RandTypeDef(
            int id,
            List<WeightedEntry> weights,
            List<WeightedEntry> downWeights
    ) { }

    private final Map<Integer, MissionDef> missionsById;
    private final Map<Integer, List<MissionDef>> missionsByRandType;
    private final Map<Integer, RandTypeDef> randTypes;

    public OriginalRisksCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var in = resource.getInputStream()) {
            JsonNode root = mapper.readTree(in);
            Map<Integer, MissionDef> byId = new LinkedHashMap<>();
            Map<Integer, List<MissionDef>> byRand = new LinkedHashMap<>();

            for (JsonNode m : root.path("missions")) {
                int id = m.path("id").asInt(0);
                if (id <= 0) continue;
                List<Integer> needStars = intList(m.path("needStars"));
                List<Integer> needRaces = intList(m.path("needRaces"));
                MissionDef def = new MissionDef(
                        id,
                        m.path("name").asText("Nhiệm vụ #" + id),
                        m.path("randType").asInt(1),
                        m.path("quality").asInt(1),
                        needStars,
                        needRaces,
                        Math.max(1, m.path("needHero").asInt(2)),
                        m.path("costItemId").asInt(8003),
                        Math.max(0, m.path("costAmount").asInt(2000)),
                        Math.max(1, m.path("lastHours").asInt(2)),
                        m.path("rewardDropId").asInt(0),
                        Math.max(1, m.path("speedUpGemCost").asInt(50)),
                        Math.max(1, m.path("weight").asInt(1)),
                        m.path("explain").asText("")
                );
                byId.put(id, def);
                byRand.computeIfAbsent(def.randType(), k -> new ArrayList<>()).add(def);
            }

            Map<Integer, RandTypeDef> rtMap = new LinkedHashMap<>();
            JsonNode rtNode = root.path("randTypes");
            if (rtNode.isObject()) {
                var fields = rtNode.fields();
                while (fields.hasNext()) {
                    var e = fields.next();
                    int rtId = Integer.parseInt(e.getKey());
                    List<WeightedEntry> w = weightedList(e.getValue().path("weights"));
                    List<WeightedEntry> dw = weightedList(e.getValue().path("downWeights"));
                    rtMap.put(rtId, new RandTypeDef(rtId, w, dw));
                }
            }

            this.missionsById = Collections.unmodifiableMap(byId);
            Map<Integer, List<MissionDef>> frozenByRand = new LinkedHashMap<>();
            byRand.forEach((k, v) -> frozenByRand.put(k, List.copyOf(v)));
            this.missionsByRandType = Collections.unmodifiableMap(frozenByRand);
            this.randTypes = Collections.unmodifiableMap(rtMap);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original risks catalog from " + RESOURCE, ex);
        }
    }

    public MissionDef getMission(int id) {
        return missionsById.get(id);
    }

    public List<MissionDef> allMissions() {
        return List.copyOf(missionsById.values());
    }

    public List<MissionDef> missionsForRandType(int randType) {
        return missionsByRandType.getOrDefault(randType, List.of());
    }

    public RandTypeDef getRandType(int id) {
        return randTypes.get(id);
    }

    public int missionCount() {
        return missionsById.size();
    }

    public int randTypeCount() {
        return randTypes.size();
    }

    private static List<Integer> intList(JsonNode arr) {
        if (arr == null || !arr.isArray() || arr.isEmpty()) return List.of();
        List<Integer> out = new ArrayList<>(arr.size());
        for (JsonNode n : arr) {
            int v = n.asInt(0);
            if (v > 0) out.add(v);
        }
        return List.copyOf(out);
    }

    private static List<WeightedEntry> weightedList(JsonNode arr) {
        if (arr == null || !arr.isArray() || arr.isEmpty()) return List.of();
        List<WeightedEntry> out = new ArrayList<>(arr.size());
        for (JsonNode pair : arr) {
            if (pair.isArray() && pair.size() >= 2) {
                int k = pair.get(0).asInt(0);
                int w = pair.get(1).asInt(0);
                if (w > 0) out.add(new WeightedEntry(k, w));
            }
        }
        return List.copyOf(out);
    }
}
