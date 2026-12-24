package com.academy.arena.domain.catalog;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * GĐ 6.0f — Catalog gốc cho Cửa hàng (TAB_Shop / TAB_Goods 2.157 dòng), Mua Vàng (TAB_Gold)
 * và Quà Online (TAB_HangupTime).
 */
@Component
public class OriginalShopExtrasCatalog {

    public static final String RESOURCE = "classpath:static/classic/data/original-shop-extras.json";
    /** Q49: vật liệu mà chế độ gốc cấp ra chưa có trong game. */
    public static final String RARE_RESOURCE = "classpath:static/classic/data/rare-material-shop.json";
    public static final int SHOP_ID_RARE = 9001;

    public record ShopDef(int id, int shopType, String name, int subType, String subName,
                          int manualRenovate, int costType, long costBase, long costGrow) { }

    public record GoodsDef(int id, int groupId, int position, int itemId, int num, int weight,
                           int priceItemId, long priceAmount, int buyLimit, int discount,
                           int limitType, int buyStarMin) {
        public GoodsDef(int id, int groupId, int position, int itemId, int num, int weight,
                        int priceItemId, long priceAmount, int buyLimit, int discount) {
            this(id, groupId, position, itemId, num, weight, priceItemId, priceAmount, buyLimit, discount, 0, 0);
        }
    }

    public record GoldTierDef(int id, int costItemId, long costAmount, int dailyLimit, int profitMinutes) { }

    public record OnlineRewardDef(int id, int itemId, long count, int seconds) { }

    private final Map<Integer, ShopDef> shopsById;
    private final Map<Integer, GoodsDef> goodsById;
    private final Map<Integer, List<GoodsDef>> goodsByGroup;
    private final List<GoldTierDef> goldTiers;
    private final Map<Integer, GoldTierDef> goldTiersById;
    private final List<OnlineRewardDef> onlineRewards;
    private final Map<Integer, OnlineRewardDef> onlineById;
    private final ShopDef rareShop;
    private final Map<Integer, GoodsDef> rareGoods;

    public OriginalShopExtrasCatalog(ObjectMapper mapper, ResourceLoader resourceLoader) {
        try (var in = resourceLoader.getResource(RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);

            Map<Integer, ShopDef> sMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("shops")) {
                ShopDef s = new ShopDef(
                        n.path("id").asInt(), n.path("shopType").asInt(), n.path("name").asText(""),
                        n.path("subType").asInt(), n.path("subName").asText(""),
                        n.path("manualRenovate").asInt(), n.path("costType").asInt(),
                        n.path("costBase").asLong(), n.path("costGrow").asLong()
                );
                sMap.put(s.id(), s);
            }

            Map<Integer, GoodsDef> gMap = new LinkedHashMap<>();
            Map<Integer, List<GoodsDef>> gByGroup = new LinkedHashMap<>();
            for (JsonNode n : root.path("goods")) {
                GoodsDef g = new GoodsDef(
                        n.path("id").asInt(), n.path("groupId").asInt(), n.path("position").asInt(),
                        n.path("itemId").asInt(), Math.max(1, n.path("num").asInt(1)),
                        Math.max(1, n.path("weight").asInt(1)),
                        n.path("priceItemId").asInt(), n.path("priceAmount").asLong(),
                        n.path("buyLimit").asInt(1), n.path("discount").asInt(10000),
                        n.path("limitType").asInt(0), n.path("buyStarMin").asInt(0)
                );
                gMap.put(g.id(), g);
                gByGroup.computeIfAbsent(g.groupId(), k -> new ArrayList<>()).add(g);
            }
            Map<Integer, List<GoodsDef>> frozenGroups = new LinkedHashMap<>();
            gByGroup.forEach((k, v) -> frozenGroups.put(k, Collections.unmodifiableList(v)));

            List<GoldTierDef> golds = new ArrayList<>();
            Map<Integer, GoldTierDef> goldMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("goldTiers")) {
                GoldTierDef gt = new GoldTierDef(
                        n.path("id").asInt(), n.path("costItemId").asInt(), n.path("costAmount").asLong(),
                        n.path("dailyLimit").asInt(1), n.path("profitMinutes").asInt(60)
                );
                golds.add(gt);
                goldMap.put(gt.id(), gt);
            }

            List<OnlineRewardDef> onlines = new ArrayList<>();
            Map<Integer, OnlineRewardDef> onlineMap = new LinkedHashMap<>();
            for (JsonNode n : root.path("onlineRewards")) {
                OnlineRewardDef o = new OnlineRewardDef(
                        n.path("id").asInt(), n.path("itemId").asInt(), n.path("count").asLong(1),
                        n.path("seconds").asInt()
                );
                onlines.add(o);
                onlineMap.put(o.id(), o);
            }

            this.shopsById = Collections.unmodifiableMap(sMap);
            this.goodsById = Collections.unmodifiableMap(gMap);
            this.goodsByGroup = Collections.unmodifiableMap(frozenGroups);
            this.goldTiers = Collections.unmodifiableList(golds);
            this.goldTiersById = Collections.unmodifiableMap(goldMap);
            this.onlineRewards = Collections.unmodifiableList(onlines);
            this.onlineById = Collections.unmodifiableMap(onlineMap);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được " + RESOURCE, ex);
        }
        try (var in = resourceLoader.getResource(RARE_RESOURCE).getInputStream()) {
            JsonNode root = mapper.readTree(in);
            this.rareShop = new ShopDef(SHOP_ID_RARE, 0, root.path("shop").path("name").asText(), 0, "",
                    0, root.path("shop").path("costType").asInt(), 0L, 0L);
            Map<Integer, GoodsDef> rare = new LinkedHashMap<>();
            for (JsonNode n : root.path("goods")) {
                rare.put(n.path("id").asInt(), new GoodsDef(
                        n.path("id").asInt(), SHOP_ID_RARE, n.path("position").asInt(), n.path("itemId").asInt(),
                        n.path("num").asInt(1), 1, n.path("priceItemId").asInt(), n.path("priceAmount").asLong(),
                        n.path("buyLimit").asInt(), 10000, n.path("limitType").asInt(), 0));
            }
            this.rareGoods = Collections.unmodifiableMap(rare);
        } catch (IOException ex) {
            throw new IllegalStateException("Không đọc được " + RARE_RESOURCE, ex);
        }
    }

    public ShopDef shop(int shopId) { return shopId == SHOP_ID_RARE ? rareShop : shopsById.get(shopId); }
    public List<ShopDef> allShops() { return List.copyOf(shopsById.values()); }
    public GoodsDef goods(int goodsId) { return goodsById.getOrDefault(goodsId, rareGoods.get(goodsId)); }
    public List<GoodsDef> goodsInGroup(int groupId) {
        return groupId == SHOP_ID_RARE ? List.copyOf(rareGoods.values()) : goodsByGroup.getOrDefault(groupId, List.of());
    }
    public int goodsCount() { return goodsById.size(); }
    public List<GoldTierDef> goldTiers() { return goldTiers; }
    public GoldTierDef goldTier(int id) { return goldTiersById.get(id); }
    public List<OnlineRewardDef> onlineRewards() { return onlineRewards; }
    public OnlineRewardDef onlineReward(int id) { return onlineById.get(id); }
}
