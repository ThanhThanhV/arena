package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.ShopDailyState;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.ShopBuyResultDto;
import com.academy.arena.dto.ShopStateDto;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.ShopDailyStateRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class ShopService {

    /** Tiệm theo bản gốc: làm mới miễn phí mỗi 1 giờ, tích tối đa 5 lượt; tối đa 100 lượt làm mới/ngày. */
    public static final int FREE_DAILY_REFRESHES = 5;
    public static final long FREE_REFRESH_INTERVAL_SECONDS = 3600L;
    public static final int MAX_DAILY_REFRESHES = 100;
    public static final long PAID_REFRESH_GEMS = 100L;

    /** Tag giảm giá hiển thị trên kệ (so với giá gốc tham chiếu). */
    private static final Map<String, Integer> DISCOUNTS = Map.ofEntries(
            Map.entry("SHOP_TICKET_1", 20), Map.entry("SHOP_TICKET_5", 24), Map.entry("SHOP_STONES_100", 30),
            Map.entry("SHOP_TALENT_ESSENCE", 20), Map.entry("SHOP_EXP_POUCH", 40), Map.entry("SHOP_GEAR_CHEST", 50),
            Map.entry("SHOP_GOLD_POUCH", 70), Map.entry("SHOP_RED_EQUIP_SET_BOX", 10), Map.entry("SHOP_RED_SIGIL_BOX", 10),
            Map.entry("SHOP_RED_RELIC_SET_BOX", 10), Map.entry("SHOP_HERO_5STAR_SHARD_BOX", 10),
            Map.entry("SOUL_TICKET_2", 25), Map.entry("SOUL_STONES_150", 30), Map.entry("SOUL_GEAR_CHEST", 50));

    public enum CurrencyType {
        GOLD("Vàng", "🪙"),
        GEMS("Kim Cương", "💎"),
        SOUL("Xu Linh Hồn", "👻");

        private final String label;
        private final String icon;

        CurrencyType(String label, String icon) {
            this.label = label;
            this.icon = icon;
        }
    }

    private record OfferSpec(
            String code,
            boolean soulShop,
            String name,
            String icon,
            String description,
            CurrencyType currency,
            long price,
            int tickets,
            long stones,
            long talentEssence,
            InventoryItemCode itemCode,
            int itemQty,
            long gold,
            long heroExp,
            long sigilShards
    ) {
        OfferSpec(String code, boolean soulShop, String name, String icon, String description, CurrencyType currency,
                  long price, int tickets, long stones, long talentEssence, InventoryItemCode itemCode, int itemQty) {
            this(code, soulShop, name, icon, description, currency, price, tickets, stones, talentEssence, itemCode, itemQty,
                    0L, 0L, 0L);
        }

        /** Gói tài nguyên mua bằng Kim Cương. */
        static OfferSpec gemPack(String code, String name, String icon, String description, long gems,
                                 int tickets, long stones, long essence, long gold, long heroExp, long sigilShards) {
            return new OfferSpec(code, false, name, icon, description, CurrencyType.GEMS, gems, tickets, stones, essence,
                    null, 0, gold, heroExp, sigilShards);
        }

        /** Gói vật phẩm (mảnh tướng...) mua bằng Kim Cương. */
        static OfferSpec gemItems(String code, String name, String icon, String description, long gems,
                                  InventoryItemCode item, int qty) {
            return new OfferSpec(code, false, name, icon, description, CurrencyType.GEMS, gems, 0, 0L, 0L, item, qty,
                    0L, 0L, 0L);
        }
    }

    private static final List<OfferSpec> ALL_OFFERS = List.of(
            new OfferSpec("SHOP_RED_EQUIP_SET_BOX", false, "Túi Bộ Trang Bị Đỏ Tự Chọn", "🎁", "Mở trong Túi Đồ để chọn nhận nguyên 1 bộ Trang Bị phẩm Đỏ (4 món)", CurrencyType.GEMS, 2500L, 0, 0L, 0L, InventoryItemCode.RED_EQUIP_SET_BOX, 1),
            new OfferSpec("SHOP_RED_SIGIL_BOX", false, "Túi Ấn Ký Đỏ Tự Chọn", "🔮", "Mở trong Túi Đồ để chọn 1 Ấn Ký phẩm Đỏ (kèm 2 kỹ năng bậc II–III)", CurrencyType.GEMS, 1800L, 0, 0L, 0L, InventoryItemCode.RED_SIGIL_BOX, 1),
            new OfferSpec("SHOP_RED_RELIC_SET_BOX", false, "Túi Bộ Bảo Khí Đỏ Tự Chọn", "👑", "Mở trong Túi Đồ để chọn nhận nguyên 1 bộ Bảo Khí phẩm Đỏ (4 món)", CurrencyType.GEMS, 3200L, 0, 0L, 0L, InventoryItemCode.RED_RELIC_SET_BOX, 1),
            new OfferSpec("SHOP_HERO_5STAR_SHARD_BOX", false, "Túi Hero 5★ Tự Chọn", "⭐", "Mở trong Túi Đồ để chọn 1 tướng 5★ bất kỳ và nhận 50 Mảnh", CurrencyType.GEMS, 2800L, 0, 0L, 0L, InventoryItemCode.HERO_5STAR_SHARD_BOX, 1),
            new OfferSpec("SHOP_TICKET_1", false, "1 Vé Chiêu Mộ", "🎫", "Giảm 20% so với quay trực tiếp", CurrencyType.GEMS, 200L, 1, 0L, 0L, null, 0),
            new OfferSpec("SHOP_TICKET_5", false, "5 Vé Chiêu Mộ", "🎫", "Gói vé tiết kiệm hàng ngày", CurrencyType.GEMS, 950L, 5, 0L, 0L, null, 0),
            new OfferSpec("SHOP_STONES_100", false, "100 Đá Tiến Bậc", "🔮", "Dùng để Đột Phá anh hùng", CurrencyType.GOLD, 3500L, 0, 100L, 0L, null, 0),
            new OfferSpec("SHOP_TALENT_ESSENCE", false, "200 Tinh Hoa Thiên Phú", "💠", "Dùng đổi vật phẩm Thiên Phú Cấp I trong Tiệm Thiên Phú", CurrencyType.GOLD, 4000L, 0, 0L, 200L, null, 0),
            new OfferSpec("SHOP_EXP_POUCH", false, "Sách EXP (+4.000)", "📚", "Thêm vào Túi Đồ để mở bất kỳ lúc nào", CurrencyType.GOLD, 2500L, 0, 0L, 0L, InventoryItemCode.EXP_POUCH, 1),
            new OfferSpec("SHOP_GEAR_CHEST", false, "Rương Trang Bị Lam/Tím", "🎁", "Mở trong Túi Đồ nhận đồ Lam hoặc Tím", CurrencyType.GEMS, 450L, 0, 0L, 0L, InventoryItemCode.GEAR_CHEST_BLUE, 1),
            new OfferSpec("SHOP_GOLD_POUCH", false, "Túi Vàng (+5.000)", "💰", "Thêm Túi Vàng vào Túi Đồ", CurrencyType.GEMS, 120L, 0, 0L, 0L, InventoryItemCode.GOLD_POUCH, 1),

            // Gói tài nguyên Kim Cương (nhận ngay)
            OfferSpec.gemPack("GEM_GOLD_POUCH_1M", "Rương Vàng Lớn (+1.000.000)", "💰", "Nhận ngay 1.000.000 Vàng", 300L, 0, 0L, 0L, 1_000_000L, 0L, 0L),
            OfferSpec.gemPack("GEM_PACK_EXP", "Kho Sách EXP (+500.000)", "📚", "Nhận ngay 500.000 EXP Tướng", 300L, 0, 0L, 0L, 0L, 500_000L, 0L),
            OfferSpec.gemPack("GEM_PACK_STONES", "1.000 Đá Tiến Bậc", "🔮", "Nhận ngay 1.000 Đá Tiến Bậc để Đột Phá", 400L, 0, 1_000L, 0L, 0L, 0L, 0L),
            OfferSpec.gemPack("GEM_PACK_ESSENCE", "2.000 Tinh Hoa Thiên Phú", "💠", "Nhận ngay 2.000 Tinh Hoa Thiên Phú", 300L, 0, 0L, 2_000L, 0L, 0L, 0L),
            OfferSpec.gemPack("GEM_PACK_SIGIL_SHARD", "50.000 Mảnh Ấn Ký", "✴️", "Nhận ngay 50.000 Mảnh Ấn Ký (đổi chip Thiên Phú, Đúc Lại Ấn Ký)", 500L, 0, 0L, 0L, 0L, 0L, 50_000L),
            OfferSpec.gemPack("GEM_PACK_TICKET_10", "10 Vé Chiêu Mộ", "🎫", "Nhận ngay 10 Vé Chiêu Mộ", 1_800L, 10, 0L, 0L, 0L, 0L, 0L),
            OfferSpec.gemPack("GEM_GROWTH_GEAR_CHEST", "Gói Trưởng Thành", "🎁", "500.000 Vàng + 200.000 EXP + 300 Đá Tiến Bậc + 500 Tinh Hoa + 10.000 Mảnh Ấn Ký", 600L, 0, 300L, 500L, 500_000L, 200_000L, 10_000L),
            // Mảnh tướng bằng Kim Cương
            OfferSpec.gemItems("GEM_SHARD_25", "Rương Chọn 25 Mảnh Tướng", "📦", "Chọn 1 tướng đang có để nhận +25 Mảnh", 300L, InventoryItemCode.SHARD_SELECTOR_25, 1),
            OfferSpec.gemItems("GEM_SHARD_25_X5", "5 Rương Chọn 25 Mảnh Tướng", "📦", "5 rương, mỗi rương chọn 1 tướng đang có để nhận +25 Mảnh (tổng 125)", 1_400L, InventoryItemCode.SHARD_SELECTOR_25, 5),
            OfferSpec.gemItems("GEM_HERO_5STAR_SHARD_BOX_X3", "3 Túi Hero 5★ Tự Chọn", "⭐", "3 túi, mỗi túi chọn 1 tướng 5★ bất kỳ và nhận 50 Mảnh (tổng 150)", 7_500L, InventoryItemCode.HERO_5STAR_SHARD_BOX, 3),

            new OfferSpec("SOUL_SHARD_CHEST", true, "Rương Chọn 25 Mảnh", "📦", "Chọn 1 tướng đang có để nhận +25 Mảnh", CurrencyType.SOUL, 200L, 0, 0L, 0L, InventoryItemCode.SHARD_SELECTOR_25, 1),
            new OfferSpec("SOUL_TICKET_2", true, "2 Vé Chiêu Mộ", "🎫", "Đổi Xu Linh Hồn lấy lượt quay", CurrencyType.SOUL, 300L, 2, 0L, 0L, null, 0),
            new OfferSpec("SOUL_TALENT_ESSENCE", true, "300 Tinh Hoa Thiên Phú", "💠", "Đổi Xu Linh Hồn lấy Tinh Hoa Thiên Phú", CurrencyType.SOUL, 220L, 0, 0L, 300L, null, 0),
            new OfferSpec("SOUL_GEAR_CHEST", true, "Rương Trang Bị Lam/Tím", "🎁", "Rương trang bị phẩm chất cao", CurrencyType.SOUL, 350L, 0, 0L, 0L, InventoryItemCode.GEAR_CHEST_BLUE, 1),
            new OfferSpec("SOUL_STONES_150", true, "150 Đá Tiến Bậc", "🔮", "Nguyên liệu Đột Phá tướng", CurrencyType.SOUL, 180L, 0, 150L, 0L, null, 0)
    );

    private static final Map<String, OfferSpec> OFFER_MAP = ALL_OFFERS.stream()
            .collect(Collectors.toMap(OfferSpec::code, Function.identity()));

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final ShopDailyStateRepository shopRepo;
    private final InventoryService inventoryService;
    private final QuestService questService;

    public ShopService(PlayerBootstrapService bootstrapService,
                       PlayerProfileRepository playerRepo,
                       ShopDailyStateRepository shopRepo,
                       InventoryService inventoryService,
                       QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.shopRepo = shopRepo;
        this.inventoryService = inventoryService;
        this.questService = questService;
    }

    @Transactional
    public ShopStateDto getShopState() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        ShopDailyState daily = getOrResetState(profile.getId());
        Set<String> purchased = parsePurchased(daily.getPurchasedCodes());

        List<ShopStateDto.ShopOfferDto> general = ALL_OFFERS.stream()
                .filter(o -> !o.soulShop())
                .map(o -> toDto(o, purchased.contains(o.code())))
                .toList();
        List<ShopStateDto.ShopOfferDto> soul = ALL_OFFERS.stream()
                .filter(OfferSpec::soulShop)
                .map(o -> toDto(o, purchased.contains(o.code())))
                .toList();

        long nextFree = daily.getFreeRefreshTokens() >= FREE_DAILY_REFRESHES || daily.getTokensUpdatedAt() == null ? 0L
                : Math.max(0L, FREE_REFRESH_INTERVAL_SECONDS - Duration.between(daily.getTokensUpdatedAt(), Instant.now()).getSeconds());
        return new ShopStateDto(daily.getRefreshesUsedToday(), FREE_DAILY_REFRESHES, PAID_REFRESH_GEMS, general, soul,
                daily.getFreeRefreshTokens(), nextFree, MAX_DAILY_REFRESHES);
    }

    @Transactional
    public ShopBuyResultDto buyOffer(String offerCode) {
        OfferSpec offer = OFFER_MAP.get(offerCode);
        if (offer == null) {
            throw new IllegalArgumentException("Mặt hàng không tồn tại: " + offerCode);
        }

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        ShopDailyState daily = getOrResetState(profile.getId());
        Set<String> purchased = parsePurchased(daily.getPurchasedCodes());
        if (purchased.contains(offerCode)) {
            throw new IllegalStateException("Bạn đã mua mặt hàng này trong lượt Shop hiện tại. Hãy Làm Mới Shop!");
        }

        switch (offer.currency()) {
            case GOLD -> {
                if (profile.getGold() < offer.price()) {
                    throw new IllegalStateException("Không đủ Vàng (" + offer.price() + ").");
                }
                profile.setGold(profile.getGold() - offer.price());
            }
            case GEMS -> {
                if (profile.getGems() < offer.price()) {
                    throw new IllegalStateException("Không đủ Kim Cương (" + offer.price() + ").");
                }
                profile.setGems(profile.getGems() - offer.price());
            }
            case SOUL -> {
                if (profile.getSoulCoins() < offer.price()) {
                    throw new IllegalStateException("Không đủ Xu Linh Hồn (" + offer.price() + ").");
                }
                profile.setSoulCoins(profile.getSoulCoins() - offer.price());
            }
        }

        if (offer.tickets() > 0) {
            profile.setSummonTickets(profile.getSummonTickets() + offer.tickets());
        }
        if (offer.stones() > 0) {
            profile.setBreakthroughStones(profile.getBreakthroughStones() + offer.stones());
        }
        if (offer.talentEssence() > 0) {
            profile.setTalentEssence(profile.getTalentEssence() + offer.talentEssence());
        }
        if (offer.gold() > 0) {
            profile.setGold(profile.getGold() + offer.gold());
        }
        if (offer.heroExp() > 0) {
            profile.setHeroExp(profile.getHeroExp() + offer.heroExp());
        }
        if (offer.sigilShards() > 0) {
            profile.setSigilShards(profile.getSigilShards() + offer.sigilShards());
        }
        if (offer.itemCode() != null && offer.itemQty() > 0) {
            inventoryService.addItem(profile.getId(), offer.itemCode(), offer.itemQty());
        }

        purchased.add(offerCode);
        daily.setPurchasedCodes(String.join(",", purchased));
        playerRepo.save(profile);
        shopRepo.save(daily);
        questService.recordShopBuy(profile.getId());

        return new ShopBuyResultDto("Đã mua thành công: " + offer.name() + "!", offerCode);
    }

    @Transactional
    public ShopStateDto refreshShop() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        ShopDailyState daily = getOrResetState(profile.getId());

        if (daily.getRefreshesUsedToday() >= MAX_DAILY_REFRESHES) {
            throw new IllegalStateException("Đã đạt tối đa " + MAX_DAILY_REFRESHES + " lượt làm mới hôm nay.");
        }
        if (daily.getFreeRefreshTokens() > 0) {
            if (daily.getFreeRefreshTokens() >= FREE_DAILY_REFRESHES) {
                daily.setTokensUpdatedAt(Instant.now()); // bắt đầu đếm ngược hồi lượt miễn phí
            }
            daily.setFreeRefreshTokens(daily.getFreeRefreshTokens() - 1);
        } else {
            if (profile.getGems() < PAID_REFRESH_GEMS) {
                throw new IllegalStateException("Cần " + PAID_REFRESH_GEMS + " Kim Cương để làm mới Cửa Hàng.");
            }
            profile.setGems(profile.getGems() - PAID_REFRESH_GEMS);
            playerRepo.save(profile);
        }

        daily.setRefreshesUsedToday(daily.getRefreshesUsedToday() + 1);
        daily.setPurchasedCodes("");
        shopRepo.save(daily);
        return getShopState();
    }

    private ShopDailyState getOrResetState(Long playerId) {
        LocalDate today = GameTime.today();
        ShopDailyState state = shopRepo.findByPlayerId(playerId).orElseGet(() -> {
            ShopDailyState s = new ShopDailyState();
            s.setPlayerId(playerId);
            s.setShopDate(today);
            s.setRefreshesUsedToday(0);
            s.setPurchasedCodes("");
            return shopRepo.save(s);
        });
        if (!today.equals(state.getShopDate())) {
            state.setShopDate(today);
            state.setRefreshesUsedToday(0);
            state.setPurchasedCodes("");
            state = shopRepo.save(state);
        }
        // Hồi lượt làm mới miễn phí: +1 mỗi giờ, tối đa FREE_DAILY_REFRESHES
        if (state.getFreeRefreshTokens() < FREE_DAILY_REFRESHES && state.getTokensUpdatedAt() != null) {
            long hours = Duration.between(state.getTokensUpdatedAt(), Instant.now()).getSeconds() / FREE_REFRESH_INTERVAL_SECONDS;
            if (hours > 0) {
                int tokens = (int) Math.min(FREE_DAILY_REFRESHES, state.getFreeRefreshTokens() + hours);
                state.setFreeRefreshTokens(tokens);
                state.setTokensUpdatedAt(tokens >= FREE_DAILY_REFRESHES ? null
                        : state.getTokensUpdatedAt().plusSeconds(hours * FREE_REFRESH_INTERVAL_SECONDS));
                state = shopRepo.save(state);
            }
        }
        return state;
    }

    private Set<String> parsePurchased(String raw) {
        if (raw == null || raw.isBlank()) return new HashSet<>();
        return Arrays.stream(raw.split(","))
                .filter(s -> !s.isBlank())
                .collect(Collectors.toSet());
    }

    private ShopStateDto.ShopOfferDto toDto(OfferSpec o, boolean purchased) {
        return new ShopStateDto.ShopOfferDto(
                o.code(), o.name(), o.icon(), o.description(),
                o.currency().label, o.currency().icon, o.price(), purchased,
                DISCOUNTS.getOrDefault(o.code(), 0), 1
        );
    }
}
