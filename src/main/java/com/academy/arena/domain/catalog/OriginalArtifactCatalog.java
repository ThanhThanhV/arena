package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.*;

/** Catalog gốc cho Hệ thống Thần Khí (TAB_Artifact / Upgrade / SkillUp / Refine / Open). */
@Component
public class OriginalArtifactCatalog {

    public record AttrMeta(int id, String name, int icon, int percent) { }
    public record Pair(int id, long val) { }
    public record TaskDef(int id, int type, int progress, int dropId, String desc) { }
    public record SkillDef(int lv, String name, int icon, String desc) { }

    public record ArtifactDef(
            int id,
            String name,
            int quality,
            int icon,
            int skillGroup,
            int holySealItemId,
            List<TaskDef> tasks,
            Map<Integer, SkillDef> skillsByLv
    ) { }

    public record UpgradeDef(
            int lv,
            int exp,
            int growMin,
            int growMax,
            int maxSkillLv,
            int maxSealNumber,
            int maxRefineLv,
            List<Pair> cost,
            List<Pair> attrs
    ) { }

    public record SkillUpDef(int groupId, int lv, List<Pair> cost, List<Pair> attrs) { }
    public record RefineDef(int lv, List<Pair> cost, List<Pair> attrs) { }

    private final int holySealItemId;
    private final long holySealHpPerStone;
    private final long holySealAtkPerStone;
    private final Map<Integer, AttrMeta> attrsById;
    private final List<ArtifactDef> artifacts;
    private final Map<Integer, ArtifactDef> artifactsById;
    private final Map<Integer, UpgradeDef> upgradesByLv;
    private final Map<Integer, Map<Integer, SkillUpDef>> skillUpsByGroupAndLv;
    private final Map<Integer, RefineDef> refinesByLv;
    private final int maxLv;
    private final int maxRefineLv;

    public OriginalArtifactCatalog(ObjectMapper om) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-artifacts.json");
        try (InputStream in = res.getInputStream()) {
            JsonNode root = om.readTree(in);
            this.holySealItemId = root.path("holySealItemId").asInt(1024);
            this.holySealHpPerStone = root.path("holySealHpPerStone").asLong(500L);
            this.holySealAtkPerStone = root.path("holySealAtkPerStone").asLong(50L);

            Map<Integer, AttrMeta> am = new HashMap<>();
            JsonNode aNode = root.path("attributes");
            aNode.fields().forEachRemaining(e -> {
                JsonNode v = e.getValue();
                int id = v.path("id").asInt();
                am.put(id, new AttrMeta(id, v.path("name").asText(""), v.path("icon").asInt(2), v.path("percent").asInt(0)));
            });
            this.attrsById = Collections.unmodifiableMap(am);

            List<ArtifactDef> aList = new ArrayList<>();
            Map<Integer, ArtifactDef> aMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("artifacts")) {
                List<TaskDef> tasks = new ArrayList<>();
                for (JsonNode t : n.path("tasks")) {
                    tasks.add(new TaskDef(t.path("id").asInt(), t.path("type").asInt(), t.path("progress").asInt(1),
                            t.path("dropId").asInt(), t.path("desc").asText("")));
                }
                Map<Integer, SkillDef> skMap = new TreeMap<>();
                for (JsonNode s : n.path("skills")) {
                    int slv = s.path("lv").asInt(1);
                    skMap.put(slv, new SkillDef(slv, s.path("name").asText(""), s.path("icon").asInt(), s.path("desc").asText("")));
                }
                ArtifactDef def = new ArtifactDef(
                        n.path("id").asInt(), n.path("name").asText(""), n.path("quality").asInt(4),
                        n.path("icon").asInt(), n.path("skillGroup").asInt(), n.path("holySealItemId").asInt(1024),
                        Collections.unmodifiableList(tasks), Collections.unmodifiableMap(skMap));
                aList.add(def);
                aMap.put(def.id(), def);
            }
            this.artifacts = Collections.unmodifiableList(aList);
            this.artifactsById = Collections.unmodifiableMap(aMap);

            Map<Integer, UpgradeDef> uMap = new TreeMap<>();
            int mLv = 1;
            for (JsonNode n : root.path("upgrades")) {
                int lv = n.path("lv").asInt(1);
                mLv = Math.max(mLv, lv);
                uMap.put(lv, new UpgradeDef(lv, n.path("exp").asInt(0), n.path("growMin").asInt(8), n.path("growMax").asInt(12),
                        n.path("maxSkillLv").asInt(1), n.path("maxSealNumber").asInt(40), n.path("maxRefineLv").asInt(12),
                        readPairs(n.path("cost")), readPairs(n.path("attrs"))));
            }
            this.upgradesByLv = Collections.unmodifiableMap(uMap);
            this.maxLv = mLv;

            Map<Integer, Map<Integer, SkillUpDef>> suMap = new HashMap<>();
            for (JsonNode n : root.path("skillUps")) {
                int gid = n.path("groupId").asInt();
                int lv = n.path("lv").asInt(1);
                suMap.computeIfAbsent(gid, k -> new TreeMap<>())
                        .put(lv, new SkillUpDef(gid, lv, readPairs(n.path("cost")), readPairs(n.path("attrs"))));
            }
            this.skillUpsByGroupAndLv = Collections.unmodifiableMap(suMap);

            Map<Integer, RefineDef> rMap = new TreeMap<>();
            int mRef = 0;
            for (JsonNode n : root.path("refines")) {
                int lv = n.path("lv").asInt(0);
                mRef = Math.max(mRef, lv);
                rMap.put(lv, new RefineDef(lv, readPairs(n.path("cost")), readPairs(n.path("attrs"))));
            }
            this.refinesByLv = Collections.unmodifiableMap(rMap);
            this.maxRefineLv = mRef;
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được catalog Thần Khí gốc: " + e.getMessage(), e);
        }
    }

    private static List<Pair> readPairs(JsonNode node) {
        if (node == null || !node.isArray()) return List.of();
        List<Pair> out = new ArrayList<>();
        for (JsonNode p : node) {
            if (p.isArray() && p.size() >= 2) {
                out.add(new Pair(p.get(0).asInt(), p.get(1).asLong()));
            }
        }
        return Collections.unmodifiableList(out);
    }

    public int holySealItemId() { return holySealItemId; }
    public long holySealHpPerStone() { return holySealHpPerStone; }
    public long holySealAtkPerStone() { return holySealAtkPerStone; }
    public AttrMeta attrMeta(int id) { return attrsById.getOrDefault(id, new AttrMeta(id, "Thuộc tính", 2, 0)); }
    public List<ArtifactDef> artifacts() { return artifacts; }
    public ArtifactDef artifact(int id) { return artifactsById.get(id); }
    public UpgradeDef upgrade(int lv) { return upgradesByLv.get(lv); }
    public SkillUpDef skillUp(int groupId, int lv) {
        Map<Integer, SkillUpDef> m = skillUpsByGroupAndLv.get(groupId);
        return m == null ? null : m.get(lv);
    }
    public RefineDef refine(int lv) { return refinesByLv.get(lv); }
    public int maxLv() { return maxLv; }
    public int maxRefineLv() { return maxRefineLv; }
}
