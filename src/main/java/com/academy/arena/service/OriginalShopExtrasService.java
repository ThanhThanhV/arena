package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalCampaignCatalog;
import com.academy.arena.domain.catalog.OriginalDropCatalog;
import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog.GoldTierDef;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog.GoodsDef;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog.OnlineRewardDef;
import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog.ShopDef;
import com.academy.arena.domain.entity.OriginalCampaignState;
import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldTierDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineClaimResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineMilestoneDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OriginalShopViewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.ShopActionResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.ShopGoodsItemDto;
import com.academy.arena.repository.OriginalCampaignStateRepository;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * GĐ 6.0f — Cửa hàng gốc (`TAB_Shop`/`TAB_Goods`), Mua Vàng (`TAB_Gold`) và Quà Online (`TAB_HangupTime`).
 * Mọi phần thưởng đều trao qua `OriginalRewardService` theo đúng `TAB_Item.id`.
 */
@Service
public class OriginalShopExtrasService {

    private static final int ITEM_GOLD = 8001;
    private static final int ITEM_DIAMOND = 8002;
    private static final int ITEM_SOUL_COIN = 8015;
    private static final int ITEM_FRIEND_POINT = 8008;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalShopExtrasStateRepository stateRepo;
    private final OriginalShopExtrasCatalog catalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;
    private final OriginalCampaignStateRepository campaignRepo;
    private final OriginalCampaignCatalog campaignCatalog;
    private final OriginalDropCatalog dropCatalog;
    private final ObjectMapper mapper;
    private OriginalMissionService missionService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    public OriginalShopExtrasService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalShopExtrasStateRepository stateRepo,
            OriginalShopExtrasCatalog catalog,
            OriginalItemCatalog itemCatalog,
            OriginalRewardService rewardService,
            OriginalCampaignStateRepository campaignRepo,
            OriginalCampaignCatalog campaignCatalog,
            OriginalDropCatalog dropCatalog,
            ObjectMapper mapper) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.stateRepo = stateRepo;
        this.catalog = catalog;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
        this.campaignRepo = campaignRepo;
        this.campaignCatalog = campaignCatalog;
        this.dropCatalog = dropCatalog;
        this.mapper = mapper;
    }

    // ------------------------------------------------------------------ Cửa hàng gốc (TAB_Shop / TAB_Goods)

    @Transactional
    public OriginalShopViewDto getShop(int shopId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ShopDef shop = requireShop(shopId);
        OriginalShopExtrasState st = getOrResetState(player.getId());
        List<GoodsDef> stock = ensureShopStock(shop, st, false);
        return buildShopView(player, shop, st, stock);
    }

    @Transactional
    public OriginalShopViewDto refreshShop(int shopId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ShopDef shop = requireShop(shopId);
        if (shop.manualRenovate() <= 0) {
            throw new IllegalStateException(shop.name() + " không hỗ trợ làm mới thủ công.");
        }
        OriginalShopExtrasState st = getOrResetState(player.getId());
        Map<Integer, Integer> refreshes = parseIntMap(st.getShopRefreshJson());
        int used = refreshes.getOrDefault(shopId, 0);
        long cost = shop.costBase() + shop.costGrow() * used;
        if (cost > 0) {
            deductCurrency(player, shop.costType(), cost);
        }
        refreshes.put(shopId, used + 1);
        st.setShopRefreshJson(writeJson(refreshes));

        // Xóa lượt đã mua của các ô cũ trong shop này để bộ hàng mới mua lại được
        Map<Integer, List<Integer>> stockMap = parseListMap(st.getShopStockJson());
        List<Integer> oldIds = stockMap.getOrDefault(shopId, List.of());
        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        oldIds.forEach(bought::remove);
        st.setShopBoughtJson(writeJson(bought));

        List<GoodsDef> stock = ensureShopStock(shop, st, true);
        playerRepo.save(player);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_SHOP_REFRESH, 1);
        }
        return buildShopView(player, shop, st, stock);
    }

    @Transactional
    public ShopActionResultDto buyGoods(int shopId, int goodsId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        ShopDef shop = requireShop(shopId);
        OriginalShopExtrasState st = getOrResetState(player.getId());
        List<GoodsDef> stock = ensureShopStock(shop, st, false);

        GoodsDef g = stock.stream().filter(x -> x.id() == goodsId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Mặt hàng #" + goodsId + " không có trong " + shop.name() + "."));

        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        int boughtCount = bought.getOrDefault(goodsId, 0);
        if (g.buyLimit() > 0 && boughtCount >= g.buyLimit()) {
            throw new IllegalStateException("Mặt hàng này đã hết lượt mua.");
        }

        deductCurrency(player, g.priceItemId(), g.priceAmount());
        var granted = rewardService.grant(player, List.of(new ItemStack(g.itemId(), g.num())));
        bought.put(goodsId, boughtCount + 1);
        st.setShopBoughtJson(writeJson(bought));
        playerRepo.save(player);
        stateRepo.save(st);

        String itemName = itemCatalog.name(g.itemId());
        return new ShopActionResultDto(shopId, goodsId, granted.items(),
                "Đã mua " + itemName + " ×" + g.num() + "!");
    }

    private List<GoodsDef> ensureShopStock(ShopDef shop, OriginalShopExtrasState st, boolean forceRoll) {
        List<GoodsDef> pool = catalog.goodsInGroup(shop.id());
        if (pool.isEmpty()) return List.of();

        // Nếu shop hỗ trợ làm mới thủ công (như Tiệm Tinh Linh shopId=1): quay 1 món theo trọng số cho mỗi ShopPosition
        if (shop.manualRenovate() > 0) {
            Map<Integer, List<Integer>> stockMap = parseListMap(st.getShopStockJson());
            List<Integer> saved = stockMap.get(shop.id());
            if (!forceRoll && saved != null && !saved.isEmpty()) {
                List<GoodsDef> resolved = new ArrayList<>();
                for (int gid : saved) {
                    GoodsDef g = catalog.goods(gid);
                    if (g != null) resolved.add(g);
                }
                if (!resolved.isEmpty()) return resolved;
            }
            Map<Integer, List<GoodsDef>> byPos = new LinkedHashMap<>();
            for (GoodsDef g : pool) {
                byPos.computeIfAbsent(g.position(), k -> new ArrayList<>()).add(g);
            }
            Random rng = new Random();
            List<GoodsDef> rolled = new ArrayList<>();
            List<Integer> rolledIds = new ArrayList<>();
            byPos.entrySet().stream()
                    .sorted(Map.Entry.comparingByKey())
                    .limit(12)
                    .forEach(entry -> {
                        GoodsDef pick = weightedPick(entry.getValue(), rng);
                        if (pick != null) {
                            rolled.add(pick);
                            rolledIds.add(pick.id());
                        }
                    });
            stockMap.put(shop.id(), rolledIds);
            st.setShopStockJson(writeJson(stockMap));
            stateRepo.save(st);
            return rolled;
        }

        // Cửa hàng cố định: hiển thị tối đa 30 mặt hàng sắp xếp theo vị trí
        return pool.stream()
                .sorted(Comparator.comparingInt(GoodsDef::position).thenComparingInt(GoodsDef::id))
                .limit(30)
                .toList();
    }

    private OriginalShopViewDto buildShopView(
            PlayerProfile player, ShopDef shop, OriginalShopExtrasState st, List<GoodsDef> stock) {
        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        Map<Integer, Integer> refreshes = parseIntMap(st.getShopRefreshJson());
        int usedRefresh = refreshes.getOrDefault(shop.id(), 0);
        long refreshCost = shop.manualRenovate() > 0 ? shop.costBase() + shop.costGrow() * usedRefresh : 0L;

        List<ShopGoodsItemDto> items = new ArrayList<>(stock.size());
        for (GoodsDef g : stock) {
            OriginalItemCatalog.Item it = itemCatalog.get(g.itemId());
            int bc = bought.getOrDefault(g.id(), 0);
            boolean soldOut = g.buyLimit() > 0 && bc >= g.buyLimit();
            items.add(new ShopGoodsItemDto(
                    g.id(), g.position(), g.itemId(),
                    it != null ? it.name() : ("#" + g.itemId()),
                    it != null ? it.quality() : 2,
                    it != null ? it.icon() : g.itemId(),
                    g.num(),
                    g.priceItemId(),
                    itemCatalog.name(g.priceItemId()),
                    g.priceAmount(),
                    g.discount(),
                    g.buyLimit(),
                    bc,
                    soldOut
            ));
        }

        return new OriginalShopViewDto(
                shop.id(), shop.name(), shop.manualRenovate() > 0,
                shop.costType(), refreshCost, usedRefresh,
                player.getGold(), player.getGems(), player.getSoulCoins(),
                List.copyOf(items)
        );
    }

    // ------------------------------------------------------------------ Mua Vàng gốc (TAB_Gold)

    @Transactional
    public GoldBuyOverviewDto getGoldBuyOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalShopExtrasState st = getOrResetState(player.getId());
        long goldPerMin = resolveGoldPerMinute(player);
        Map<Integer, Integer> used = parseIntMap(st.getGoldUsedJson());

        List<GoldTierDto> tiers = new ArrayList<>();
        for (GoldTierDef t : catalog.goldTiers()) {
            int u = used.getOrDefault(t.id(), 0);
            int rem = Math.max(0, t.dailyLimit() - u);
            long reward = Math.max(1000L, goldPerMin * t.profitMinutes());
            String label = t.costAmount() <= 0
                    ? "Nhận Miễn Phí (" + t.profitMinutes() + " phút)"
                    : "Đổi Nhanh (" + t.profitMinutes() + " phút)";
            tiers.add(new GoldTierDto(
                    t.id(), label, t.costItemId(), t.costAmount(),
                    t.dailyLimit(), u, rem, t.profitMinutes(), reward
            ));
        }
        return new GoldBuyOverviewDto(goldPerMin, player.getGold(), player.getGems(), List.copyOf(tiers));
    }

    @Transactional
    public GoldBuyResultDto buyGold(int tierId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        GoldTierDef tier = catalog.goldTier(tierId);
        if (tier == null) {
            throw new IllegalArgumentException("Không tìm thấy gói Mua Vàng #" + tierId);
        }
        OriginalShopExtrasState st = getOrResetState(player.getId());
        Map<Integer, Integer> used = parseIntMap(st.getGoldUsedJson());
        int u = used.getOrDefault(tierId, 0);
        if (u >= tier.dailyLimit()) {
            throw new IllegalStateException("Đã hết lượt mua vàng của mốc này hôm nay.");
        }
        if (tier.costAmount() > 0) {
            deductCurrency(player, tier.costItemId(), tier.costAmount());
        }
        long goldPerMin = resolveGoldPerMinute(player);
        long reward = Math.max(1000L, goldPerMin * tier.profitMinutes());
        player.setGold(player.getGold() + reward);
        used.put(tierId, u + 1);
        st.setGoldUsedJson(writeJson(used));
        playerRepo.save(player);
        stateRepo.save(st);

        return new GoldBuyResultDto(
                tierId, reward, tier.costItemId() == ITEM_DIAMOND ? tier.costAmount() : 0L,
                player.getGold(), player.getGems(),
                "Đã nhận +" + reward + " Vàng (" + tier.profitMinutes() + " phút treo máy)!"
        );
    }

    private long resolveGoldPerMinute(PlayerProfile player) {
        int levelId = campaignRepo.findByPlayerId(player.getId()).map(OriginalCampaignState::getLevelId).orElse(1);
        int safeLevel = Math.max(1, Math.min(campaignCatalog.maxLevelId(), levelId));
        var lv = campaignCatalog.level(safeLevel);
        if (lv != null && lv.hangUpDrop() > 0) {
            for (OriginalDropCatalog.DropRow row : dropCatalog.get(lv.hangUpDrop())) {
                if (row.itemId() == ITEM_GOLD && row.min() > 0) {
                    return row.min();
                }
            }
        }
        return 200L + (long) Math.max(1, player.getPlayerLevel()) * 15L;
    }

    // ------------------------------------------------------------------ Quà Online gốc (TAB_HangupTime)

    @Transactional
    public OnlineOverviewDto getOnlineOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        OriginalShopExtrasState st = getOrResetState(player.getId());
        advanceOnlineSeconds(st);
        Set<Integer> claimed = parseCsvInts(st.getOnlineClaimedIds());

        List<OnlineMilestoneDto> list = new ArrayList<>();
        for (OnlineRewardDef r : catalog.onlineRewards()) {
            OriginalItemCatalog.Item it = itemCatalog.get(r.itemId());
            boolean unlocked = st.getOnlineSeconds() >= r.seconds();
            boolean isClaimed = claimed.contains(r.id());
            list.add(new OnlineMilestoneDto(
                    r.id(), r.seconds(), r.itemId(),
                    it != null ? it.name() : ("#" + r.itemId()),
                    it != null ? it.quality() : 2,
                    it != null ? it.icon() : r.itemId(),
                    r.count(), unlocked, isClaimed, unlocked && !isClaimed
            ));
        }
        return new OnlineOverviewDto(st.getOnlineSeconds(), List.copyOf(list));
    }

    @Transactional
    public OnlineClaimResultDto claimOnlineReward(int milestoneId) {
        PlayerProfile player = playerRepo.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        OnlineRewardDef def = catalog.onlineReward(milestoneId);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy mốc Quà Online #" + milestoneId);
        }
        OriginalShopExtrasState st = getOrResetState(player.getId());
        advanceOnlineSeconds(st);
        Set<Integer> claimed = parseCsvInts(st.getOnlineClaimedIds());
        if (claimed.contains(milestoneId)) {
            throw new IllegalStateException("Mốc Quà Online này đã nhận hôm nay.");
        }
        if (st.getOnlineSeconds() < def.seconds()) {
            throw new IllegalStateException("Chưa đủ thời gian online (" + st.getOnlineSeconds() + "/" + def.seconds() + " giây).");
        }

        var granted = rewardService.grant(player, List.of(new ItemStack(def.itemId(), def.count())));
        claimed.add(milestoneId);
        st.setOnlineClaimedIds(joinCsvInts(claimed));
        playerRepo.save(player);
        stateRepo.save(st);

        return new OnlineClaimResultDto(milestoneId, granted.items(),
                "Đã nhận Quà Online: " + itemCatalog.name(def.itemId()) + " ×" + def.count() + "!");
    }

    /** Cho phép test/client cộng nhịp thời gian online thực tế an toàn (tối đa 300s mỗi nhịp). */
    private void advanceOnlineSeconds(OriginalShopExtrasState st) {
        Instant now = Instant.now();
        if (st.getOnlineLastBeat() != null) {
            long diff = Duration.between(st.getOnlineLastBeat(), now).getSeconds();
            if (diff > 0) {
                st.setOnlineSeconds(st.getOnlineSeconds() + (int) Math.min(300L, diff));
            }
        }
        st.setOnlineLastBeat(now);
        stateRepo.save(st);
    }

    // ------------------------------------------------------------------ Helpers

    private void deductCurrency(PlayerProfile player, int itemId, long amount) {
        if (amount <= 0) return;
        switch (itemId) {
            case ITEM_GOLD -> {
                if (player.getGold() < amount) throw new IllegalStateException("Không đủ Vàng (cần " + amount + ").");
                player.setGold(player.getGold() - amount);
            }
            case ITEM_DIAMOND -> {
                if (player.getGems() < amount) throw new IllegalStateException("Không đủ Kim Cương (cần " + amount + ").");
                player.setGems(player.getGems() - amount);
            }
            case ITEM_SOUL_COIN -> {
                if (player.getSoulCoins() < amount) throw new IllegalStateException("Không đủ Xu Linh Hồn (cần " + amount + ").");
                player.setSoulCoins(player.getSoulCoins() - amount);
            }
            case ITEM_FRIEND_POINT -> {
                if (player.getFriendshipPoints() < amount) throw new IllegalStateException("Không đủ Điểm Tình Bạn (cần " + amount + ").");
                player.setFriendshipPoints((int) (player.getFriendshipPoints() - amount));
            }
            default -> {
                long owned = rewardService.stackCount(player.getId(), itemId);
                if (owned < amount) {
                    throw new IllegalStateException("Không đủ " + itemCatalog.name(itemId) + " (cần " + amount + ").");
                }
                rewardService.addStack(player.getId(), itemId, -amount);
            }
        }
    }

    private OriginalShopExtrasState getOrResetState(long playerId) {
        LocalDate today = LocalDate.now();
        OriginalShopExtrasState st = stateRepo.findByPlayerId(playerId)
                .orElseGet(() -> stateRepo.save(new OriginalShopExtrasState(playerId)));
        if (!today.equals(st.getResetDate())) {
            st.setResetDate(today);
            st.setShopStockJson("{}");
            st.setShopBoughtJson("{}");
            st.setShopRefreshJson("{}");
            st.setGoldUsedJson("{}");
            st.setOnlineSeconds(0);
            st.setOnlineLastBeat(Instant.now());
            st.setOnlineClaimedIds("");
            st = stateRepo.save(st);
        }
        return st;
    }

    private ShopDef requireShop(int shopId) {
        ShopDef s = catalog.shop(shopId);
        if (s == null) throw new IllegalArgumentException("Không tìm thấy cửa hàng gốc #" + shopId);
        return s;
    }

    private static GoodsDef weightedPick(List<GoodsDef> list, Random rng) {
        if (list.isEmpty()) return null;
        int total = list.stream().mapToInt(GoodsDef::weight).sum();
        if (total <= 0) return list.get(0);
        int roll = rng.nextInt(total);
        int acc = 0;
        for (GoodsDef g : list) {
            acc += g.weight();
            if (roll < acc) return g;
        }
        return list.get(list.size() - 1);
    }

    private Map<Integer, Integer> parseIntMap(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try { return mapper.readValue(json, new TypeReference<Map<Integer, Integer>>() { }); }
        catch (Exception ex) { return new HashMap<>(); }
    }

    private Map<Integer, List<Integer>> parseListMap(String json) {
        if (json == null || json.isBlank()) return new HashMap<>();
        try { return mapper.readValue(json, new TypeReference<Map<Integer, List<Integer>>>() { }); }
        catch (Exception ex) { return new HashMap<>(); }
    }

    private String writeJson(Object obj) {
        try { return mapper.writeValueAsString(obj); }
        catch (Exception ex) { return "{}"; }
    }

    private static Set<Integer> parseCsvInts(String csv) {
        if (csv == null || csv.isBlank()) return new LinkedHashSet<>();
        return Arrays.stream(csv.split(","))
                .map(String::trim).filter(s -> !s.isEmpty()).map(Integer::parseInt)
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    private static String joinCsvInts(Set<Integer> ids) {
        return ids.stream().map(String::valueOf).collect(Collectors.joining(","));
    }
}
