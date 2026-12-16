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

    public record EquipmentItem(int configId, String name, int quality, int star, int itemType,
                                int buttonType, int sequence, int icon, int sellPrice,
                                List<Attribute> attributes) {
        public EquipmentItem {
            attributes = List.copyOf(attributes);
        }
    }
}
