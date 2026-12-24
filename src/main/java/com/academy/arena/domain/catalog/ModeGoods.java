package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.ArrayList;
import java.util.List;

/** Một mặt hàng TAB_Goods của tiệm trong chế độ; price là giá sau giảm, discount phần vạn. */
public record ModeGoods(int itemId, int count, int costId, int price, int discount, int position, int weight) {

    /** Hàng do hvbv_mode_lib.goods xuất. */
    public static List<ModeGoods> list(JsonNode n) {
        List<ModeGoods> out = new ArrayList<>();
        for (JsonNode g : n) {
            out.add(new ModeGoods(g.get(0).asInt(), g.get(1).asInt(), g.get(2).asInt(), g.get(3).asInt(), g.get(4).asInt(), g.get(5).asInt(), g.get(6).asInt()));
        }
        return List.copyOf(out);
    }
}
