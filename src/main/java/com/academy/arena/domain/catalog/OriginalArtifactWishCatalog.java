package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Danh mục mở rộng Thần Khí xuất nguyên bản từ APK (F22):
 * {@code TAB_ArtifactReopen} (46 bậc Giải Phong Ấn), {@code TAB_ArtifactBlessing} (181 bậc Chúc Phúc),
 * {@code TAB_ArtifactSmelt} (10 công thức Luyện Hóa), {@code TAB_AinGrandeLevel} (100 tầng × 10 ải Ain Grande).
 */
@Component
public class OriginalArtifactWishCatalog {

    public record Pair(int id, long val) {}
    public record ReopenDef(int id, int lv, int blessingMax, int needRoleLv, int magicId, int extraTargetBps, String desc, List<Pair> consume) {}
    public record BlessingDef(int id, int lv, int attGetBps, List<Pair> consume, List<Pair> attrs) {}
    public record SmeltDef(int id, int smeltItemId, int targetItemId, int targetCount) {}
    public record AinStageDef(int id, int floor, int stage, String name, long fightLimit, int formationId,
                              List<Pair> monsters, int waveCount, int normalDropId, int progressDropId, int firstProgressDropId) {}

    private final int unlockRoleLv;
    private final Map<Integer, ReopenDef> reopensByLv;
    private final Map<Integer, BlessingDef> blessingsByLv;
    private final Map<Integer, SmeltDef> smeltsByItemId;
    private final List<SmeltDef> smelts;
    private final Map<Integer, List<AinStageDef>> ainStagesByFloor;
    private final int maxReopenLv;
    private final int maxBlessingLv;
    private final int maxAinFloor;

    public OriginalArtifactWishCatalog(ObjectMapper mapper) {
        JsonNode root = loadRoot(mapper);
        this.unlockRoleLv = root.path("unlockRoleLv").asInt(90);

        Map<Integer, ReopenDef> rMap = new LinkedHashMap<>();
        int maxR = 0;
        for (JsonNode n : root.path("reopens")) {
            ReopenDef def = new ReopenDef(
                    n.path("id").asInt(),
                    n.path("lv").asInt(),
                    n.path("blessingMax").asInt(1),
                    n.path("needRoleLv").asInt(90),
                    n.path("magicId").asInt(0),
                    n.path("extraTargetBps").asInt(0),
                    n.path("desc").asText(""),
                    readPairs(n.path("consume"))
            );
            rMap.put(def.lv(), def);
            if (def.lv() > maxR) maxR = def.lv();
        }
        this.reopensByLv = Collections.unmodifiableMap(rMap);
        this.maxReopenLv = maxR;

        Map<Integer, BlessingDef> bMap = new LinkedHashMap<>();
        int maxB = 0;
        for (JsonNode n : root.path("blessings")) {
            BlessingDef def = new BlessingDef(
                    n.path("id").asInt(),
                    n.path("lv").asInt(),
                    n.path("attGetBps").asInt(0),
                    readPairs(n.path("consume")),
                    readPairs(n.path("attrs"))
            );
            bMap.put(def.lv(), def);
            if (def.lv() > maxB) maxB = def.lv();
        }
        this.blessingsByLv = Collections.unmodifiableMap(bMap);
        this.maxBlessingLv = maxB;

        Map<Integer, SmeltDef> sMap = new LinkedHashMap<>();
        List<SmeltDef> sList = new ArrayList<>();
        for (JsonNode n : root.path("smelts")) {
            SmeltDef def = new SmeltDef(
                    n.path("id").asInt(),
                    n.path("smeltItemId").asInt(),
                    n.path("targetItemId").asInt(1054),
                    n.path("targetCount").asInt(30)
            );
            sMap.put(def.smeltItemId(), def);
            sList.add(def);
        }
        this.smeltsByItemId = Collections.unmodifiableMap(sMap);
        this.smelts = List.copyOf(sList);

        Map<Integer, List<AinStageDef>> aMap = new LinkedHashMap<>();
        int maxF = 1;
        for (JsonNode n : root.path("ainStages")) {
            AinStageDef st = new AinStageDef(
                    n.path("id").asInt(),
                    n.path("floor").asInt(1),
                    n.path("stage").asInt(1),
                    n.path("name").asText("Ải"),
                    n.path("fightLimit").asLong(0L),
                    n.path("formationId").asInt(1),
                    readPairs(n.path("monsters")),
                    n.path("waveCount").asInt(1),
                    n.path("normalDropId").asInt(0),
                    n.path("progressDropId").asInt(0),
                    n.path("firstProgressDropId").asInt(0)
            );
            aMap.computeIfAbsent(st.floor(), k -> new ArrayList<>()).add(st);
            if (st.floor() > maxF) maxF = st.floor();
        }
        Map<Integer, List<AinStageDef>> frozen = new LinkedHashMap<>();
        aMap.forEach((k, v) -> frozen.put(k, List.copyOf(v)));
        this.ainStagesByFloor = Collections.unmodifiableMap(frozen);
        this.maxAinFloor = maxF;
    }

    private static List<Pair> readPairs(JsonNode arr) {
        List<Pair> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                int id = p.path("id").asInt(0);
                long val = p.path("val").asLong(0L);
                if (id > 0 && val > 0) out.add(new Pair(id, val));
            }
        }
        return List.copyOf(out);
    }

    private static JsonNode loadRoot(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-artifacts-wish.json");
        try (InputStream is = res.getInputStream()) {
            return mapper.readTree(is);
        } catch (IOException e) {
            throw new IllegalStateException("Không nạp được static/classic/data/original-artifacts-wish.json", e);
        }
    }

    public int unlockRoleLv() { return unlockRoleLv; }
    public int maxReopenLv() { return maxReopenLv; }
    public int maxBlessingLv() { return maxBlessingLv; }
    public int maxAinFloor() { return maxAinFloor; }

    public ReopenDef reopenByLv(int lv) { return reopensByLv.get(lv); }
    public BlessingDef blessingByLv(int lv) { return blessingsByLv.get(lv); }
    public SmeltDef smeltByItemId(int itemId) { return smeltsByItemId.get(itemId); }
    public List<SmeltDef> smelts() { return smelts; }

    /** Tỉ lệ đánh thêm +1 mục tiêu (basis points 0..10000) cho Thần Khí {@code magicId} (1..5) tại bậc Giải Phong Ấn {@code reopenLv}. */
    public int extraTargetBpsForMagic(int reopenLv, int magicId) {
        int best = 0;
        for (int lv = 1; lv <= Math.min(reopenLv, maxReopenLv); lv++) {
            ReopenDef d = reopensByLv.get(lv);
            if (d != null && d.magicId() == magicId && d.extraTargetBps() > best) {
                best = d.extraTargetBps();
            }
        }
        return best;
    }

    public List<AinStageDef> ainFloorStages(int floor) {
        return ainStagesByFloor.getOrDefault(floor, List.of());
    }

    public AinStageDef ainStage(int floor, int stage) {
        for (AinStageDef s : ainFloorStages(floor)) {
            if (s.stage() == stage) return s;
        }
        return null;
    }
}
