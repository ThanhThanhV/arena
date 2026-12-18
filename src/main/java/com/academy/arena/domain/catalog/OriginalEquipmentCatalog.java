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
 * Read-only item definitions copied from the original APK TAB_Item table.
 * This catalog describes valid item config IDs; it is not player inventory.
 */
@Component
public class OriginalEquipmentCatalog {

    private static final String RESOURCE = "classpath:static/classic/data/original-equipment-catalog.json";
    private static final int EXPECTED_ITEM_COUNT = 69;
    private static final List<Integer> EQUIPMENT_TYPES = List.of(4001, 4002, 4003, 4004);

    private final Map<Integer, EquipmentItem> itemsById;

    public OriginalEquipmentCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        this.itemsById = load(mapper, resourceLoader);
    }

    private Map<Integer, EquipmentItem> load(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var input = resource.getInputStream()) {
            JsonNode root = mapper.readTree(input);
            JsonNode rows = root.path("items");
            if (root.path("schemaVersion").asInt(-1) != 1
                    || root.path("itemCount").asInt(-1) != EXPECTED_ITEM_COUNT
                    || !rows.isArray() || rows.size() != EXPECTED_ITEM_COUNT) {
                throw new IllegalStateException("Original equipment source must contain exactly "
                        + EXPECTED_ITEM_COUNT + " item definitions.");
            }

            Map<Integer, EquipmentItem> indexed = new LinkedHashMap<>();
            for (JsonNode row : rows) {
                int configId = row.path("configId").asInt(0);
                int itemType = row.path("itemType").asInt(0);
                JsonNode attributes = row.path("attributes");
                if (configId <= 0 || !EQUIPMENT_TYPES.contains(itemType)
                        || !row.path("name").isTextual() || row.path("name").asText().isBlank()
                        || !attributes.isArray()) {
                    throw new IllegalStateException("Invalid original equipment item: " + configId);
                }

                List<Attribute> typedAttributes = new ArrayList<>();
                for (JsonNode attribute : attributes) {
                    int attributeId = attribute.path("attributeId").asInt(0);
                    if (attributeId <= 0 || !attribute.path("value").canConvertToInt()) {
                        throw new IllegalStateException("Invalid equipment attribute for item " + configId);
                    }
                    typedAttributes.add(new Attribute(attributeId, attribute.path("value").asInt()));
                }

                EquipmentItem item = new EquipmentItem(configId, row.path("name").asText(),
                        row.path("quality").asInt(), row.path("star").asInt(), itemType,
                        row.path("buttonType").asInt(), row.path("sequence").asInt(),
                        row.path("icon").asInt(), row.path("sellPrice").asInt(), typedAttributes);
                if (indexed.putIfAbsent(configId, item) != null) {
                    throw new IllegalStateException("Duplicate original equipment config ID: " + configId);
                }
            }
            return Collections.unmodifiableMap(indexed);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original APK equipment definitions from "
                    + RESOURCE, ex);
        }
    }

    public List<EquipmentItem> getAll() {
        return List.copyOf(itemsById.values());
    }

    public List<EquipmentItem> getByType(int itemType) {
        if (!EQUIPMENT_TYPES.contains(itemType)) {
            throw new IllegalArgumentException("Unknown original equipment slot type: " + itemType);
        }
        return itemsById.values().stream().filter(item -> item.itemType() == itemType).toList();
    }

    public EquipmentItem get(int configId) {
        EquipmentItem item = itemsById.get(configId);
        if (item == null) throw new IllegalArgumentException("Unknown original equipment config ID: " + configId);
        return item;
    }

    public int size() {
        return itemsById.size();
    }

    public record Attribute(int attributeId, int value) { }

    /** Một bậc hiệu ứng bộ trang bị chuẩn TAB_EquipSuite_1.lua (2 món +HP%, 3 món +Công%, 4 món +HP%). */
    public record SuiteTier(int quality, int star, int twoPieceHpBps, int threePieceAtkBps, int fourPieceHpBps) { }

    /** Một mốc bộ trang bị đang được kích hoạt trên tướng (chuẩn UITipsEquip.lua:422-526). */
    public record ActiveSuiteLine(int pieceCount, int quality, int star, int attrId, int valueBps) { }

    private static final List<SuiteTier> EQUIP_SUITES = List.of(
            new SuiteTier(3, 3, 200, 300, 100),
            new SuiteTier(4, 1, 400, 500, 200),
            new SuiteTier(4, 2, 500, 700, 400),
            new SuiteTier(4, 3, 700, 900, 400),
            new SuiteTier(4, 4, 800, 1100, 500),
            new SuiteTier(5, 1, 1000, 1300, 500),
            new SuiteTier(5, 2, 1100, 1500, 600),
            new SuiteTier(5, 3, 1200, 1700, 700),
            new SuiteTier(5, 4, 1400, 1900, 700),
            new SuiteTier(5, 5, 1500, 2000, 800),
            new SuiteTier(6, 6, 1600, 2100, 800)
    );

    public static SuiteTier suiteTierFor(int quality, int star) {
        if (quality >= 6) return EQUIP_SUITES.get(EQUIP_SUITES.size() - 1);
        for (SuiteTier st : EQUIP_SUITES) {
            if (st.quality() == quality && st.star() == star) return st;
        }
        return null;
    }

    /**
     * Tính các mốc hiệu ứng bộ trang bị 2/3/4 món đang kích hoạt chuẩn APK (TAB_EquipSuite + UITipsEquip.lua:422-526):
     * lọc trang bị đủ chuẩn bộ (Quality >= 4 hoặc Quality == 3 && Star >= 3), sắp xếp giảm dần theo (Quality, Star),
     * mốc (i+1) món dùng đúng chỉ số bộ của trang bị đứng thứ (i+1) (nút thắt cao nhất của cụm i+1 món).
     */
    public static List<ActiveSuiteLine> computeActiveSuiteLines(List<EquipmentItem> equippedItems) {
        if (equippedItems == null || equippedItems.size() < 2) return List.of();
        List<EquipmentItem> eligible = equippedItems.stream()
                .filter(it -> it != null && (it.quality() >= 4 || (it.quality() == 3 && it.star() >= 3)))
                .sorted(java.util.Comparator.comparingInt(EquipmentItem::quality).reversed()
                        .thenComparing(java.util.Comparator.comparingInt(EquipmentItem::star).reversed()))
                .toList();
        if (eligible.size() < 2) return List.of();
        List<ActiveSuiteLine> lines = new ArrayList<>(3);
        for (int i = 1; i <= 3 && i < eligible.size(); i++) {
            EquipmentItem bottleneck = eligible.get(i);
            SuiteTier tier = suiteTierFor(bottleneck.quality(), bottleneck.star());
            if (tier == null) continue;
            int pieceCount = i + 1;
            int attrId = (pieceCount == 3) ? 11 : 10; // 2 & 4 món: HP% (10), 3 món: Công% (11)
            int val = switch (pieceCount) {
                case 2 -> tier.twoPieceHpBps();
                case 3 -> tier.threePieceAtkBps();
                default -> tier.fourPieceHpBps();
            };
            lines.add(new ActiveSuiteLine(pieceCount, bottleneck.quality(), bottleneck.star(), attrId, val));
        }
        return List.copyOf(lines);
    }

    public static String qualityTierName(int quality) {
        return switch (quality) {
            case 3 -> "Tím";
            case 4 -> "Cam";
            case 5 -> "Đỏ";
            case 6 -> "Vàng";
            default -> "Phẩm " + quality;
        };
    }

    public record EquipmentItem(int configId, String name, int quality, int star, int itemType,
                                int buttonType, int sequence, int icon, int sellPrice,
                                List<Attribute> attributes) {
        public EquipmentItem {
            attributes = List.copyOf(attributes);
        }
    }
}
