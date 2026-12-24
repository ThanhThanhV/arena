package com.academy.arena.domain.catalog;

import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Năm sự kiện quay thưởng: Xem Bói (TAB_ActivityLottery), Luân Hồi (TAB_ActivityHeroExchange), Lật Thẻ (TAB_ActivityHeartenCard),
 * Lật Trứng và Cầu Nguyện. Phần bảng gốc nằm ở original-events.json.gz, giá và quà tự đặt ở event-play.json.
 */
@Component
public class EventPlayCatalog {

    /** Món bán bằng Kim Cương để chơi sự kiện, limit theo ngày. */
    public record Goods(int item, int price, int limit, int level) { }

    /** type 1: quà theo drop; 2: thắp thêm vài ô quà; 3: giải lớn. */
    public record Cell(int type, int weight, int drop) { }

    /** Số ô quà được thắp thêm và điểm cộng khi dừng ở ô cell (đánh số từ 1). */
    public record Times(int cell, int times, int weight, int score) { }

    public record Turntable(int level, List<Cell> cells, List<Times> times, int item, int box, int step, int boxScore) { }

    /** units[s − 5]: số bản thể quy đổi đã dùng để lên tới sao s. */
    public record HeroValue(int value, int[] units) {
        public int worth(int stars) { return value * (1 + units[Math.max(0, Math.min(units.length - 1, stars - 5))]); }
    }

    public record HeroChange(int level, int item, int min, int targets, int maxStar, List<Long> pool, Map<Long, HeroValue> heroes) { }

    /** prizes[0..3]: quà của bốn kiểu ghép; combos: ba thẻ đã xếp tăng dần → kiểu 1–4. */
    public record Cards(int level, int price, int boards, int refreshPrice, int refreshes, List<List<Integer>> moulds, Map<List<Integer>, Integer> combos, List<List<ItemStack>> prizes) { }

    public record Egg(int level, int price, int rounds, List<ItemStack> grand, List<ItemStack> tiles) { }

    /** Tỉ lệ tính trên 10000. */
    public record Wish(int level, int price, int featured, int fiveEvery, int heroEvery, int five, int four, int featuredShare, List<Long> heroes) { }

    private final Map<Integer, Goods> shop = new LinkedHashMap<>();
    private final Turntable turntable;
    private final HeroChange heroChange;
    private final Cards cards;
    private final Egg egg;
    private final Wish wish;

    public EventPlayCatalog(ObjectMapper mapper) {
        JsonNode src = OriginalMonsterBook.read(mapper, "original-events.json.gz");
        JsonNode cfg = OriginalMonsterBook.read(mapper, "event-play.json");
        cfg.path("shop").forEach(n -> shop.put(n.path("item").asInt(), new Goods(n.path("item").asInt(), n.path("price").asInt(), n.path("limit").asInt(), n.path("level").asInt())));

        JsonNode t = src.path("turntable");
        List<Cell> cells = new ArrayList<>();
        t.path("cells").forEach(c -> cells.add(new Cell(c.get(0).asInt(), c.get(1).asInt(), c.get(2).asInt())));
        List<Times> times = new ArrayList<>();
        t.path("times").forEach(c -> times.add(new Times(c.get(0).asInt(), c.get(1).asInt(), c.get(2).asInt(), c.get(3).asInt())));
        turntable = new Turntable(cfg.path("turntable").path("level").asInt(), List.copyOf(cells), List.copyOf(times), t.path("item").asInt(), t.path("box").asInt(), t.path("step").asInt(), t.path("boxScore").asInt());

        JsonNode h = src.path("heroChange");
        JsonNode hc = cfg.path("heroChange");
        Map<Long, HeroValue> heroes = new HashMap<>();
        List<Long> pool = new ArrayList<>();
        h.path("heroes").fields().forEachRemaining(e -> {
            int[] units = new int[e.getValue().get(1).size()];
            Arrays.setAll(units, i -> e.getValue().get(1).get(i).asInt());
            heroes.put(Long.valueOf(e.getKey()), new HeroValue(e.getValue().get(0).asInt(), units));
            if (e.getValue().get(0).asInt() >= hc.path("minValue").asInt()) pool.add(Long.valueOf(e.getKey()));
        });
        pool.sort(null);
        heroChange = new HeroChange(hc.path("level").asInt(), h.path("item").asInt(), h.path("min").asInt(), hc.path("targets").asInt(), hc.path("maxStar").asInt(), List.copyOf(pool), Map.copyOf(heroes));

        JsonNode c = cfg.path("cards");
        List<List<Integer>> moulds = new ArrayList<>();
        src.path("cards").path("moulds").forEach(m -> moulds.add(OriginalMonsterBook.ints(m.get(0))));
        Map<List<Integer>, Integer> combos = new HashMap<>();
        src.path("cards").path("prizes").forEach(p -> combos.put(OriginalMonsterBook.ints(p.get(0)), p.get(1).asInt()));
        List<List<ItemStack>> prizes = new ArrayList<>();
        c.path("prizes").forEach(p -> prizes.add(EventStoreCatalog.stacks(p)));
        cards = new Cards(c.path("level").asInt(), c.path("price").asInt(), c.path("boards").asInt(), c.path("refreshPrice").asInt(), c.path("refreshes").asInt(), List.copyOf(moulds), Map.copyOf(combos), List.copyOf(prizes));

        JsonNode g = cfg.path("egg");
        List<ItemStack> tiles = new ArrayList<>();
        g.path("tiles").forEach(n -> { for (int i = 0; i < n.get(0).asInt(); i++) tiles.add(new ItemStack(n.get(1).asInt(), n.get(2).asLong())); });
        egg = new Egg(g.path("level").asInt(), g.path("price").asInt(), g.path("rounds").asInt(), EventStoreCatalog.stacks(g.path("grand")), List.copyOf(tiles));

        JsonNode w = cfg.path("wish");
        List<Long> featured = new ArrayList<>();
        w.path("heroes").forEach(n -> featured.add(n.asLong()));
        wish = new Wish(w.path("level").asInt(), w.path("price").asInt(), w.path("featured").asInt(), w.path("fiveEvery").asInt(), w.path("heroEvery").asInt(),
                w.path("rates").path("five").asInt(), w.path("rates").path("four").asInt(), w.path("rates").path("featuredShare").asInt(), List.copyOf(featured));
    }

    public Map<Integer, Goods> shop() { return shop; }
    public Turntable turntable() { return turntable; }
    public HeroChange heroChange() { return heroChange; }
    public Cards cards() { return cards; }
    public Egg egg() { return egg; }
    public Wish wish() { return wish; }
}
