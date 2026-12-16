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

/**
 * Catalog Điện Anh Linh đọc từ {@code static/classic/data/original-hero-upload.json}
 * (trích từ {@code TAB_HeroSoul}, {@code TAB_HeroSoulReward}, {@code TAB_Drop} 58001–58017 và {@code TAB_GlobleValue}).
 */
@Component
public class OriginalHeroUploadCatalog {

    public record ItemPair(int itemId, int count) { }

    public record DropRowDef(int groupId, int dropType, int itemId, int min, int max, int weight) { }

    public record SoulDef(
            int id,
            long heroId,
            int score,
            List<ItemPair> sendBack,
            List<ItemPair> rebornCost,
            String dialogue
    ) { }

    public record TierDef(
            int id,
            int minScore,
            int maxScore,
            int dropId,
            int picId,
            List<ItemPair> firstDrop,
            List<DropRowDef> dailyDrops
    ) { }

    private final int openLevel;
    private final int minStar;
    private final int baseSlots;
    private final Map<Long, SoulDef> soulsByHeroId;
    private final List<TierDef> tiers;
    private final Map<Integer, TierDef> tiersById;

    public OriginalHeroUploadCatalog(ObjectMapper mapper) {
        try (InputStream is = new ClassPathResource("static/classic/data/original-hero-upload.json").getInputStream()) {
            JsonNode root = mapper.readTree(is);
            this.openLevel = root.path("openLevel").asInt(110);
            this.minStar = root.path("minStar").asInt(5);
            this.baseSlots = root.path("baseSlots").asInt(10);

            Map<Long, SoulDef> sMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("souls")) {
                SoulDef s = new SoulDef(
                        n.path("id").asInt(),
                        n.path("heroId").asLong(),
                        n.path("score").asInt(50),
                        readPairs(n.path("sendBack")),
                        readPairs(n.path("rebornCost")),
                        n.path("dialogue").asText("")
                );
                sMap.put(s.heroId(), s);
            }
            this.soulsByHeroId = Collections.unmodifiableMap(sMap);

            List<TierDef> tList = new ArrayList<>();
            Map<Integer, TierDef> tMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("tiers")) {
                List<DropRowDef> drops = new ArrayList<>();
                for (JsonNode d : n.path("dailyDrops")) {
                    drops.add(new DropRowDef(
                            d.path("groupId").asInt(1),
                            d.path("dropType").asInt(2),
                            d.path("itemId").asInt(),
                            d.path("min").asInt(1),
                            d.path("max").asInt(1),
                            d.path("weight").asInt(10000)
                    ));
                }
                TierDef t = new TierDef(
                        n.path("id").asInt(),
                        n.path("minScore").asInt(),
                        n.path("maxScore").asInt(),
                        n.path("dropId").asInt(),
                        n.path("picId").asInt(1),
                        readPairs(n.path("firstDrop")),
                        Collections.unmodifiableList(drops)
                );
                tList.add(t);
                tMap.put(t.id(), t);
            }
            this.tiers = Collections.unmodifiableList(tList);
            this.tiersById = Collections.unmodifiableMap(tMap);
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được original-hero-upload.json", e);
        }
    }

    private static List<ItemPair> readPairs(JsonNode arr) {
        List<ItemPair> out = new ArrayList<>();
        if (arr != null && arr.isArray()) {
            for (JsonNode p : arr) {
                if (p.isArray() && p.size() >= 2) {
                    out.add(new ItemPair(p.get(0).asInt(), p.get(1).asInt()));
                }
            }
        }
        return Collections.unmodifiableList(out);
    }

    public int openLevel() { return openLevel; }
    public int minStar() { return minStar; }
    public int baseSlots() { return baseSlots; }

    public SoulDef soulForHero(long heroId) {
        return soulsByHeroId.get(heroId);
    }

    public int scoreForHero(long heroId, int stars) {
        SoulDef s = soulsByHeroId.get(heroId);
        int base = s != null ? s.score() : 50;
        int extraStars = Math.max(0, stars - 5);
        return base + extraStars * 25;
    }

    public int rebornGemCost(long heroId) {
        SoulDef s = soulsByHeroId.get(heroId);
        if (s != null) {
            for (ItemPair p : s.rebornCost()) {
                if (p.itemId() == 8002) return p.count();
            }
        }
        return 30;
    }

    public List<TierDef> tiers() { return tiers; }

    public TierDef tierById(int id) { return tiersById.get(id); }

    public TierDef tierForScore(int totalScore) {
        if (totalScore <= 0 || tiers.isEmpty()) return null;
        TierDef best = tiers.get(0);
        for (TierDef t : tiers) {
            if (totalScore >= t.minScore()) {
                best = t;
            }
        }
        return best;
    }
}
