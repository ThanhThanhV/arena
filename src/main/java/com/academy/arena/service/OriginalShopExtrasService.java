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
    private static final int ITEM_MAGIC_CRYSTAL = 1008;
    private static final int ITEM_TRANSMUTE_ORDER = 1009;
    private static final int ITEM_HERO_CARD = 8020;
    private static final int SHOP_ID_RESEARCH = 3;
    private static final int SHOP_RESEARCH_WEEKLY_GOODS_ID = 696;
    private static final int SHOP_ID_PURGATORY_LIFETIME = 21;
    private static final int SHOP_ID_PURGATORY_DAILY = 22;
    private static final int SHOP_ID_OCEAN = 42;
    private static final int SHOP_ID_HUNTER = 40;
    /** Các thẻ của màn Tiệm (UIShopCentre): làm mới tối đa 100 lượt mỗi ngày, 20 Kim Cương một lượt. Quy ước Q72. */
    private static final Set<Integer> CENTRE_SHOPS = Set.of(1, 2, 3, 4, 5, 6, 7, 8, 14, 19, 23, 38, 39, 42, 44, OriginalShopExtrasCatalog.SHOP_ID_RARE);
    /** Tiệm Xu Bang không nằm trong TAB_Shop, chỉ dùng mã này để đếm lượt làm mới. */
    static final int GUILD_COIN_SHOP = 9002;
    static final int REFRESH_LIMIT = 100;
    static final int REFRESH_COST = 20;
    private static final int LIMIT_LIFETIME = 4;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private com.academy.arena.repository.OriginalModeRunRepository modeRunRepo;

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
    private com.academy.arena.domain.catalog.OriginalMissionCatalog missionCatalog;
    private com.academy.arena.repository.WelfareStateRepository welfareRepo;
    private com.academy.arena.repository.OriginalPveStateRepository pveStateRepo;

    @Autowired(required = false)
    public void setPveStateRepo(com.academy.arena.repository.OriginalPveStateRepository pveStateRepo) {
        this.pveStateRepo = pveStateRepo;
    }

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setSigninDependencies(
            com.academy.arena.domain.catalog.OriginalMissionCatalog missionCatalog,
            com.academy.arena.repository.WelfareStateRepository welfareRepo) {
        this.missionCatalog = missionCatalog;
        this.welfareRepo = welfareRepo;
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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        ShopDef shop = requireShop(shopId);
        OriginalShopExtrasState st = getOrResetState(player.getId());
        List<GoodsDef> stock = ensureShopStock(shop, st, false);
        return buildShopView(player, shop, st, stock);
    }

    @Transactional
    public OriginalShopViewDto refreshShop(int shopId) {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        ShopDef shop = requireShop(shopId);
        if (!CENTRE_SHOPS.contains(shopId)) {
            throw new IllegalStateException(shop.name() + " không hỗ trợ làm mới thủ công.");
        }
        OriginalShopExtrasState st = getOrResetState(player.getId());
        payRefresh(player, st, shopId);

        // Bày lại hàng: mọi hạn mua ngày, tuần, tháng của tiệm tính lại từ đầu, trừ hàng trọn đời và món theo tuần của Tiệm Điều Trả
        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        bought.keySet().removeIf(gid -> {
            GoodsDef g = catalog.goods(gid);
            return g != null && g.groupId() == shopId && g.limitType() != LIMIT_LIFETIME && gid != SHOP_RESEARCH_WEEKLY_GOODS_ID;
        });
        st.setShopBoughtJson(writeJson(bought));

        List<GoodsDef> stock = ensureShopStock(shop, st, true);
        playerRepo.save(player);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_SHOP_REFRESH, 1);
        }
        return buildShopView(player, shop, st, stock);
    }

    private void payRefresh(PlayerProfile player, OriginalShopExtrasState st, int shopId) {
        Map<Integer, Integer> refreshes = parseIntMap(st.getShopRefreshJson());
        int used = refreshes.getOrDefault(shopId, 0);
        if (used >= REFRESH_LIMIT) throw new IllegalStateException("Hôm nay đã làm mới đủ " + REFRESH_LIMIT + " lượt.");
        deductCurrency(player, ITEM_DIAMOND, REFRESH_COST);
        refreshes.put(shopId, used + 1);
        st.setShopRefreshJson(writeJson(refreshes));
    }

    /** Trừ một lượt làm mới Tiệm Xu Bang; người gọi tự bày lại hàng. */
    @Transactional
    public void payGuildRefresh(PlayerProfile player) {
        OriginalShopExtrasState st = getOrResetState(player.getId());
        payRefresh(player, st, GUILD_COIN_SHOP);
        playerRepo.save(player);
        stateRepo.save(st);
        if (missionService != null) missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_SHOP_REFRESH, 1);
    }

    /** Số lượt đã làm mới Tiệm Xu Bang hôm nay. */
    public int guildRefreshes(Long playerId) {
        return stateRepo.findByPlayerId(playerId).filter(s -> com.academy.arena.util.GameTime.today().equals(s.getResetDate()))
                .map(s -> parseIntMap(s.getShopRefreshJson()).getOrDefault(GUILD_COIN_SHOP, 0)).orElse(0);
    }

    @Transactional
    public ShopActionResultDto buyGoods(int shopId, int goodsId) {
        return buyGoods(shopId, goodsId, 1);
    }

    @Transactional
    public ShopActionResultDto buyGoods(int shopId, int goodsId, int count) {
        int qty = Math.max(1, Math.min(99, count));
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        ShopDef shop = requireShop(shopId);
        OriginalShopExtrasState st = getOrResetState(player.getId());
        List<GoodsDef> stock = ensureShopStock(shop, st, false);

        GoodsDef g = stock.stream().filter(x -> x.id() == goodsId).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("Mặt hàng #" + goodsId + " không có trong " + shop.name() + "."));

        if (g.buyStarMin() > 0 && starSource(shopId) != null) {
            int totalStars = starsOf(shopId, player.getId());
            if (totalStars < g.buyStarMin()) {
                if (shopId == SHOP_ID_HUNTER) throw new IllegalStateException("Thợ Săn × Thí Luyện " + g.buyStarMin() + " ải mở khóa");
                throw new IllegalStateException("Cần đạt tổng " + g.buyStarMin() + " sao " + starSource(shopId) + " để mua (hiện có " + totalStars + " sao).");
            }
        }

        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        int boughtCount = bought.getOrDefault(goodsId, 0);
        if (g.buyLimit() > 0 && boughtCount + qty > g.buyLimit()) {
            int rem = Math.max(0, g.buyLimit() - boughtCount);
            throw new IllegalStateException(rem <= 0
                    ? "Mặt hàng này đã hết lượt mua."
                    : "Chỉ còn " + rem + " lượt mua cho mặt hàng này.");
        }

        deductCurrency(player, g.priceItemId(), g.priceAmount() * qty);
        var granted = rewardService.grant(player, List.of(new ItemStack(g.itemId(), (long) g.num() * qty)));
        bought.put(goodsId, boughtCount + qty);
        st.setShopBoughtJson(writeJson(bought));

        // Chuẩn TAB_Rule[12]: Tiệm Điều Trả (Shop 3) mua sạch toàn bộ kệ → tự động làm mới kệ mới miễn phí
        if (shopId == SHOP_ID_RESEARCH && !stock.isEmpty()) {
            boolean allSoldOut = stock.stream().allMatch(x -> x.buyLimit() > 0 && bought.getOrDefault(x.id(), 0) >= x.buyLimit());
            if (allSoldOut) {
                stock.forEach(x -> {
                    if (x.id() != SHOP_RESEARCH_WEEKLY_GOODS_ID) bought.remove(x.id());
                });
                st.setShopBoughtJson(writeJson(bought));
                ensureShopStock(shop, st, true);
            }
        }
        playerRepo.save(player);
        stateRepo.save(st);
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_SHOP_BUY_COUNT, qty);
            if (g.priceItemId() == ITEM_DIAMOND) {
                long spentGems = g.priceAmount() * qty;
                if (spentGems > 0) {
                    missionService.recordProgress(
                            player.getId(),
                            OriginalMissionService.TYPE_SHOP_DIAMOND_SPEND,
                            (int) Math.min(Integer.MAX_VALUE, spentGems));
                }
            }
        }

        String itemName = itemCatalog.name(g.itemId());
        return new ShopActionResultDto(shopId, goodsId, granted.items(),
                "Đã mua " + itemName + " ×" + ((long) g.num() * qty) + "!");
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

        // Cửa hàng cố định: tiệm mở hàng theo mốc sao / mốc ải và tiệm mỗi ô một món bày toàn bộ; tiệm nhiều món chung một ô giới hạn 30
        var stream = pool.stream()
                .sorted(Comparator.comparingInt(GoodsDef::position).thenComparingInt(GoodsDef::id));
        if (starSource(shop.id()) != null) {
            return stream.toList();
        }
        // TAB_Goods ghi trùng nguyên dòng ở vài tiệm (vd Tiệm Bậc): cùng ô, cùng món, cùng giá thì bày một lần
        java.util.Set<String> seen = new java.util.HashSet<>();
        List<GoodsDef> all = stream.filter(g -> seen.add(g.position() + ":" + g.itemId() + ":" + g.num() + ":" + g.priceItemId() + ":" + g.priceAmount())).toList();
        boolean onePerSlot = all.stream().map(GoodsDef::position).distinct().count() == all.size();
        return onePerSlot ? all : all.stream().limit(30).toList();
    }

    private OriginalShopViewDto buildShopView(
            PlayerProfile player, ShopDef shop, OriginalShopExtrasState st, List<GoodsDef> stock) {
        Map<Integer, Integer> bought = parseIntMap(st.getShopBoughtJson());
        Map<Integer, Integer> refreshes = parseIntMap(st.getShopRefreshJson());
        int usedRefresh = refreshes.getOrDefault(shop.id(), 0);
        boolean canRefresh = CENTRE_SHOPS.contains(shop.id());

        boolean starShop = starSource(shop.id()) != null;
        int totalStars = starShop ? starsOf(shop.id(), player.getId()) : 0;

        List<ShopGoodsItemDto> items = new ArrayList<>(stock.size());
        for (GoodsDef g : stock) {
            OriginalItemCatalog.Item it = itemCatalog.get(g.itemId());
            int bc = bought.getOrDefault(g.id(), 0);
            boolean soldOut = g.buyLimit() > 0 && bc >= g.buyLimit();
            boolean starUnlocked = !starShop || g.buyStarMin() <= 0 || totalStars >= g.buyStarMin();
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
                    soldOut,
                    g.limitType(),
                    g.buyStarMin(),
                    starUnlocked
            ));
        }

        int primaryCurrencyId = shop.costType() > 0
                ? shop.costType()
                : (!stock.isEmpty() ? stock.get(0).priceItemId() : ITEM_DIAMOND);
        long primaryBalance = readCurrencyBalance(player, primaryCurrencyId);
        return new OriginalShopViewDto(
                shop.id(), shop.name(), canRefresh,
                ITEM_DIAMOND, canRefresh ? REFRESH_COST : 0, usedRefresh,
                player.getGold(), player.getGems(), player.getSoulCoins(),
                primaryCurrencyId, primaryBalance, canRefresh ? REFRESH_LIMIT : 0,
                List.copyOf(items)
        );
    }

    // ------------------------------------------------------------------ Mua Vàng gốc (TAB_Gold)

    @Transactional
    public GoldBuyOverviewDto getGoldBuyOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        if (missionService != null) {
            missionService.recordProgress(player.getId(), OriginalMissionService.TYPE_GOLD_EXCHANGE, 1);
        }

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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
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

    // ------------------------------------------------------------------ Điểm danh gốc 30 ngày (TAB_SigninReward / F06)

    private static final int SIGNIN_VIP_EXP_BONUS = 40;

    @Transactional
    public com.academy.arena.dto.OriginalShopExtrasDtos.SigninOverviewDto getSigninOverview() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalShopExtrasState st = getOrResetState(player.getId());
        return buildSigninOverview(st);
    }

    @Transactional
    public com.academy.arena.dto.OriginalShopExtrasDtos.SigninClaimResultDto claimSigninToday() {
        if (missionCatalog == null || missionCatalog.signinDays().isEmpty()) {
            throw new IllegalStateException("Chưa tải được bảng điểm danh gốc TAB_SigninReward.");
        }
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalShopExtrasState st = getOrResetState(player.getId());
        LocalDate today = com.academy.arena.util.GameTime.today();
        if (today.equals(st.getSigninLastDate())) {
            throw new IllegalStateException("Bạn đã điểm danh hôm nay rồi.");
        }
        int totalDays = missionCatalog.signinDays().size();
        int curDays = st.getSigninDaysClaimed();
        int nextDay;
        if (curDays >= totalDays) {
            nextDay = 1;
            st.setSigninSumClaimedCsv("");
        } else {
            nextDay = curDays + 1;
        }
        var def = missionCatalog.signinByDay(nextDay);
        if (def == null) {
            throw new IllegalArgumentException("Không tìm thấy mốc điểm danh ngày " + nextDay);
        }

        var granted = rewardService.grant(player, List.of(new ItemStack(def.rewardItemId(), def.rewardCount())));
        st.setSigninDaysClaimed(nextDay);
        st.setSigninLastDate(today);
        playerRepo.save(player);
        stateRepo.save(st);

        // QUY ƯỚC Q9 + I5: mỗi lượt điểm danh tặng +40 EXP VIP & đồng bộ loginDaysClaimed cho nhiệm vụ Type 81
        if (welfareRepo != null) {
            var ws = welfareRepo.findByPlayerId(player.getId()).orElseGet(() -> {
                var created = new com.academy.arena.domain.entity.WelfareState();
                created.setPlayerId(player.getId());
                return created;
            });
            ws.setVipExp(ws.getVipExp() + SIGNIN_VIP_EXP_BONUS);
            if (ws.getLoginDaysClaimed() < nextDay) {
                ws.setLoginDaysClaimed(nextDay);
            }
            ws.setLastCheckInDate(today);
            welfareRepo.save(ws);
        }

        String summary = granted.items().stream()
                .map(i -> i.name() + " ×" + i.count())
                .collect(Collectors.joining(", "));
        return new com.academy.arena.dto.OriginalShopExtrasDtos.SigninClaimResultDto(
                nextDay, false, granted.items(), SIGNIN_VIP_EXP_BONUS,
                "Điểm danh Ngày " + nextDay + ": " + summary + " (+" + SIGNIN_VIP_EXP_BONUS + " EXP VIP)",
                buildSigninOverview(st)
        );
    }

    @Transactional
    public com.academy.arena.dto.OriginalShopExtrasDtos.SigninClaimResultDto claimSigninSumMilestone(int day) {
        if (missionCatalog == null) {
            throw new IllegalStateException("Chưa tải được bảng điểm danh gốc TAB_SigninReward.");
        }
        var def = missionCatalog.signinByDay(day);
        if (def == null || def.sumReward().isEmpty()) {
            throw new IllegalArgumentException("Ngày " + day + " không có rương tích lũy điểm danh.");
        }
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        OriginalShopExtrasState st = getOrResetState(player.getId());
        if (st.getSigninDaysClaimed() < day) {
            throw new IllegalStateException("Cần điểm danh đủ " + day + " ngày (hiện " + st.getSigninDaysClaimed() + "/" + day + ").");
        }
        Set<Integer> claimedSums = parseCsvInts(st.getSigninSumClaimedCsv());
        if (claimedSums.contains(day)) {
            throw new IllegalStateException("Đã nhận rương tích lũy " + day + " ngày rồi.");
        }
        List<ItemStack> stacks = def.sumReward().stream()
                .map(pair -> new ItemStack(pair[0], pair[1]))
                .toList();
        var granted = rewardService.grant(player, stacks);
        claimedSums.add(day);
        st.setSigninSumClaimedCsv(claimedSums.stream().sorted().map(String::valueOf).collect(Collectors.joining(",")));
        playerRepo.save(player);
        stateRepo.save(st);

        String summary = granted.items().stream()
                .map(i -> i.name() + " ×" + i.count())
                .collect(Collectors.joining(", "));
        return new com.academy.arena.dto.OriginalShopExtrasDtos.SigninClaimResultDto(
                day, true, granted.items(), 0L,
                "Đã nhận rương tích lũy " + day + " ngày: " + summary,
                buildSigninOverview(st)
        );
    }

    private com.academy.arena.dto.OriginalShopExtrasDtos.SigninOverviewDto buildSigninOverview(OriginalShopExtrasState st) {
        List<com.academy.arena.domain.catalog.OriginalMissionCatalog.SigninDay> defs =
                missionCatalog == null ? List.of() : missionCatalog.signinDays();
        LocalDate today = com.academy.arena.util.GameTime.today();
        boolean canToday = !today.equals(st.getSigninLastDate());
        int totalDays = defs.size();
        int daysClaimed = st.getSigninDaysClaimed();
        boolean wrapCycle = daysClaimed >= totalDays && canToday && totalDays > 0;
        int effectiveClaimed = wrapCycle ? 0 : daysClaimed;
        Set<Integer> claimedSums = wrapCycle ? Set.of() : parseCsvInts(st.getSigninSumClaimedCsv());

        List<com.academy.arena.dto.OriginalShopExtrasDtos.SigninDayDto> dayDtos = new ArrayList<>(defs.size());
        List<com.academy.arena.dto.OriginalShopExtrasDtos.SigninSumMilestoneDto> sumDtos = new ArrayList<>();
        for (var d : defs) {
            OriginalItemCatalog.Item it = itemCatalog.get(d.rewardItemId());
            List<com.academy.arena.dto.OriginalShopExtrasDtos.SigninItemDto> sumItems = d.sumReward().stream()
                    .map(pair -> {
                        OriginalItemCatalog.Item si = itemCatalog.get(pair[0]);
                        return new com.academy.arena.dto.OriginalShopExtrasDtos.SigninItemDto(
                                pair[0], si != null ? si.name() : ("#" + pair[0]),
                                si != null ? si.quality() : 3, si != null ? si.icon() : pair[0], pair[1]
                        );
                    }).toList();
            boolean claimed = d.day() <= effectiveClaimed;
            boolean claimableNow = canToday && d.day() == effectiveClaimed + 1;
            dayDtos.add(new com.academy.arena.dto.OriginalShopExtrasDtos.SigninDayDto(
                    d.day(), d.rewardItemId(),
                    it != null ? it.name() : ("#" + d.rewardItemId()),
                    it != null ? it.quality() : 3,
                    it != null ? it.icon() : d.rewardItemId(),
                    d.rewardCount(), claimed, claimableNow, sumItems
            ));
            if (!sumItems.isEmpty()) {
                boolean sClaimed = claimedSums.contains(d.day());
                boolean sClaimable = !sClaimed && effectiveClaimed >= d.day();
                sumDtos.add(new com.academy.arena.dto.OriginalShopExtrasDtos.SigninSumMilestoneDto(
                        d.day(), sumItems, sClaimed, sClaimable
                ));
            }
        }
        return new com.academy.arena.dto.OriginalShopExtrasDtos.SigninOverviewDto(
                effectiveClaimed, totalDays, canToday, SIGNIN_VIP_EXP_BONUS,
                List.copyOf(dayDtos), List.copyOf(sumDtos)
        );
    }

    // ------------------------------------------------------------------ Helpers

    private long readCurrencyBalance(PlayerProfile player, int itemId) {
        return switch (itemId) {
            case ITEM_GOLD -> player.getGold();
            case ITEM_DIAMOND -> player.getGems();
            case ITEM_SOUL_COIN -> player.getSoulCoins();
            case ITEM_FRIEND_POINT -> player.getFriendshipPoints();
            case ITEM_MAGIC_CRYSTAL -> player.getMagicCrystals();
            case ITEM_TRANSMUTE_ORDER -> player.getTransmuteOrders();
            case ITEM_HERO_CARD -> player.getHeroCards();
            case OriginalRewardService.HERO_EXP -> player.getHeroExp();
            case OriginalRewardService.BREAK_STONE -> player.getBreakthroughStones();
            case OriginalRewardService.SIGIL_SHARD -> player.getSigilShards();
            default -> rewardService.stackCount(player.getId(), itemId);
        };
    }

    /** Trừ tiền tệ hoặc vật phẩm theo id gốc, thiếu thì báo lỗi. */
    public void deductCurrency(PlayerProfile player, int itemId, long amount) {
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
                if (player.getSoulCoins() < amount) throw new IllegalStateException("Không đủ Tình Báo Anh Hùng (cần " + amount + ").");
                player.setSoulCoins(player.getSoulCoins() - amount);
                rewardService.syncProfileItemStack(player.getId(), ITEM_SOUL_COIN, player.getSoulCoins());
            }
            case ITEM_FRIEND_POINT -> {
                if (player.getFriendshipPoints() < amount) throw new IllegalStateException("Không đủ Điểm Tình Bạn (cần " + amount + ").");
                player.setFriendshipPoints((int) (player.getFriendshipPoints() - amount));
            }
            case ITEM_MAGIC_CRYSTAL -> {
                if (player.getMagicCrystals() < amount) throw new IllegalStateException("Không đủ Bảo Thạch Ma Lực (cần " + amount + ").");
                player.setMagicCrystals((int) (player.getMagicCrystals() - amount));
                rewardService.syncProfileItemStack(player.getId(), ITEM_MAGIC_CRYSTAL, player.getMagicCrystals());
            }
            case ITEM_TRANSMUTE_ORDER -> {
                if (player.getTransmuteOrders() < amount) throw new IllegalStateException("Không đủ Lệnh Xuyên Không (cần " + amount + ").");
                player.setTransmuteOrders((int) (player.getTransmuteOrders() - amount));
                rewardService.syncProfileItemStack(player.getId(), ITEM_TRANSMUTE_ORDER, player.getTransmuteOrders());
            }
            case ITEM_HERO_CARD -> {
                if (player.getHeroCards() < amount) throw new IllegalStateException("Không đủ Thẻ Anh Hùng (cần " + amount + ").");
                player.setHeroCards((int) (player.getHeroCards() - amount));
                rewardService.syncProfileItemStack(player.getId(), ITEM_HERO_CARD, player.getHeroCards());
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
        LocalDate today = com.academy.arena.util.GameTime.today();
        OriginalShopExtrasState st = stateRepo.findByPlayerId(playerId)
                .orElseGet(() -> stateRepo.save(new OriginalShopExtrasState(playerId)));
        if (!today.equals(st.getResetDate())) {
            // Giữ nguyên kệ & lượt mua của Tiệm Điều Trả (Shop 3 — RenovateType=0, không reset ngày; goodsId=696 chỉ reset thứ Hai đầu tuần)
            Map<Integer, List<Integer>> oldStocks = parseListMap(st.getShopStockJson());
            Map<Integer, Integer> oldBought = parseIntMap(st.getShopBoughtJson());
            Map<Integer, List<Integer>> keptStocks = new HashMap<>();
            Map<Integer, Integer> keptBought = new HashMap<>();
            if (oldStocks.containsKey(SHOP_ID_RESEARCH)) {
                List<Integer> s3 = oldStocks.get(SHOP_ID_RESEARCH);
                keptStocks.put(SHOP_ID_RESEARCH, s3);
                boolean newWeek = st.getResetDate() == null
                        || today.get(java.time.temporal.IsoFields.WEEK_OF_WEEK_BASED_YEAR) != st.getResetDate().get(java.time.temporal.IsoFields.WEEK_OF_WEEK_BASED_YEAR)
                        || today.get(java.time.temporal.IsoFields.WEEK_BASED_YEAR) != st.getResetDate().get(java.time.temporal.IsoFields.WEEK_BASED_YEAR);
                for (int gid : s3) {
                    if (gid == SHOP_RESEARCH_WEEKLY_GOODS_ID && newWeek) continue;
                    if (oldBought.containsKey(gid)) keptBought.put(gid, oldBought.get(gid));
                }
            }
            // Giữ nguyên lượt đã mua trọn đời của Cửa Hàng Cung Hades (Shop 21 — LimitType = 0)
            // và lượt mua theo tuần / tháng của các tiệm cố định (TAB_Goods.LimitType 2 / 3)
            for (var entry : oldBought.entrySet()) {
                GoodsDef gd = catalog.goods(entry.getKey());
                if (gd != null && (gd.groupId() == SHOP_ID_PURGATORY_LIFETIME
                        || (gd.groupId() != SHOP_ID_RESEARCH && sameLimitPeriod(gd.limitType(), st.getResetDate(), today)))) {
                    keptBought.put(entry.getKey(), entry.getValue());
                }
            }
            st.setResetDate(today);
            st.setShopStockJson(writeJson(keptStocks));
            st.setShopBoughtJson(writeJson(keptBought));
            st.setShopRefreshJson("{}");
            st.setGoldUsedJson("{}");
            st.setOnlineSeconds(0);
            st.setOnlineLastBeat(Instant.now());
            st.setOnlineClaimedIds("");
            st = stateRepo.save(st);
        }
        return st;
    }

    /** TAB_Goods.LimitType: 2 = theo tuần (thứ Hai), 3 = theo tháng, 4 = trọn đời; loại khác tính theo ngày. */
    static boolean sameLimitPeriod(int limitType, LocalDate from, LocalDate today) {
        if (from == null) return false;
        return switch (limitType) {
            case 2 -> from.with(java.time.DayOfWeek.MONDAY).equals(today.with(java.time.DayOfWeek.MONDAY));
            case 3 -> java.time.YearMonth.from(from).equals(java.time.YearMonth.from(today));
            case 4 -> true;
            default -> false;
        };
    }

    /** Chế độ tính sao mở khóa hàng của tiệm (TAB_Goods.BuyStarMin); null nếu tiệm không cần sao. */
    private static String starSource(int shopId) {
        return switch (shopId) {
            case SHOP_ID_PURGATORY_LIFETIME, SHOP_ID_PURGATORY_DAILY -> "Cung Hades";
            case SHOP_ID_OCEAN -> "Suton Oshan";
            case SHOP_ID_HUNTER -> "Thợ Săn × Thí Luyện";
            default -> null;
        };
    }

    private int starsOf(int shopId, long playerId) {
        if (shopId == SHOP_ID_HUNTER) return modeRunRepo == null ? 0 : modeRunRepo.findByPlayerIdAndMode(playerId, OriginalHunterService.HUNTER).map(r -> (int) r.getScore()).orElse(0);
        if (shopId != SHOP_ID_OCEAN) return purgatoryTotalStars(playerId);
        return modeRunRepo == null ? 0 : modeRunRepo.findByPlayerIdAndMode(playerId, OriginalOceanService.MODE)
                .filter(r -> r.getPeriodDay() == OriginalOceanService.monthOf(LocalDate.now(com.academy.arena.util.GameTime.zone()))).map(r -> OriginalOceanService.starsOfScore(r.getScore())).orElse(0);
    }

    private int purgatoryTotalStars(long playerId) {
        if (pveStateRepo == null) return 0;
        return pveStateRepo.findByPlayerId(playerId)
                .map(st -> {
                    Map<Integer, Integer> m = parseIntMap(st.getPurStars());
                    return m.values().stream().mapToInt(Integer::intValue).sum();
                })
                .orElse(0);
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
