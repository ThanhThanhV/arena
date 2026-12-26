package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.InputStream;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Dữ liệu Triệu Hồi Hệ / Chuyển đổi / Tiệm hệ trích trực tiếp từ APK:
 * TAB_ProphetCrystal, TAB_ProphetExchange, TAB_ActivityHeroExchange.
 */
@Component
public class OriginalFactionSummonCatalog {

    public record CrystalSpec(
            int id,
            List<Integer> races,
            long dropId,
            int ensurePulls,
            long ensureDropId,
            int costItemId,
            int costCount,
            List<Long> fourStarHeroIds,
            List<Long> fiveStarHeroIds
    ) {
    }

    public record ExchangeCandidate(long originalHeroId, int weight) {
    }

    public record ExchangeGroup(
            int id,
            int race,
            int star,
            int costItemId,
            int costCount,
            List<ExchangeCandidate> candidates
    ) {
    }

    public record ShopEntry(int id, long originalHeroId, int costCards) {
    }

    private final Map<Integer, CrystalSpec> crystalsById = new LinkedHashMap<>();
    private final Map<String, ExchangeGroup> exchangesByRaceStar = new LinkedHashMap<>();
    private final Map<Long, ShopEntry> shopByHeroId = new LinkedHashMap<>();

    public OriginalFactionSummonCatalog(
            ObjectMapper mapper,
            ResourceLoader resourceLoader,
            OriginalHeroCatalog heroCatalog) {
        try (InputStream in = resourceLoader
                .getResource("classpath:static/classic/data/original-faction-summon.json")
                .getInputStream()) {
            JsonNode root = mapper.readTree(in);
            if (root.path("schemaVersion").asInt() != 1) {
                throw new IllegalStateException("Invalid original-faction-summon.json schema");
            }
            for (JsonNode c : root.path("crystals")) {
                List<Integer> races = new ArrayList<>();
                c.path("races").forEach(r -> races.add(r.asInt()));
                List<Long> four = new ArrayList<>();
                c.path("fourStarHeroIds").forEach(h -> {
                    long id = h.asLong();
                    heroCatalog.getHero(id);
                    four.add(id);
                });
                List<Long> five = new ArrayList<>();
                c.path("fiveStarHeroIds").forEach(h -> {
                    long id = h.asLong();
                    heroCatalog.getHero(id);
                    five.add(id);
                });
                if (four.isEmpty() || five.isEmpty()) {
                    throw new IllegalStateException("Empty hero pool in crystal " + c.path("id").asInt());
                }
                CrystalSpec spec = new CrystalSpec(
                        c.path("id").asInt(),
                        List.copyOf(races),
                        c.path("dropId").asLong(),
                        c.path("ensurePulls").asInt(),
                        c.path("ensureDropId").asLong(),
                        c.path("costItemId").asInt(),
                        c.path("costCount").asInt(1),
                        List.copyOf(four),
                        List.copyOf(five)
                );
                crystalsById.put(spec.id(), spec);
            }
            for (JsonNode e : root.path("exchanges")) {
                List<ExchangeCandidate> candidates = new ArrayList<>();
                for (JsonNode cand : e.path("candidates")) {
                    long hid = cand.path("originalHeroId").asLong();
                    int w = cand.path("weight").asInt();
                    heroCatalog.getHero(hid);
                    if (w <= 0) throw new IllegalStateException("Invalid weight in TAB_ProphetExchange");
                    candidates.add(new ExchangeCandidate(hid, w));
                }
                ExchangeGroup grp = new ExchangeGroup(
                        e.path("id").asInt(),
                        e.path("race").asInt(),
                        e.path("star").asInt(),
                        e.path("costItemId").asInt(),
                        e.path("costCount").asInt(),
                        List.copyOf(candidates)
                );
                exchangesByRaceStar.put(grp.race() + ":" + grp.star(), grp);
            }
            for (JsonNode s : root.path("shopEntries")) {
                long hid = s.path("originalHeroId").asLong();
                int cost = s.path("costCards").asInt();
                heroCatalog.getHero(hid);
                if (cost <= 0) throw new IllegalStateException("Invalid cost in TAB_ActivityHeroExchange");
                shopByHeroId.put(hid, new ShopEntry(s.path("id").asInt(), hid, cost));
            }
            // 64 dòng TAB_ActivityHeroExchange + Naruto (QUY ƯỚC Q81) + Roronoa Zoro (11515)
            if (crystalsById.size() != 4 || exchangesByRaceStar.size() != 6 || shopByHeroId.size() != 66) {
                throw new IllegalStateException("Unexpected original faction summon counts: crystals="
                        + crystalsById.size() + " exchanges=" + exchangesByRaceStar.size() + " shop=" + shopByHeroId.size());
            }
        } catch (Exception ex) {
            throw new IllegalStateException("Cannot load original-faction-summon.json", ex);
        }
    }

    public List<CrystalSpec> getCrystals() {
        return List.copyOf(crystalsById.values());
    }

    public CrystalSpec getCrystal(int id) {
        CrystalSpec spec = crystalsById.get(id);
        if (spec == null) throw new IllegalArgumentException("Nhóm Triệu Hồi Hệ không hợp lệ: " + id);
        return spec;
    }

    public ExchangeGroup findExchangeGroup(int race, int star) {
        return exchangesByRaceStar.get(race + ":" + star);
    }

    public List<ShopEntry> getShopEntries() {
        return List.copyOf(shopByHeroId.values());
    }

    public ShopEntry getShopEntry(long originalHeroId) {
        ShopEntry entry = shopByHeroId.get(originalHeroId);
        if (entry == null) throw new IllegalArgumentException("Tướng không có trong Tiệm Hệ APK: " + originalHeroId);
        return entry;
    }
}
