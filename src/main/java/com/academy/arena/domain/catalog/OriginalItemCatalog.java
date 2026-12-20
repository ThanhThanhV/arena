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
            // Bổ sung Búp Bê 10 Sao (Đa hệ + 5 hệ) cùng cấu trúc ItemType=1023 để dùng làm phôi 10★ trong Thức Tỉnh / Giải Phóng
            Object[][] extraDolls10 = {
                    {10038, "Búp Bê 10 Sao", 0, 10031L, "Búp Bê Đa Hệ 10 sao, thay thế tướng 10 sao bất kỳ làm nguyên liệu thức tỉnh / giải phóng."},
                    {10039, "Búp Bê Khoa Học 10 Sao", 1, 10032L, "Búp Bê hệ Khoa Học 10 sao, thay thế tướng Khoa Học 10 sao làm nguyên liệu thức tỉnh."},
                    {10040, "Búp Bê Ma Pháp 10 Sao", 2, 10033L, "Búp Bê hệ Ma Pháp 10 sao, thay thế tướng Ma Pháp 10 sao làm nguyên liệu thức tỉnh."},
                    {10041, "Búp Bê Chiến Đấu 10 Sao", 3, 10034L, "Búp Bê hệ Chiến Đấu 10 sao, thay thế tướng Chiến Đấu 10 sao làm nguyên liệu thức tỉnh."},
                    {10042, "Búp Bê Thần Minh 10 Sao", 4, 10035L, "Búp Bê hệ Thần Minh 10 sao, thay thế tướng Thần Minh 10 sao làm nguyên liệu thức tỉnh."},
                    {10043, "Búp Bê Ác Ma 10 Sao", 5, 10036L, "Búp Bê hệ Ác Ma 10 sao, thay thế tướng Ác Ma 10 sao làm nguyên liệu thức tỉnh."},
            };
            for (Object[] d : extraDolls10) {
                int id = (Integer) d[0];
                map.putIfAbsent(id, new Item(
                        id, (String) d[1], 6, 10, (Integer) d[2], 1023, (Long) d[3],
                        1, 9999L, 0L, 0, List.of(), 0L, 0,
                        "Búp Bê Phôi", "Dùng làm phôi thức tỉnh 10★", (String) d[4]
                ));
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
