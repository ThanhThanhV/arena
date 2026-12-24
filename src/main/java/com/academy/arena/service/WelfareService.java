package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.entity.GiftcodeRedemption;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.WelfareState;
import com.academy.arena.domain.enums.InventoryItemCode;
import com.academy.arena.dto.WelfareClaimResultDto;
import com.academy.arena.dto.WelfareOverviewDto;
import com.academy.arena.repository.GiftcodeRedemptionRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.WelfareStateRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class WelfareService {

    public static final int MAX_NEWBIE_DAYS = 7;
    public static final int MAX_VIP_LEVEL = 6;

    public record VipPerks(int vipLevel, long vipExp, long nextVipExp, double afkBonusPct, int extraQuickBattles) {
    }

    private record VipTierSpec(
            int level,
            long requiredExp,
            double afkBonusPct,
            int extraQuickBattles,
            long giftGold,
            long giftGems,
            int giftTickets,
            InventoryItemCode giftItem,
            String giftSummary
    ) {
    }

    private record DayRewardSpec(
            int day,
            String title,
            long gold,
            long heroExp,
            long stones,
            long gems,
            int tickets,
            long vipExp,
            InventoryItemCode item,
            String summary
    ) {
    }

    private record GiftcodeSpec(
            String code,
            long gold,
            long heroExp,
            long stones,
            long gems,
            int tickets,
            long vipExp,
            InventoryItemCode item,
            String label
    ) {
    }

    private static final List<VipTierSpec> VIP_TIERS = List.of(
            new VipTierSpec(0, 0L, 0.0, 0, 0L, 0L, 0, null, "Mặc định"),
            new VipTierSpec(1, 100L, 0.10, 0, 5_000L, 200L, 1, null, "🪙 5.000 • 💎 200 • 🎫 1"),
            new VipTierSpec(2, 300L, 0.20, 1, 8_000L, 350L, 2, null, "🪙 8.000 • 💎 350 • 🎫 2"),
            new VipTierSpec(3, 600L, 0.30, 1, 12_000L, 500L, 2, InventoryItemCode.GEAR_CHEST_BLUE, "🪙 12.000 • 💎 500 • 🎫 2 • 🧰 Rương TB"),
            new VipTierSpec(4, 1_000L, 0.40, 2, 18_000L, 700L, 3, InventoryItemCode.SHARD_SELECTOR_25, "🪙 18.000 • 💎 700 • 🎫 3 • 📦 25 Mảnh"),
            new VipTierSpec(5, 1_600L, 0.50, 2, 25_000L, 1_000L, 4, InventoryItemCode.GEAR_CHEST_BLUE, "🪙 25.000 • 💎 1.000 • 🎫 4 • 🧰 Rương TB"),
            new VipTierSpec(6, 2_500L, 0.60, 3, 40_000L, 1_500L, 6, InventoryItemCode.SHARD_SELECTOR_25, "🪙 40.000 • 💎 1.500 • 🎫 6 • 📦 25 Mảnh")
    );

    private static final List<DayRewardSpec> NEWBIE_DAYS = List.of(
            new DayRewardSpec(1, "Ngày 1: Khởi Hành", 5_000L, 3_000L, 50L, 200L, 2, 40L, null, "🪙 5.000 • 💎 200 • 🎫 2 • +40 VIP"),
            new DayRewardSpec(2, "Ngày 2: Chiêu Mộ", 7_000L, 4_000L, 80L, 300L, 3, 50L, null, "🪙 7.000 • 💎 300 • 🎫 3 • +50 VIP"),
            new DayRewardSpec(3, "Ngày 3: Trang Bị", 9_000L, 5_000L, 100L, 300L, 2, 60L, InventoryItemCode.GEAR_CHEST_BLUE, "💎 300 • 🎫 2 • 🧰 Rương TB • +60 VIP"),
            new DayRewardSpec(4, "Ngày 4: Bứt Phá", 12_000L, 6_000L, 180L, 400L, 2, 70L, null, "🪙 12.000 • 🔮 180 • 💎 400 • +70 VIP"),
            new DayRewardSpec(5, "Ngày 5: Anh Hùng", 15_000L, 7_000L, 150L, 500L, 3, 80L, InventoryItemCode.SHARD_SELECTOR_25, "💎 500 • 🎫 3 • 📦 25 Mảnh • +80 VIP"),
            new DayRewardSpec(6, "Ngày 6: Tinh Anh", 18_000L, 9_000L, 220L, 600L, 4, 100L, null, "🪙 18.000 • 💎 600 • 🎫 4 • +100 VIP"),
            new DayRewardSpec(7, "Ngày 7: Bá Vương", 25_000L, 12_000L, 300L, 1_000L, 10, 150L, InventoryItemCode.SHARD_SELECTOR_25, "💎 1.000 • 🎫 10 • 📦 25 Mảnh • +150 VIP")
    );

    private static final Map<String, GiftcodeSpec> GIFTCODES = new LinkedHashMap<>();

    static {
        registerCode(new GiftcodeSpec("TANTHU2026", 10_000L, 5_000L, 100L, 500L, 5, 50L, null, "Quà Tân Thủ Học Viện"));
        registerCode(new GiftcodeSpec("HOCVIEN888", 8_888L, 4_000L, 80L, 888L, 3, 80L, InventoryItemCode.GEAR_CHEST_BLUE, "Quà Học Viên May Mắn"));
        registerCode(new GiftcodeSpec("BAVUONGVIP", 15_000L, 8_000L, 150L, 600L, 5, 120L, InventoryItemCode.SHARD_SELECTOR_25, "Quà Bá Vương Tinh Anh"));
        registerCode(new GiftcodeSpec("ARENA666", 12_000L, 6_000L, 120L, 666L, 4, 60L, null, "Quà Mừng Đấu Trường"));
    }

    /** Mã của chủ dự án: mỗi loại tài nguyên +1 tỷ. Không đưa vào danh sách mã gợi ý gửi cho client. */
    private static final String ALL_RESOURCES_CODE = "CODE999";
    private static final long ALL_RESOURCES_AMOUNT = 1_000_000_000L;

    private static void registerCode(GiftcodeSpec spec) {
        GIFTCODES.put(spec.code(), spec);
    }

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final WelfareStateRepository welfareRepo;
    private final GiftcodeRedemptionRepository redemptionRepo;
    private final InventoryService inventoryService;

    private OriginalRewardService rewardService;
    private com.academy.arena.repository.GuildMemberRepository guildMemberRepo;

    @org.springframework.beans.factory.annotation.Autowired
    public void setAllResourceDeps(OriginalRewardService rewardService,
                                   com.academy.arena.repository.GuildMemberRepository guildMemberRepo) {
        this.rewardService = rewardService;
        this.guildMemberRepo = guildMemberRepo;
    }

    public WelfareService(PlayerBootstrapService bootstrapService,
                          PlayerProfileRepository playerRepo,
                          WelfareStateRepository welfareRepo,
                          GiftcodeRedemptionRepository redemptionRepo,
                          InventoryService inventoryService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.welfareRepo = welfareRepo;
        this.redemptionRepo = redemptionRepo;
        this.inventoryService = inventoryService;
    }

    /**
     * Chỉ đọc: chưa có dòng phúc lợi thì là VIP 0. Không tạo dòng ở đây, vì nơi gọi thường đã nạp PlayerProfile
     * không khóa, nâng lên FOR UPDATE giữa chừng sẽ ra 409 khi người chơi mới gọi nhiều API song song.
     */
    @Transactional(readOnly = true)
    public VipPerks getVipPerks(Long playerId) {
        return toVipPerks(welfareRepo.findByPlayerId(playerId).map(WelfareState::getVipExp).orElse(0L));
    }

    @Transactional
    public int addVipExp(Long playerId, long delta) {
        WelfareState state = getOrCreateState(playerId);
        if (delta > 0L) {
            state.setVipExp(state.getVipExp() + delta);
            state = welfareRepo.save(state);
        }
        return toVipPerks(state.getVipExp()).vipLevel();
    }

    @Transactional
    public WelfareOverviewDto getOverview() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        WelfareState state = getOrCreateState(profile.getId());
        VipPerks perks = toVipPerks(state.getVipExp());

        LocalDate today = GameTime.today();
        boolean canCheckInToday = state.getLoginDaysClaimed() < MAX_NEWBIE_DAYS
                && !today.equals(state.getLastCheckInDate());

        List<WelfareOverviewDto.NewbieDayDto> days = new ArrayList<>();
        for (DayRewardSpec spec : NEWBIE_DAYS) {
            boolean claimed = spec.day() <= state.getLoginDaysClaimed();
            boolean claimableNow = canCheckInToday && spec.day() == state.getLoginDaysClaimed() + 1;
            days.add(new WelfareOverviewDto.NewbieDayDto(spec.day(), spec.title(), spec.summary(), claimed, claimableNow));
        }

        Set<Integer> claimedVipSet = parseIntSet(state.getClaimedVipGiftLevels());
        List<WelfareOverviewDto.VipTierDto> vipDtos = new ArrayList<>();
        for (VipTierSpec tier : VIP_TIERS) {
            if (tier.level() == 0) continue;
            vipDtos.add(new WelfareOverviewDto.VipTierDto(
                    tier.level(),
                    tier.requiredExp(),
                    tier.afkBonusPct(),
                    tier.extraQuickBattles(),
                    tier.giftSummary(),
                    perks.vipLevel() >= tier.level(),
                    claimedVipSet.contains(tier.level())
            ));
        }

        List<String> redeemed = redemptionRepo.findByPlayerIdOrderByRedeemedAtDesc(profile.getId()).stream()
                .map(GiftcodeRedemption::getCode)
                .toList();

        return new WelfareOverviewDto(
                state.getLoginDaysClaimed(),
                canCheckInToday,
                days,
                perks.vipLevel(),
                MAX_VIP_LEVEL,
                perks.vipExp(),
                perks.nextVipExp(),
                perks.afkBonusPct(),
                perks.extraQuickBattles(),
                vipDtos,
                redeemed,
                new ArrayList<>(GIFTCODES.keySet())
        );
    }

    @Transactional
    public WelfareClaimResultDto checkInNewbieDay() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        WelfareState state = getOrCreateState(profile.getId());
        LocalDate today = GameTime.today();

        if (state.getLoginDaysClaimed() >= MAX_NEWBIE_DAYS) {
            throw new IllegalStateException("Bạn đã nhận hết quà điểm danh 7 ngày tân thủ!");
        }
        if (today.equals(state.getLastCheckInDate())) {
            throw new IllegalStateException("Bạn đã điểm danh 7 ngày hôm nay rồi, hẹn gặp lại ngày mai!");
        }

        int nextDay = state.getLoginDaysClaimed() + 1;
        DayRewardSpec spec = NEWBIE_DAYS.get(nextDay - 1);

        state.setLoginDaysClaimed(nextDay);
        state.setLastCheckInDate(today);
        state.setVipExp(state.getVipExp() + spec.vipExp());
        state = welfareRepo.save(state);

        profile.setGold(profile.getGold() + spec.gold());
        profile.setHeroExp(profile.getHeroExp() + spec.heroExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + spec.stones());
        profile.setGems(profile.getGems() + spec.gems());
        profile.setSummonTickets(profile.getSummonTickets() + spec.tickets());
        playerRepo.save(profile);

        String bonusName = null;
        if (spec.item() != null) {
            inventoryService.addItem(profile.getId(), spec.item(), 1);
            bonusName = spec.item().getDisplayName();
        }

        int newVip = toVipPerks(state.getVipExp()).vipLevel();
        return new WelfareClaimResultDto(
                "Điểm danh " + spec.title() + " thành công!",
                spec.gold(), spec.heroExp(), spec.stones(), spec.gems(), spec.tickets(),
                spec.vipExp(), newVip, bonusName
        );
    }

    @Transactional
    public WelfareClaimResultDto claimVipGift(int vipLevel) {
        if (vipLevel < 1 || vipLevel > MAX_VIP_LEVEL) {
            throw new IllegalArgumentException("Cấp VIP không hợp lệ (1–" + MAX_VIP_LEVEL + ").");
        }
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        WelfareState state = getOrCreateState(profile.getId());
        int currentVip = toVipPerks(state.getVipExp()).vipLevel();
        if (currentVip < vipLevel) {
            throw new IllegalStateException("Bạn cần đạt VIP " + vipLevel + " để nhận gói quà này.");
        }

        Set<Integer> claimed = parseIntSet(state.getClaimedVipGiftLevels());
        if (claimed.contains(vipLevel)) {
            throw new IllegalStateException("Bạn đã nhận gói quà VIP " + vipLevel + " rồi.");
        }

        VipTierSpec spec = VIP_TIERS.get(vipLevel);
        claimed.add(vipLevel);
        state.setClaimedVipGiftLevels(claimed.stream().sorted().map(String::valueOf).collect(Collectors.joining(",")));
        welfareRepo.save(state);

        profile.setGold(profile.getGold() + spec.giftGold());
        profile.setGems(profile.getGems() + spec.giftGems());
        profile.setSummonTickets(profile.getSummonTickets() + spec.giftTickets());
        playerRepo.save(profile);

        String bonusName = null;
        if (spec.giftItem() != null) {
            inventoryService.addItem(profile.getId(), spec.giftItem(), 1);
            bonusName = spec.giftItem().getDisplayName();
        }

        return new WelfareClaimResultDto(
                "Đã nhận gói quà VIP " + vipLevel + "!",
                spec.giftGold(), 0L, 0L, spec.giftGems(), spec.giftTickets(),
                0L, currentVip, bonusName
        );
    }

    @Transactional
    public WelfareClaimResultDto redeemGiftcode(String rawCode) {
        String code = rawCode == null ? "" : rawCode.trim().toUpperCase();
        if (code.isEmpty()) {
            throw new IllegalArgumentException("Vui lòng nhập mã Giftcode.");
        }
        GiftcodeSpec spec = GIFTCODES.get(code);
        if (spec == null && !ALL_RESOURCES_CODE.equals(code)) {
            throw new IllegalArgumentException("Mã Giftcode \"" + code + "\" không hợp lệ hoặc đã hết hạn.");
        }

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        if (redemptionRepo.existsByPlayerIdAndCodeIgnoreCase(profile.getId(), code)) {
            throw new IllegalStateException("Bạn đã sử dụng mã Giftcode \"" + code + "\" rồi.");
        }

        GiftcodeRedemption redemption = new GiftcodeRedemption();
        redemption.setPlayerId(profile.getId());
        redemption.setCode(code);
        redemption.setRedeemedAt(Instant.now());
        redemptionRepo.save(redemption);
        if (spec == null) return grantAllResources(profile);

        WelfareState state = getOrCreateState(profile.getId());
        state.setVipExp(state.getVipExp() + spec.vipExp());
        state = welfareRepo.save(state);

        profile.setGold(profile.getGold() + spec.gold());
        profile.setHeroExp(profile.getHeroExp() + spec.heroExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + spec.stones());
        profile.setGems(profile.getGems() + spec.gems());
        profile.setSummonTickets(profile.getSummonTickets() + spec.tickets());
        playerRepo.save(profile);

        String bonusName = null;
        if (spec.item() != null) {
            inventoryService.addItem(profile.getId(), spec.item(), 1);
            bonusName = spec.item().getDisplayName();
        }

        int newVip = toVipPerks(state.getVipExp()).vipLevel();
        return new WelfareClaimResultDto(
                "Đổi mã [" + spec.code() + " — " + spec.label() + "] thành công!",
                spec.gold(), spec.heroExp(), spec.stones(), spec.gems(), spec.tickets(),
                spec.vipExp(), newVip, bonusName
        );
    }

    private WelfareClaimResultDto grantAllResources(PlayerProfile profile) {
        int kinds = rewardService.grantAllResources(profile, ALL_RESOURCES_AMOUNT);
        profile.setTalentEssence(profile.getTalentEssence() + ALL_RESOURCES_AMOUNT); // Tinh Hoa Thiên Phú không có trong TAB_Item
        playerRepo.save(profile);
        guildMemberRepo.findByPlayerId(profile.getId()).ifPresent(m -> { // Xu Bang, chỉ có khi đang ở trong Guild
            m.setGuildCoins(m.getGuildCoins() + ALL_RESOURCES_AMOUNT);
            guildMemberRepo.save(m);
        });
        long n = ALL_RESOURCES_AMOUNT;
        return new WelfareClaimResultDto(
                "Đổi mã [" + ALL_RESOURCES_CODE + "] thành công! " + (kinds + 1) + " loại tài nguyên, mỗi loại +1 tỷ.",
                n, n, n, n, (int) n, 0L, getVipPerks(profile.getId()).vipLevel(), null);
    }

    private WelfareState getOrCreateState(Long playerId) {
        // Serialize every WelfareState read/create/update path for this player, including
        // addVipExp(), which may be called without a caller-held profile lock.
        playerRepo.findByIdForUpdate(playerId)
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));

        return welfareRepo.findByPlayerId(playerId).orElseGet(() -> {
            WelfareState created = new WelfareState();
            created.setPlayerId(playerId);
            created.setLoginDaysClaimed(0);
            created.setLastCheckInDate(null);
            created.setVipExp(0L);
            created.setClaimedVipGiftLevels("");
            return welfareRepo.save(created);
        });
    }

    private VipPerks toVipPerks(long vipExp) {
        VipTierSpec active = VIP_TIERS.get(0);
        for (VipTierSpec tier : VIP_TIERS) {
            if (vipExp >= tier.requiredExp()) {
                active = tier;
            }
        }
        long nextExp = active.level() >= MAX_VIP_LEVEL
                ? VIP_TIERS.get(MAX_VIP_LEVEL).requiredExp()
                : VIP_TIERS.get(active.level() + 1).requiredExp();
        return new VipPerks(active.level(), vipExp, nextExp, active.afkBonusPct(), active.extraQuickBattles());
    }

    private Set<Integer> parseIntSet(String raw) {
        if (raw == null || raw.isBlank()) {
            return new HashSet<>();
        }
        return Arrays.stream(raw.split(","))
                .filter(s -> !s.isBlank())
                .map(Integer::parseInt)
                .collect(Collectors.toCollection(HashSet::new));
    }
}
