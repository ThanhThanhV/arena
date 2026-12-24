package com.academy.arena.service;

import com.academy.arena.domain.catalog.ModeGoods;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalGrailDtos.ItemDto;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantedItem;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.TreeMap;
import java.util.function.ToIntFunction;
import java.util.stream.IntStream;

/** Phần vật phẩm dùng chung của các chế độ: phát thưởng, trả giá, tiệm trong chế độ và dữ liệu hiện trên giao diện. */
@Service
public class ModeItemService {

    /** index: vị trí trong danh sách tiệm, dùng khi mua. */
    public record GoodsDto(int index, ItemDto item, int costId, long costIcon, int price, int discount, boolean soldOut) { }

    private final OriginalItemCatalog items;
    private final OriginalDropService drops;
    private final OriginalRewardService rewards;
    private final OriginalShopExtrasService shops;
    private final PlayerProfileRepository playerRepo;

    public ModeItemService(OriginalItemCatalog items, OriginalDropService drops, OriginalRewardService rewards, OriginalShopExtrasService shops,
                           PlayerProfileRepository playerRepo) {
        this.items = items;
        this.drops = drops;
        this.rewards = rewards;
        this.shops = shops;
        this.playerRepo = playerRepo;
    }

    public ItemDto item(ItemStack s) {
        var it = items.get(s.itemId());
        return new ItemDto(s.itemId(), items.name(s.itemId()), it == null ? 1 : it.quality(), it == null ? s.itemId() : it.icon(), s.count());
    }

    public List<ItemDto> items(List<ItemStack> stacks) { return stacks.stream().map(this::item).toList(); }

    public List<ItemDto> preview(int dropId) { return dropId <= 0 ? List.of() : items(drops.preview(dropId)); }

    public List<ItemStack> roll(int dropId, Random rng) { return drops.roll(dropId, rng); }

    /** Gộp các vật phẩm trùng id. */
    public static List<ItemStack> merge(List<ItemStack> loot) {
        Map<Integer, Long> sum = new LinkedHashMap<>();
        loot.forEach(s -> sum.merge(s.itemId(), s.count(), Long::sum));
        return sum.entrySet().stream().map(e -> new ItemStack(e.getKey(), e.getValue())).toList();
    }

    public List<GrantedItem> grant(PlayerProfile p, List<ItemStack> loot) {
        List<GrantedItem> out = loot.isEmpty() ? List.of() : rewards.grant(p, merge(loot)).items();
        playerRepo.save(p);
        return out;
    }

    /** Trừ tiền tệ hoặc vật phẩm, thiếu thì báo lỗi. */
    public void pay(PlayerProfile p, int costId, long amount) { shops.deductCurrency(p, costId, amount); }

    public long owned(PlayerProfile p, int itemId) { return rewards.stackCount(p.getId(), itemId); }

    /** Mỗi ô bán (ShopPosition) bốc một món theo tỉ lệ; trả về vị trí trong danh sách. */
    public static List<Integer> rollGoods(List<ModeGoods> goods, Random rng) {
        Map<Integer, List<Integer>> byPosition = new TreeMap<>();
        IntStream.range(0, goods.size()).forEach(i -> byPosition.computeIfAbsent(goods.get(i).position(), k -> new ArrayList<>()).add(i));
        return new ArrayList<>(byPosition.values().stream().map(list -> weighted(list, i -> goods.get(i).weight(), rng)).toList());
    }

    public static <T> T weighted(List<T> list, ToIntFunction<T> weight, Random rng) {
        int r = rng.nextInt(Math.max(1, list.stream().mapToInt(weight).sum()));
        for (T x : list) {
            r -= weight.applyAsInt(x);
            if (r < 0) return x;
        }
        return list.get(list.size() - 1);
    }

    public GoodsDto goods(int index, ModeGoods g, boolean soldOut) {
        return new GoodsDto(index, item(new ItemStack(g.itemId(), g.count())), g.costId(), items.get(g.costId()).icon(), g.price(), g.discount(), soldOut);
    }
}
