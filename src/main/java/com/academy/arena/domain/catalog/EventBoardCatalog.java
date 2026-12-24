package com.academy.arena.domain.catalog;

import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** Đơn Ước Nguyện (6002), Quẻ (6003), Quà Mừng (6009) và Game Quốc Vương (1062); số liệu tự đặt trong event-play.json (Q76). */
@Component
public class EventBoardCatalog {

    public record Slot(int need, List<ItemStack> choices) { }

    /** points: loại nhiệm vụ → điểm mỗi lần làm; login: điểm mỗi ngày vào game. */
    public record Wishlist(int level, int skins, int pointPrice, Map<Integer, Integer> points, int login, List<Slot> slots) { }

    /** plates: hạng của tám quẻ (4 cao nhất); sure: số lượt chắc chắn ra quẻ hạng 4. */
    public record Divine(int level, int price, int sure, int freeRefresh, int refreshPrice, int refreshes, List<Integer> plates, Map<Integer, Integer> weights, Map<Integer, List<ItemStack>> pools) { }

    /** Mười món rút không lặp; costs[i]: giá lượt thứ i + 1. */
    public record Ladder(int level, List<Integer> costs, List<Integer> weights, List<ItemStack> prizes) { }

    /** king: phần trăm một quân biến thành Quốc Vương mỗi lần làm mới; awards[k − 1]: quà khi có k Quốc Vương. */
    public record ChessKing(int level, int games, int free, int price, int king, List<List<ItemStack>> awards) { }

    private final Wishlist wishlist;
    private final Divine divine;
    private final Ladder ladder;
    private final ChessKing chessKing;

    public EventBoardCatalog(ObjectMapper mapper) {
        JsonNode cfg = OriginalMonsterBook.read(mapper, "event-play.json");
        JsonNode w = cfg.path("wishlist");
        List<Slot> slots = new ArrayList<>();
        w.path("slots").forEach(s -> slots.add(new Slot(s.path("need").asInt(), EventStoreCatalog.stacks(s.path("choices")))));
        wishlist = new Wishlist(w.path("level").asInt(), w.path("skins").asInt(), w.path("pointPrice").asInt(), ints(w.path("points")), w.path("login").asInt(), List.copyOf(slots));

        JsonNode d = cfg.path("divine");
        Map<Integer, List<ItemStack>> pools = new TreeMap<>();
        d.path("pools").fields().forEachRemaining(e -> pools.put(Integer.valueOf(e.getKey()), EventStoreCatalog.stacks(e.getValue())));
        divine = new Divine(d.path("level").asInt(), d.path("price").asInt(), d.path("sure").asInt(), d.path("freeRefresh").asInt(), d.path("refreshPrice").asInt(), d.path("refreshes").asInt(),
                OriginalMonsterBook.ints(d.path("plates")), ints(d.path("weights")), pools);

        JsonNode l = cfg.path("ladder");
        ladder = new Ladder(l.path("level").asInt(), OriginalMonsterBook.ints(l.path("costs")), OriginalMonsterBook.ints(l.path("weights")), EventStoreCatalog.stacks(l.path("prizes")));

        JsonNode k = cfg.path("chessKing");
        List<List<ItemStack>> awards = new ArrayList<>();
        k.path("awards").forEach(a -> awards.add(EventStoreCatalog.stacks(a)));
        chessKing = new ChessKing(k.path("level").asInt(), k.path("games").asInt(), k.path("free").asInt(), k.path("price").asInt(), k.path("king").asInt(), List.copyOf(awards));
    }

    private static Map<Integer, Integer> ints(JsonNode n) {
        Map<Integer, Integer> out = new TreeMap<>();
        n.fields().forEachRemaining(e -> out.put(Integer.valueOf(e.getKey()), e.getValue().asInt()));
        return out;
    }

    public Wishlist wishlist() { return wishlist; }
    public Divine divine() { return divine; }
    public Ladder ladder() { return ladder; }
    public ChessKing chessKing() { return chessKing; }
}
