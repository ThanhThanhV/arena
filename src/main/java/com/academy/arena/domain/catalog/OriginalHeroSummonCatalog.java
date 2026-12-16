package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Exact banner, cost, pity and weighted-drop definitions extracted from the original APK tables. */
@Component
public class OriginalHeroSummonCatalog {

    private final JsonNode root;

    public OriginalHeroSummonCatalog(
            ObjectMapper mapper, ResourceLoader resourceLoader, OriginalHeroCatalog heroCatalog) {
        try (InputStream input = resourceLoader.getResource(
                "classpath:static/classic/data/original-hero-summon.json").getInputStream()) {
            this.root = mapper.readTree(input);
            validate(heroCatalog);
        } catch (Exception ex) {
            throw new IllegalStateException("Cannot load original hero summon tables", ex);
        }
    }

    private void validate(OriginalHeroCatalog heroCatalog) {
        JsonNode banners = root.path("banners");
        JsonNode pools = root.path("dropPools");
        if (root.path("schemaVersion").asInt() != 1 || !banners.isArray() || banners.size() != 6
                || !pools.isObject() || !root.path("pityLevels").isArray()
                || root.path("pityLevels").size() != 140) {
            throw new IllegalStateException("Invalid original summon catalog structure");
        }

        Set<Long> referencedDropIds = new HashSet<>();
        for (JsonNode banner : banners) {
            addDropId(referencedDropIds, banner.path("firstFreeDropId"));
            addDropId(referencedDropIds, banner.path("dailyFreeDropId"));
            addDropId(referencedDropIds, banner.path("firstPaidDropId"));
            JsonNode dropIds = banner.path("dropIds");
            if (!dropIds.isArray() || dropIds.isEmpty()) {
                throw new IllegalStateException("Summon banner has no source drop pool: " + banner.path("id"));
            }
            dropIds.forEach(id -> addDropId(referencedDropIds, id));
        }
        root.path("luckyRewards").forEach(reward -> addDropId(referencedDropIds, reward.path("dropId")));

        for (Long dropId : referencedDropIds) {
            JsonNode rows = pools.path(String.valueOf(dropId));
            if (!rows.isArray() || rows.isEmpty()) {
                throw new IllegalStateException("Missing source drop rows for DropID " + dropId);
            }
            long totalWeight = 0;
            for (JsonNode row : rows) {
                long weight = row.path("weight").asLong(0);
                long itemId = row.path("itemId").asLong(0);
                int type = row.path("type").asInt(0);
                if (weight <= 0 || itemId <= 0 || row.path("min").asInt(0) <= 0
                        || row.path("max").asInt(0) < row.path("min").asInt(0)) {
                    throw new IllegalStateException("Invalid weighted drop row in DropID " + dropId);
                }
                if (type == 1) heroCatalog.getHero(itemId);
                totalWeight += weight;
            }
            if (totalWeight <= 0) {
                throw new IllegalStateException("Empty weighted drop total for DropID " + dropId);
            }
        }
    }

    private static void addDropId(Set<Long> target, JsonNode value) {
        if (!value.isMissingNode() && !value.isNull() && value.asLong(0) > 0) {
            target.add(value.asLong());
        }
    }

    public JsonNode getSourceData() {
        return root.deepCopy();
    }

    public List<JsonNode> getBanners() {
        List<JsonNode> result = new ArrayList<>();
        root.path("banners").forEach(result::add);
        return List.copyOf(result);
    }

    public JsonNode getBanner(long id) {
        for (JsonNode banner : root.path("banners")) {
            if (banner.path("id").asLong(-1) == id) return banner;
        }
        throw new IllegalArgumentException("Unknown original summon banner: " + id);
    }

    public List<JsonNode> getDropPool(long dropId) {
        JsonNode rows = root.path("dropPools").path(String.valueOf(dropId));
        if (!rows.isArray()) throw new IllegalArgumentException("Unknown original DropID: " + dropId);
        List<JsonNode> result = new ArrayList<>();
        rows.forEach(result::add);
        return List.copyOf(result);
    }

    public long getDropPoolTotalWeight(long dropId) {
        return getDropPool(dropId).stream().mapToLong(row -> row.path("weight").asLong()).sum();
    }

    public int getDropPoolHeroCount(long dropId) {
        return (int) getDropPool(dropId).stream().filter(row -> row.path("type").asInt() == 1)
                .map(row -> row.path("itemId").asLong()).distinct().count();
    }

    public JsonNode getLuckyRewards() { return root.path("luckyRewards").deepCopy(); }
    public JsonNode getPityLevels() { return root.path("pityLevels").deepCopy(); }
    public JsonNode getHeroDisplayOdds() { return root.path("heroDisplayOdds").deepCopy(); }
}
