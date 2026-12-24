package com.academy.arena.domain.catalog;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog.MonsterSpawn;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/** Sự kiện có đủ số liệu trong APK: Mạnh Hơn (TAB_ExtraGift), Huấn Luyện Cực Hạn (TAB_ExtremeTraining), Rút 1000 (TAB_Thousand). */
@Component
public class OriginalEventCatalog {

    /** level 0 là gói miễn phí, nhận lại vào các giờ {@code hours}. */
    public record Gift(int level, List<ItemStack> items, int price, int original, boolean rare, List<Integer> hours) { }

    public record GiftGroup(int type, String name, int level, int icon, Gift free, List<Gift> gifts) { }

    /** start, end: giờ tính từ lúc sự kiện mở. */
    public record Chapter(String name, List<List<MonsterSpawn>> bosses, List<Integer> show, List<Long> pictures, List<Integer> drops, int start, int end, int ground) { }

    public record Pool(int fiveStar, int rest) { }

    public record Round(int level, List<Pool> pools) { }

    private final OriginalMonsterBook book;
    private final int giftLevel;
    private final int trainingLevel;
    private final int thousandLevel;
    private final int thousandTotal;
    private final List<GiftGroup> groups = new ArrayList<>();
    private final List<Chapter> chapters = new ArrayList<>();
    private final List<Round> rounds = new ArrayList<>();

    public OriginalEventCatalog(ObjectMapper mapper) {
        JsonNode root = OriginalMonsterBook.read(mapper, "original-events.json.gz");
        book = new OriginalMonsterBook(root);
        giftLevel = root.path("gift").path("level").asInt();
        for (JsonNode g : root.path("gift").path("groups")) {
            Gift free = null;
            List<Gift> gifts = new ArrayList<>();
            for (JsonNode n : g.path("gifts")) {
                List<ItemStack> items = new ArrayList<>();
                n.path("items").forEach(i -> items.add(new ItemStack(i.get(0).asInt(), i.get(1).asLong())));
                Gift x = new Gift(n.path("level").asInt(), List.copyOf(items), n.path("price").asInt(), n.path("original").asInt(), n.path("rare").asInt() == 1, OriginalMonsterBook.ints(n.path("hours")));
                if (x.level() == 0) free = x; else gifts.add(x);
            }
            groups.add(new GiftGroup(g.path("type").asInt(), g.path("name").asText(), g.path("level").asInt(), g.path("icon").asInt(), free, List.copyOf(gifts)));
        }
        JsonNode training = root.path("training");
        trainingLevel = training.path("level").asInt();
        for (JsonNode n : training.path("chapters")) {
            List<List<MonsterSpawn>> bosses = new ArrayList<>();
            n.path("bosses").forEach(b -> bosses.add(OriginalMonsterBook.spawns(b)));
            List<Integer> show = OriginalMonsterBook.ints(n.path("show"));
            chapters.add(new Chapter(n.path("name").asText(), List.copyOf(bosses), show, show.stream().map(m -> root.path("pictures").path(String.valueOf(m)).asLong()).toList(),
                    OriginalMonsterBook.ints(n.path("drops")), n.path("start").asInt(), n.path("end").asInt(), n.path("ground").asInt()));
        }
        JsonNode thousand = root.path("thousand");
        thousandLevel = thousand.path("level").asInt();
        thousandTotal = thousand.path("total").asInt();
        for (JsonNode n : thousand.path("rounds")) {
            List<Pool> pools = new ArrayList<>();
            n.get(1).forEach(p -> pools.add(new Pool(p.get(0).asInt(), p.get(1).asInt())));
            rounds.add(new Round(n.get(0).asInt(), List.copyOf(pools)));
        }
    }

    public OriginalMonsterBook book() { return book; }
    public int giftLevel() { return giftLevel; }
    public int trainingLevel() { return trainingLevel; }
    public int thousandLevel() { return thousandLevel; }
    public int thousandTotal() { return thousandTotal; }
    public List<GiftGroup> groups() { return groups; }
    public List<Chapter> chapters() { return chapters; }
    public List<Round> rounds() { return rounds; }
}
