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
 * TAB_Item gốc (2102 dòng) — tên, phẩm chất, loại, icon, DropID (rương), HeroID (thẻ tướng)…
 * Trích bởi art-src/tools/hvbv_original_tables.py; không tự thêm vật phẩm nào ngoài bảng gốc.
 */
@Component
public class OriginalItemCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-items.json";

    /** ItemType gốc hay dùng (TAB_Item.ItemType). */
    public static final int TYPE_HERO = 5001;
    public static final int TYPE_HERO_SHARD = 6001;

    public record Item(int id, String name, int quality, int star, int race, int itemType, long icon,
                       int useLevel, long stack, long sellPrice, int dropId, List<int[]> giftItems,
                       long heroId, int useId, String typeDesc, String useDesc, String describe) { }

    private final Map<Integer, Item> items;

    public OriginalItemCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1 || !root.path("items").isArray()) {
                throw new IllegalStateException("original-items.json không hợp lệ");
            }
            Map<Integer, Item> map = new HashMap<>();
            for (JsonNode n : root.path("items")) {
                List<int[]> gifts = new ArrayList<>();
                for (JsonNode g : n.path("giftItem")) {
                    if (g.isArray() && g.size() >= 2) gifts.add(new int[]{g.get(0).asInt(), g.get(1).asInt()});
                }
                Item it = new Item(n.path("id").asInt(), n.path("name").asText(""), n.path("quality").asInt(),
                        n.path("star").asInt(), n.path("race").asInt(), n.path("itemType").asInt(),
                        n.path("icon").asLong(), n.path("useLevel").asInt(), n.path("stack").asLong(),
                        n.path("sellPrice").asLong(), n.path("dropId").asInt(), List.copyOf(gifts),
                        n.path("heroId").asLong(), n.path("useId").asInt(), n.path("typeDesc").asText(""),
                        n.path("useDesc").asText(""), n.path("describe").asText(""));
                map.put(it.id(), it);
            }
            this.items = Collections.unmodifiableMap(map);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, e);
        }
    }

    public Item get(int itemId) {
        return items.get(itemId);
    }

    public boolean contains(int itemId) {
        return items.containsKey(itemId);
    }

    public String name(int itemId) {
        Item it = items.get(itemId);
        return it == null ? ("#" + itemId) : it.name();
    }

    public int size() {
        return items.size();
    }
}
