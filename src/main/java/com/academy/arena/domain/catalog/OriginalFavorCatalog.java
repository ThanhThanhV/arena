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

/** G11 — Catalog Hảo Cảm Anh Hùng gốc (TAB_HeroFavorLv / Item / Gift + TAB_PlayerFavorLv). */
@Component
public class OriginalFavorCatalog {

    public record HeroFavorLevelDef(int level, int needFavour, String title, int dropId) { }

    public record FavorGiftItemDef(
            int itemId,
            String name,
            int icon,
            int quality,
            int favour,
            int charm,
            int type,
            int showType,
            String tierLabel,
            List<int[]> attributes,
            int needFavorLevel
    ) { }

    public record PlayerFavorLevelDef(int level, int needCharm, List<int[]> attributes, List<int[]> extraAttributes) { }

    private final List<HeroFavorLevelDef> heroLevels;
    private final Map<Integer, HeroFavorLevelDef> heroLevelByLv;
    private final List<FavorGiftItemDef> giftItems;
    private final Map<Integer, FavorGiftItemDef> giftByItemId;
    private final Map<Long, List<String>> heroDialogues;
    private final List<PlayerFavorLevelDef> playerLevels;

    public OriginalFavorCatalog(ObjectMapper mapper) {
        ClassPathResource res = new ClassPathResource("static/classic/data/original-favor.json");
        JsonNode root;
        try (InputStream in = res.getInputStream()) {
            root = mapper.readTree(in);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được static/classic/data/original-favor.json", ex);
        }

        List<HeroFavorLevelDef> hLv = new ArrayList<>();
        Map<Integer, HeroFavorLevelDef> hLvMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("heroLevels")) {
            HeroFavorLevelDef d = new HeroFavorLevelDef(
                    n.path("level").asInt(),
                    n.path("needFavour").asInt(),
                    n.path("title").asText(""),
                    n.path("dropId").asInt(0)
            );
            hLv.add(d);
            hLvMap.put(d.level(), d);
        }
        this.heroLevels = List.copyOf(hLv);
        this.heroLevelByLv = Collections.unmodifiableMap(hLvMap);

        List<FavorGiftItemDef> gList = new ArrayList<>();
        Map<Integer, FavorGiftItemDef> gMap = new LinkedHashMap<>();
        for (JsonNode n : root.path("giftItems")) {
            List<int[]> attrs = parseIntPairs(n.path("attributes"));
            FavorGiftItemDef g = new FavorGiftItemDef(
                    n.path("itemId").asInt(),
                    n.path("name").asText(""),
                    n.path("icon").asInt(),
                    n.path("quality").asInt(2),
                    n.path("favour").asInt(5),
                    n.path("charm").asInt(5),
                    n.path("type").asInt(1),
                    n.path("showType").asInt(1),
                    n.path("tierLabel").asText("Cơ bản"),
                    List.copyOf(attrs),
                    n.path("needFavorLevel").asInt(1)
            );
            gList.add(g);
            gMap.put(g.itemId(), g);
        }
        this.giftItems = List.copyOf(gList);
        this.giftByItemId = Collections.unmodifiableMap(gMap);

        Map<Long, List<String>> dlgMap = new LinkedHashMap<>();
        var fields = root.path("heroDialogues").fields();
        while (fields.hasNext()) {
            var e = fields.next();
            try {
                long hid = Long.parseLong(e.getKey());
                List<String> lines = new ArrayList<>();
                for (JsonNode l : e.getValue().path("lines")) {
                    String s = l.asText("").trim();
                    if (!s.isBlank()) lines.add(s);
                }
                dlgMap.put(hid, List.copyOf(lines));
            } catch (NumberFormatException ignored) { }
        }
        this.heroDialogues = Collections.unmodifiableMap(dlgMap);

        List<PlayerFavorLevelDef> pList = new ArrayList<>();
        for (JsonNode n : root.path("playerLevels")) {
            pList.add(new PlayerFavorLevelDef(
                    n.path("level").asInt(),
                    n.path("needCharm").asInt(),
                    List.copyOf(parseIntPairs(n.path("attributes"))),
                    List.copyOf(parseIntPairs(n.path("extraAttributes")))
            ));
        }
        this.playerLevels = List.copyOf(pList);
    }

    private static List<int[]> parseIntPairs(JsonNode arr) {
        List<int[]> out = new ArrayList<>();
        if (arr == null || !arr.isArray()) return out;
        for (JsonNode p : arr) {
            if (p.isArray() && p.size() >= 2) {
                out.add(new int[]{p.get(0).asInt(), p.get(1).asInt()});
            }
        }
        return out;
    }

    public List<HeroFavorLevelDef> getHeroLevels() { return heroLevels; }
    public HeroFavorLevelDef getHeroLevel(int lv) { return heroLevelByLv.get(lv); }
    public List<FavorGiftItemDef> getGiftItems() { return giftItems; }
    public FavorGiftItemDef getGiftItem(int itemId) { return giftByItemId.get(itemId); }
    public List<String> getDialogues(long originalHeroId) { return heroDialogues.getOrDefault(originalHeroId, List.of()); }
    public List<PlayerFavorLevelDef> getPlayerLevels() { return playerLevels; }

    public int resolveHeroFavorLevel(int favourExp) {
        int lv = 1;
        for (HeroFavorLevelDef d : heroLevels) {
            if (d.needFavour() > 0 && favourExp >= d.needFavour()) {
                lv = Math.min(heroLevels.size(), d.level() + 1);
            }
        }
        return lv;
    }

    public int resolvePlayerCharmLevel(long totalCharm) {
        long rem = totalCharm;
        int lv = 0;
        for (PlayerFavorLevelDef d : playerLevels) {
            if (d.needCharm() <= 0 || rem < d.needCharm()) break;
            rem -= d.needCharm();
            lv = d.level();
        }
        return lv;
    }

    /** Luật 96 #2: Cộng dồn toàn bộ thuộc tính Mị Lực (cơ bản + mốc phụ mỗi 10 cấp extraAttributes). */
    public Map<Integer, Long> computePlayerCharmAttrMap(int playerCharmLevel) {
        Map<Integer, Long> acc = new LinkedHashMap<>();
        for (PlayerFavorLevelDef d : playerLevels) {
            if (d.level() > playerCharmLevel) break;
            for (int[] a : d.attributes()) {
                if (a.length >= 2 && a[0] > 0 && a[1] != 0) acc.merge(a[0], (long) a[1], Long::sum);
            }
            for (int[] a : d.extraAttributes()) {
                if (a.length >= 2 && a[0] > 0 && a[1] != 0) acc.merge(a[0], (long) a[1], Long::sum);
            }
        }
        return acc;
    }

    public long[] computePlayerCharmAura(int playerCharmLevel) {
        Map<Integer, Long> acc = computePlayerCharmAttrMap(playerCharmLevel);
        long hp = acc.getOrDefault(6, 0L) + acc.getOrDefault(2, 0L);
        long atk = acc.getOrDefault(7, 0L) + acc.getOrDefault(3, 0L);
        return new long[]{hp, atk};
    }
}
