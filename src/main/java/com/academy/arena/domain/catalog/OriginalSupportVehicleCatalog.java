package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.*;

/**
 * F30 — Catalog Chiến Xa / Thần Giáp Cơ gốc ({@code TAB_SupportUpgrade}, {@code TAB_SupportReform}, Luật 100).
 */
@Component
public class OriginalSupportVehicleCatalog {

    public record Pair(int id, long val) { }

    public record UpgradeDef(int id, int lv, List<Pair> consume, List<Pair> attributes) { }

    public record ReformDef(
            int id,
            int lv,
            int upgradeLv,
            int probability,
            int luck,
            List<Pair> consume,
            List<Integer> skills,
            List<Pair> attributes,
            List<Integer> otherSkills,
            int modelId,
            String name,
            int animation,
            List<Pair> teamAttrs,
            String effectDesc
    ) {
        public ReformDef(
                int id,
                int lv,
                int upgradeLv,
                int probability,
                int luck,
                List<Pair> consume,
                List<Integer> skills,
                List<Pair> attributes,
                List<Integer> otherSkills,
                int modelId,
                String name,
                List<Pair> teamAttrs,
                String effectDesc
        ) {
            this(id, lv, upgradeLv, probability, luck, consume, skills, attributes, otherSkills,
                    modelId, name, lv >= 1 ? 1 : 0, teamAttrs, effectDesc);
        }
    }

    /** {@code TAB_SupportAtt[mã sao]} → {@code TAB_Buffer 201001..201011}: % công toàn đội theo cấp sao tướng Viện Quân. */
    private final NavigableMap<Integer, Long> reliefAtkBpsByStar;
    private final List<OriginalMissionCatalog.MainTask> reliefTasks;
    private final int reliefNeedLevel;
    private final int strengthenNeedLevel;
    private final List<UpgradeDef> upgrades;
    private final Map<Integer, UpgradeDef> upgradeByLv;
    private final List<ReformDef> reforms;
    private final Map<Integer, ReformDef> reformByLv;

    public OriginalSupportVehicleCatalog(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-support-vehicle.json");
        JsonNode root;
        try (InputStream in = res.getInputStream()) {
            root = mapper.readTree(in);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được static/classic/data/original-support-vehicle.json", ex);
        }

        List<UpgradeDef> upList = new ArrayList<>();
        Map<Integer, UpgradeDef> upMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("upgrades")) {
            UpgradeDef d = new UpgradeDef(
                    n.path("id").asInt(),
                    n.path("lv").asInt(),
                    readPairs(n.path("consume")),
                    readPairs(n.path("attributes"))
            );
            upList.add(d);
            upMap.put(d.lv(), d);
        }
        upList.sort(Comparator.comparingInt(UpgradeDef::lv));
        this.upgrades = List.copyOf(upList);
        this.upgradeByLv = Collections.unmodifiableMap(upMap);

        List<ReformDef> rfList = new ArrayList<>();
        Map<Integer, ReformDef> rfMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("reforms")) {
            int lv = n.path("lv").asInt();
            ReformDef d = new ReformDef(
                    n.path("id").asInt(),
                    lv,
                    n.path("upgradeLv").asInt(),
                    n.path("probability").asInt(10000),
                    n.path("luck").asInt(1000),
                    readPairs(n.path("consume")),
                    readInts(n.path("skills")),
                    readPairs(n.path("attributes")),
                    readInts(n.path("otherSkills")),
                    n.path("modelId").asInt(160),
                    n.path("name").asText("M.E.K.A"),
                    n.path("animation").asInt(lv >= 1 ? 1 : 0),
                    readPairs(n.path("teamAttrs")),
                    n.path("effectDesc").asText("")
            );
            rfList.add(d);
            rfMap.put(d.lv(), d);
        }
        rfList.sort(Comparator.comparingInt(ReformDef::lv));
        this.reforms = List.copyOf(rfList);
        this.reformByLv = Collections.unmodifiableMap(rfMap);

        NavigableMap<Integer, Long> reliefAtk = new TreeMap<>();
        for (JsonNode n : root.path("supportAtt")) {
            reliefAtk.put(n.path("star").asInt(), n.path("atkBps").asLong());
        }
        this.reliefAtkBpsByStar = Collections.unmodifiableNavigableMap(reliefAtk);

        JsonNode unlock = root.path("reliefUnlock");
        this.reliefNeedLevel = unlock.path("needLevel").asInt();
        this.strengthenNeedLevel = unlock.path("strengthenNeedLevel").asInt();
        List<OriginalMissionCatalog.MainTask> tasks = new ArrayList<>();
        for (JsonNode n : unlock.path("tasks")) {
            tasks.add(new OriginalMissionCatalog.MainTask(n.path("id").asInt(), n.path("type").asInt(), readInts(n.path("params")),
                    n.path("progress").asInt(), n.path("dropId").asInt(), n.path("desc").asText(), n.path("jump").asInt()));
        }
        if (tasks.isEmpty() || reliefNeedLevel <= 0 || strengthenNeedLevel <= 0) {
            throw new IllegalStateException("original-support-vehicle.json thiếu phần reliefUnlock");
        }
        this.reliefTasks = List.copyOf(tasks);
    }

    /** {@code TAB_SupportTask}: nhiệm vụ mở khóa Viện Quân. */
    public List<OriginalMissionCatalog.MainTask> reliefTasks() { return reliefTasks; }

    /** {@code TAB_Source[114].NeedPlayerLv}. */
    public int reliefNeedLevel() { return reliefNeedLevel; }

    /** {@code TAB_GlobleValue[10353]}: cấp người chơi để cường hóa, cải tạo Chiến Xa. */
    public int strengthenNeedLevel() { return strengthenNeedLevel; }

    private static List<Pair> readPairs(JsonNode arr) {
        if (arr == null || !arr.isArray()) return List.of();
        List<Pair> out = new ArrayList<>();
        for (JsonNode p : arr) {
            if (p.isArray() && p.size() >= 2) {
                int id = p.get(0).asInt(0);
                long val = p.get(1).asLong(0);
                if (id > 0 && val > 0) out.add(new Pair(id, val));
            }
        }
        return List.copyOf(out);
    }

    private static List<Integer> readInts(JsonNode arr) {
        if (arr == null || !arr.isArray()) return List.of();
        List<Integer> out = new ArrayList<>();
        for (JsonNode p : arr) {
            int v = p.asInt(0);
            if (v > 0) out.add(v);
        }
        return List.copyOf(out);
    }

    /** Tỉ lệ cộng công toàn đội đầu trận nhờ Viện Quân (0.01 ở 5 sao … 0.11 ở mã sao 23); dưới 5 sao trả 0. */
    public double reliefTeamAtkPct(int star) {
        var e = reliefAtkBpsByStar.floorEntry(star);
        return e == null ? 0.0 : e.getValue() / 10_000.0;
    }

    public List<UpgradeDef> upgrades() { return upgrades; }
    public UpgradeDef upgrade(int lv) { return upgradeByLv.get(lv); }
    public int maxUpgradeLv() { return upgrades.isEmpty() ? 0 : upgrades.get(upgrades.size() - 1).lv(); }
    public List<ReformDef> reforms() { return reforms; }
    public ReformDef reform(int lv) { return reformByLv.get(lv); }
    public int maxReformLv() { return reforms.isEmpty() ? 0 : reforms.get(reforms.size() - 1).lv(); }
}
