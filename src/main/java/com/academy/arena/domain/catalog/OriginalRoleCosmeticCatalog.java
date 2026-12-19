package com.academy.arena.domain.catalog;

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

/**
 * Danh mục Khung Ảnh Đại Diện chuẩn APK (TAB_RoleHeadFrame_1.lua — 54 khung AVA).
 */
@Component
public class OriginalRoleCosmeticCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-role-frames.json";

    public record HeadFrameDef(
            int id,
            int icon,
            String name,
            String description,
            int ruleType,
            int ruleParam,
            int sort
    ) { }

    private final List<HeadFrameDef> frames;
    private final Map<Integer, HeadFrameDef> byId;

    public OriginalRoleCosmeticCatalog(ObjectMapper mapper, ResourceLoader loader) {
        try (var in = loader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            List<HeadFrameDef> list = new ArrayList<>();
            Map<Integer, HeadFrameDef> map = new HashMap<>();
            for (JsonNode n : root.path("frames")) {
                HeadFrameDef def = new HeadFrameDef(
                        n.path("id").asInt(),
                        n.path("icon").asInt(1),
                        n.path("name").asText(""),
                        n.path("description").asText(""),
                        n.path("ruleType").asInt(0),
                        n.path("ruleParam").asInt(0),
                        n.path("sort").asInt(999)
                );
                list.add(def);
                map.put(def.id(), def);
            }
            list.sort(Comparator.comparingInt(HeadFrameDef::sort).thenComparingInt(HeadFrameDef::id));
            this.frames = List.copyOf(list);
            this.byId = Map.copyOf(map);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public List<HeadFrameDef> frames() { return frames; }
    public HeadFrameDef frame(int id) { return byId.get(id); }
}
