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
 * C7 — Catalog Tầm Bảo gốc (UILucky / TAB_Turntable + TAB_Turnbox) đọc từ {@code original-turntable.json}.
 */
@Component
public class OriginalLuckyCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-turntable.json";
    public static final int TYPE_NORMAL = 1;
    public static final int TYPE_PREMIUM = 2;

    public record SpinOption(int times, int itemId, int cost) { }

    public record MilestoneDef(int index, int points, int dropId) { }

    public record LevelDropGroup(int minLv, int maxLv, int dropId) { }

    public record SlotDef(int id, int type, int slot, int rewardType, List<LevelDropGroup> groups, int weight) {
        public int dropIdForLevel(int playerLevel) {
            if (groups.isEmpty()) return 0;
            for (LevelDropGroup g : groups) {
                if (playerLevel >= g.minLv() && playerLevel <= g.maxLv()) {
                    return g.dropId();
                }
            }
            return groups.get(groups.size() - 1).dropId();
        }
    }

    public record TurnboxDef(
            int type,
            List<SpinOption> spins,
            int pointPerSpin,
            List<MilestoneDef> milestones,
            int luckyShopItemId,
            int luckyShopCount,
            String probabilityText,
            int refreshCooldownSeconds,
            int paidRefreshGemCost
    ) { }

    private final Map<Integer, TurnboxDef> boxes;
    private final Map<Integer, List<SlotDef>> slotsByType;

    public OriginalLuckyCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        Resource resource = resourceLoader.getResource(RESOURCE);
        try (var in = resource.getInputStream()) {
            JsonNode root = mapper.readTree(in);
            Map<Integer, TurnboxDef> boxMap = new LinkedHashMap<>();
            for (JsonNode b : root.path("turnboxes")) {
                int type = b.path("type").asInt(0);
                if (type <= 0) continue;
                List<SpinOption> spins = new ArrayList<>();
                for (JsonNode s : b.path("spins")) {
                    spins.add(new SpinOption(s.path("times").asInt(1), s.path("itemId").asInt(1004), s.path("cost").asInt(1)));
                }
                List<MilestoneDef> ms = new ArrayList<>();
                int idx = 0;
                for (JsonNode m : b.path("milestones")) {
                    ms.add(new MilestoneDef(idx++, m.path("points").asInt(100), m.path("dropId").asInt(0)));
                }
                JsonNode bonus = b.path("luckyShopBonus");
                boxMap.put(type, new TurnboxDef(
                        type,
                        List.copyOf(spins),
                        b.path("pointPerSpin").asInt(10),
                        List.copyOf(ms),
                        bonus.path("itemId").asInt(8017),
                        bonus.path("count").asInt(10),
                        b.path("probabilityText").asText(""),
                        b.path("refreshCooldownSeconds").asInt(10800),
                        b.path("paidRefreshGemCost").asInt(50)
                ));
            }

            Map<Integer, List<SlotDef>> slotMap = new LinkedHashMap<>();
            for (JsonNode sl : root.path("slots")) {
                int type = sl.path("type").asInt(0);
                if (type <= 0) continue;
                List<LevelDropGroup> groups = new ArrayList<>();
                for (JsonNode g : sl.path("groups")) {
                    groups.add(new LevelDropGroup(g.path("minLv").asInt(1), g.path("maxLv").asInt(999), g.path("dropId").asInt(0)));
                }
                SlotDef def = new SlotDef(
                        sl.path("id").asInt(0),
                        type,
                        sl.path("slot").asInt(1),
                        sl.path("rewardType").asInt(2),
                        List.copyOf(groups),
                        Math.max(1, sl.path("weight").asInt(1))
                );
                slotMap.computeIfAbsent(type, k -> new ArrayList<>()).add(def);
            }
            Map<Integer, List<SlotDef>> frozenSlots = new LinkedHashMap<>();
            slotMap.forEach((k, v) -> frozenSlots.put(k, List.copyOf(v)));

            this.boxes = Collections.unmodifiableMap(boxMap);
            this.slotsByType = Collections.unmodifiableMap(frozenSlots);
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot load original turntable catalog from " + RESOURCE, ex);
        }
    }

    public TurnboxDef getBox(int type) {
        TurnboxDef b = boxes.get(type);
        if (b == null) throw new IllegalArgumentException("Loại vòng quay không hợp lệ: " + type);
        return b;
    }

    public List<SlotDef> getSlots(int type) {
        return slotsByType.getOrDefault(type, List.of());
    }

    public int boxCount() {
        return boxes.size();
    }

    public int totalSlotCount() {
        return slotsByType.values().stream().mapToInt(List::size).sum();
    }
}
