package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * TAB_Drop gốc (DropID, DropGroupID, DropType, DropItemID, MinDropNum, MaxDropNum, Weight) — chỉ các DropID
 * được ải/nhiệm vụ/vật phẩm tham chiếu (bao đóng do hvbv_original_tables.py tính).
 */
@Component
public class OriginalDropCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-drops.json";

    public record DropRow(int groupId, int dropType, int itemId, long min, long max, int weight) { }

    private final Map<Integer, List<DropRow>> drops;

    public OriginalDropCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1 || !root.path("drops").isObject()) {
                throw new IllegalStateException("original-drops.json không hợp lệ");
            }
            Map<Integer, List<DropRow>> map = new HashMap<>();
            root.path("drops").fields().forEachRemaining(e -> {
                List<DropRow> list = new ArrayList<>();
                for (JsonNode r : e.getValue()) {
                    list.add(new DropRow(r.get(0).asInt(), r.get(1).asInt(), r.get(2).asInt(),
                            r.get(3).asLong(), r.get(4).asLong(), r.get(5).asInt()));
                }
                map.put(Integer.parseInt(e.getKey()), List.copyOf(list));
            });
            this.drops = Collections.unmodifiableMap(map);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public List<DropRow> get(int dropId) {
        return drops.getOrDefault(dropId, List.of());
    }

    public boolean contains(int dropId) {
        return drops.containsKey(dropId);
    }

    public int size() {
        return drops.size();
    }
}
