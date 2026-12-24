package com.academy.arena.domain.catalog;

import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/** Đặc quyền, thẻ tháng / tuần và gói quà bán bằng Kim Cương. Giá và nội dung tự đặt trong event-store.json (Q73). */
@Component
public class EventStoreCatalog {

    public enum Kind { PRIVILEGE, CARD, PACK }

    public enum Limit { WEEK, MONTH, ONCE }

    /** type: TAB_ActivityChargegift.privilegeType; days 0 là vĩnh viễn; daily: quà nhận mỗi ngày khi còn hạn. */
    public record Product(int id, Kind kind, int type, int level, int days, int price, int icon, String name, String desc,
                          List<ItemStack> items, List<ItemStack> daily, Limit limit, int times) { }

    private final List<Product> products = new ArrayList<>();

    public EventStoreCatalog(ObjectMapper mapper) {
        for (JsonNode n : OriginalMonsterBook.read(mapper, "event-store.json").path("products")) {
            products.add(new Product(n.path("id").asInt(), Kind.valueOf(n.path("kind").asText().toUpperCase()), n.path("type").asInt(), n.path("level").asInt(), n.path("days").asInt(),
                    n.path("price").asInt(), n.path("icon").asInt(), n.path("name").asText(), n.path("desc").asText(), stacks(n.path("items")), stacks(n.path("daily")),
                    n.has("limit") ? Limit.valueOf(n.path("limit").asText().toUpperCase()) : null, n.path("times").asInt()));
        }
    }

    public static List<ItemStack> stacks(JsonNode list) {
        List<ItemStack> out = new ArrayList<>();
        list.forEach(i -> out.add(new ItemStack(i.get(0).asInt(), i.get(1).asLong())));
        return List.copyOf(out);
    }

    public List<Product> products() { return products; }

    public Product product(int id) {
        return products.stream().filter(p -> p.id() == id).findFirst().orElseThrow(() -> new IllegalArgumentException("Không có gói này."));
    }
}
