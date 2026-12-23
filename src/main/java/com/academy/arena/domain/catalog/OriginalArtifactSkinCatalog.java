package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Thần Khí Ảo Hóa (TAB_ArtifactTrans) và tham số nhiệm vụ mở khóa Thần Khí (TAB_ArtifactOpen). */
@Component
public class OriginalArtifactSkinCatalog {

    public record Pair(int id, long value) { }
    public record AttrMeta(String name, int icon, int percent) { }
    public record OpenTask(List<Integer> params, int jump, int dropId) { }

    /** Một dòng TAB_ArtifactTrans; hours = -1 là vĩnh viễn. itemId là thẻ dùng thử (chỉ ở dòng có thời hạn). */
    public record Skin(int id, int type, int hours, int level, List<Pair> attrs, List<Pair> upCosts, Pair activate,
                       List<Pair> refund, int shape, String name, String desc, int itemId) {
        public boolean permanent() { return hours < 0; }
    }

    private final Map<Integer, Skin> byId = new TreeMap<>();
    private final Map<Integer, Map<Integer, Skin>> permanentByType = new TreeMap<>();
    private final Map<Integer, Skin> trialByType = new HashMap<>();
    private final Map<Integer, AttrMeta> attrs = new HashMap<>();
    private final Map<Integer, OpenTask> openTasks = new HashMap<>();

    public OriginalArtifactSkinCatalog(ObjectMapper om) {
        try (InputStream in = new ClassPathResource("static/classic/data/original-artifact-skins.json").getInputStream()) {
            JsonNode root = om.readTree(in);
            root.path("attributes").fields().forEachRemaining(e -> attrs.put(Integer.parseInt(e.getKey()),
                    new AttrMeta(e.getValue().path("name").asText(), e.getValue().path("icon").asInt(), e.getValue().path("percent").asInt())));
            root.path("openTasks").fields().forEachRemaining(e -> {
                List<Integer> params = new ArrayList<>();
                e.getValue().path("params").forEach(p -> params.add(p.asInt()));
                openTasks.put(Integer.parseInt(e.getKey()),
                        new OpenTask(List.copyOf(params), e.getValue().path("jump").asInt(), e.getValue().path("dropId").asInt()));
            });
            for (JsonNode n : root.path("skins")) {
                List<Pair> act = pairs(n.path("activate"));
                Skin s = new Skin(n.path("id").asInt(), n.path("type").asInt(), n.path("hours").asInt(), n.path("level").asInt(),
                        pairs(n.path("attrs")), pairs(n.path("upCosts")), act.isEmpty() ? null : act.get(0), pairs(n.path("ret")),
                        n.path("shape").asInt(), n.path("name").asText(), n.path("desc").asText(), n.path("itemId").asInt());
                byId.put(s.id(), s);
                if (s.permanent()) permanentByType.computeIfAbsent(s.type(), k -> new TreeMap<>()).put(s.level(), s);
                else trialByType.put(s.type(), s);
            }
            // Loại không có dòng cấp 1 đang mở bán (Ifhide = 0) thì client gốc cũng không liệt kê
            permanentByType.values().removeIf(levels -> !levels.containsKey(1));
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được catalog Thần Khí Ảo Hóa: " + e.getMessage(), e);
        }
    }

    private static List<Pair> pairs(JsonNode node) {
        List<Pair> out = new ArrayList<>();
        for (JsonNode p : node) out.add(new Pair(p.get(0).asInt(), p.get(1).asLong()));
        return List.copyOf(out);
    }

    public Skin skin(int id) { return byId.get(id); }
    public List<Integer> types() { return List.copyOf(permanentByType.keySet()); }
    public Skin permanent(int type, int level) { return permanentByType.getOrDefault(type, Map.of()).get(level); }
    public int maxLevel(int type) { return permanentByType.getOrDefault(type, Map.of()).size(); }
    public Skin trial(int type) { return trialByType.get(type); }
    public AttrMeta attr(int id) { return attrs.getOrDefault(id, new AttrMeta("Thuộc tính", 2, 1)); }
    public OpenTask openTask(int id) { return openTasks.getOrDefault(id, new OpenTask(List.of(), 0, 0)); }
}
