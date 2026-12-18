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

/** G12 — Catalog 64 công thức ghép trang bị 3→1 chuẩn TAB_EquipComp_1.lua. */
@Component
public class OriginalEquipCompCatalog {

    public record EquipCompRecipe(
            int targetConfigId,
            String targetName,
            int needConfigId,
            String needName,
            int needNum,
            long goldCost,
            int type
    ) { }

    private final List<EquipCompRecipe> recipes;
    private final Map<Integer, EquipCompRecipe> byTarget;

    public OriginalEquipCompCatalog(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-equip-comp.json");
        JsonNode root;
        try (InputStream in = res.getInputStream()) {
            root = mapper.readTree(in);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được static/classic/data/original-equip-comp.json", ex);
        }
        List<EquipCompRecipe> list = new ArrayList<>();
        Map<Integer, EquipCompRecipe> map = new LinkedHashMap<>();
        for (JsonNode n : root.path("recipes")) {
            EquipCompRecipe r = new EquipCompRecipe(
                    n.path("targetConfigId").asInt(),
                    n.path("targetName").asText(""),
                    n.path("needConfigId").asInt(),
                    n.path("needName").asText(""),
                    n.path("needNum").asInt(3),
                    n.path("goldCost").asLong(0L),
                    n.path("type").asInt(1)
            );
            list.add(r);
            map.put(r.targetConfigId(), r);
        }
        this.recipes = List.copyOf(list);
        this.byTarget = Collections.unmodifiableMap(map);
    }

    public List<EquipCompRecipe> getAll() { return recipes; }
    public EquipCompRecipe getByTarget(int targetConfigId) { return byTarget.get(targetConfigId); }
}
