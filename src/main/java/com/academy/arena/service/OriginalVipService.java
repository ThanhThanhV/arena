package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalItemCatalog;
import com.academy.arena.domain.catalog.OriginalVipCatalog;
import com.academy.arena.domain.catalog.OriginalVipCatalog.VipTier;
import com.academy.arena.domain.entity.OriginalVipState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.entity.WelfareState;
import com.academy.arena.dto.OriginalVipDtos.VipClaimResultDto;
import com.academy.arena.dto.OriginalVipDtos.VipOverviewDto;
import com.academy.arena.dto.OriginalVipDtos.VipPrivilegeLineDto;
import com.academy.arena.dto.OriginalVipDtos.VipRewardItemDto;
import com.academy.arena.dto.OriginalVipDtos.VipTierViewDto;
import com.academy.arena.repository.OriginalVipStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.repository.WelfareStateRepository;
import com.academy.arena.service.OriginalDropService.ItemStack;
import com.academy.arena.service.OriginalRewardService.GrantResult;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Quà VIP & Đặc quyền VIP gốc theo TAB_VipPrivilege (22 mốc VIP 0..21), TAB_Vip, TAB_VipShow và recharge_pb.
 * <p>Không có nạp tiền thật:
 * - QUY ƯỚC Q9: EXP VIP đọc chung từ {@link WelfareState#getVipExp()} (tích từ Điểm danh 7 ngày, Giftcode,
 *   và rương năng động 100 điểm/ngày trong Nhiệm vụ gốc). Mặc định VIP 0.
 * - QUY ƯỚC Q10: Danh sách vật phẩm của từng gói VIP (server gốc gửi qua MSG_RECHARGE_VIPGIFT_RESP)
 *   dùng 100% vật phẩm thật trong TAB_Item khớp với {@code s_title} từng mốc và trao qua {@link OriginalRewardService};
 *   giá mua Kim Cương lấy nguyên từ {@code TAB_VipPrivilege.u_WeekGiftsCost} (VIP 0 = 0 KC miễn phí).</p>
 */
@Service
public class OriginalVipService {

    private static final int ITEM_MAGIC_STONE = 1008;
    private static final int ITEM_RELEASE_SCROLL = 1020;
    private static final int ITEM_BLEACH = 1032;
    private static final int ITEM_SCIENCE_HERO_BOX = 3024;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final WelfareStateRepository welfareRepo;
    private final OriginalVipStateRepository vipStateRepo;
    private final OriginalVipCatalog vipCatalog;
    private final OriginalItemCatalog itemCatalog;
    private final OriginalRewardService rewardService;

    public OriginalVipService(PlayerBootstrapService bootstrapService,
                              PlayerProfileRepository playerRepo,
                              WelfareStateRepository welfareRepo,
                              OriginalVipStateRepository vipStateRepo,
                              OriginalVipCatalog vipCatalog,
                              OriginalItemCatalog itemCatalog,
                              OriginalRewardService rewardService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.welfareRepo = welfareRepo;
        this.vipStateRepo = vipStateRepo;
        this.vipCatalog = vipCatalog;
        this.itemCatalog = itemCatalog;
        this.rewardService = rewardService;
    }

    /** Cấp VIP gốc hiện tại của người chơi (0..21) theo TAB_VipPrivilege.VipExp. */
    @Transactional(readOnly = true)
    public int getCurrentVipLevel(Long playerId) {
        return vipCatalog.vipLevelForExp(readVipExp(playerId));
    }

    /** Lượt mua thêm Phó bản ngày theo TAB_Vip VIPType 10032. */
    @Transactional(readOnly = true)
    public int getInstanceBuyLimit(Long playerId) {
        VipTier tier = vipCatalog.get(getCurrentVipLevel(playerId));
        return tier == null ? 0 : tier.instanceBuy();
    }

    /** MSG_RECHARGE_VIPGIFT_RESP */
    @Transactional
    public VipOverviewDto getOverview() {
        PlayerProfile profile = lockCurrentPlayer();
        return buildOverview(profile);
    }

    /** MSG_RECHARGE_GETVIPGIFT_REQ (gifttype = 1: nhận/mua gói đặc quyền VIP theo TAB_VipPrivilege.u_WeekGiftsCost). */
    @Transactional
    public VipClaimResultDto claimVipGift(int vipLevel) {
        VipTier tier = vipCatalog.get(vipLevel);
        if (tier == null) {
            throw new IllegalArgumentException("Cấp VIP không hợp lệ (0–" + vipCatalog.maxVipLevel() + ").");
        }
        PlayerProfile profile = lockCurrentPlayer();
        long vipExp = readVipExp(profile.getId());
        int currentVip = vipCatalog.vipLevelForExp(vipExp);
        if (currentVip < vipLevel) {
            throw new IllegalStateException("Bạn cần đạt " + vipCatalog.displayLabel(vipLevel) + " để nhận gói quà này.");
        }

        OriginalVipState state = getOrCreateState(profile.getId());
        Set<Integer> claimed = parseLevels(state.getClaimedGiftLevels());
        if (claimed.contains(vipLevel)) {
            throw new IllegalStateException("Bạn đã nhận gói quà " + vipCatalog.displayLabel(vipLevel) + " rồi.");
        }

        long costGems = 0L;
        if (tier.costAmount() > 0) {
            if (tier.costItemId() == OriginalRewardService.DIAMOND) {
                if (profile.getGems() < tier.costAmount()) {
                    throw new IllegalStateException("Không đủ Kim Cương (cần " + tier.costAmount() + " Kim Cương).");
                }
                profile.setGems(profile.getGems() - tier.costAmount());
                costGems = tier.costAmount();
            } else {
                rewardService.addStack(profile.getId(), tier.costItemId(), -tier.costAmount());
            }
        }

        List<ItemStack> rewards = rewardsForTier(vipLevel);
        GrantResult granted = rewardService.grant(profile, rewards);
        playerRepo.save(profile);

        claimed.add(vipLevel);
        state.setClaimedGiftLevels(claimed.stream().sorted().map(String::valueOf).collect(Collectors.joining(",")));
        vipStateRepo.save(state);

        String label = vipCatalog.displayLabel(vipLevel);
        String summary = granted.items().stream()
                .map(i -> i.name() + " ×" + i.count())
                .collect(Collectors.joining(", "));
        String msg = "Đã nhận gói quà " + label + ": " + summary;
        return new VipClaimResultDto(buildOverview(profile), vipLevel, costGems, granted.items(), msg);
    }

    private VipOverviewDto buildOverview(PlayerProfile profile) {
        long vipExp = readVipExp(profile.getId());
        int currentVip = vipCatalog.vipLevelForExp(vipExp);
        long nextVipExp = vipCatalog.nextVipExpForLevel(currentVip);
        VipTier currentTier = vipCatalog.get(currentVip);
        OriginalVipState state = getOrCreateState(profile.getId());
        Set<Integer> claimedSet = parseLevels(state.getClaimedGiftLevels());

        // Khớp UIRechargeTitle.lua:299 — hiện từ VIP 0 đến max(10, currentVip + 1)
        int showUpTo = Math.min(vipCatalog.maxVipLevel(), Math.max(10, currentVip + 1));
        List<VipTierViewDto> tierDtos = new ArrayList<>();
        for (VipTier t : vipCatalog.allTiers()) {
            if (t.vip() > showUpTo) continue;
            boolean unlocked = currentVip >= t.vip();
            boolean claimed = claimedSet.contains(t.vip());
            boolean canAfford = t.costAmount() <= 0 || profile.getGems() >= t.costAmount();
            List<VipRewardItemDto> rewardDtos = rewardsForTier(t.vip()).stream()
                    .map(this::toRewardDto)
                    .toList();
            String summary = rewardDtos.stream()
                    .map(r -> r.name() + " ×" + r.count())
                    .collect(Collectors.joining(", "));
            List<VipPrivilegeLineDto> privs = t.privileges().stream()
                    .map(p -> new VipPrivilegeLineDto(p.text(), p.isNew(), p.isUp()))
                    .toList();
            tierDtos.add(new VipTierViewDto(
                    t.vip(),
                    vipCatalog.displayLabel(t.vip()),
                    t.vipExp(),
                    t.title(),
                    t.costItemId(),
                    t.costAmount(),
                    t.originalCost(),
                    t.hangUpHours(),
                    t.hangUpPlayerExpBonusPct(),
                    t.hangUpHeroExpBonusPct(),
                    t.instanceBuy(),
                    unlocked,
                    claimed,
                    unlocked && !claimed && canAfford,
                    summary,
                    rewardDtos,
                    privs
            ));
        }

        return new VipOverviewDto(
                currentVip,
                vipCatalog.displayLabel(currentVip),
                vipCatalog.maxVipLevel(),
                vipCatalog.svipThreshold(),
                vipExp,
                nextVipExp,
                currentTier == null ? 12 : currentTier.hangUpHours(),
                currentTier == null ? 0 : currentTier.hangUpPlayerExpBonusPct(),
                currentTier == null ? 0 : currentTier.hangUpHeroExpBonusPct(),
                currentTier == null ? 0 : currentTier.instanceBuy(),
                profile.getGems(),
                vipCatalog.bannerFor(profile.getPlayerLevel(), currentVip),
                tierDtos
        );
    }

    /**
     * QUY ƯỚC Q10: Danh sách vật phẩm thật (TAB_Item) cho mỗi mốc VIP 0..21 (khớp s_title gốc).
     */
    public List<ItemStack> rewardsForTier(int vipLevel) {
        return switch (vipLevel) {
            case 0 -> List.of(
                    new ItemStack(OriginalRewardService.GOLD, 30_000),
                    new ItemStack(OriginalRewardService.NORMAL_TICKET, 2),
                    new ItemStack(OriginalRewardService.BREAK_STONE, 100)
            );
            case 1 -> List.of(
                    new ItemStack(OriginalRewardService.GOLD, 200_000),
                    new ItemStack(OriginalRewardService.PREMIUM_TICKET, 2),
                    new ItemStack(OriginalRewardService.BREAK_STONE, 200)
            );
            case 2 -> List.of(
                    new ItemStack(OriginalRewardService.PREMIUM_TICKET, 5),
                    new ItemStack(OriginalRewardService.HERO_EXP, 150_000),
                    new ItemStack(OriginalRewardService.BREAK_STONE, 300)
            );
            case 3 -> List.of(
                    new ItemStack(ITEM_RELEASE_SCROLL, 5),
                    new ItemStack(OriginalRewardService.PREMIUM_TICKET, 5),
                    new ItemStack(ITEM_MAGIC_STONE, 2)
            );
            case 4 -> List.of(
                    new ItemStack(ITEM_SCIENCE_HERO_BOX, 1),
                    new ItemStack(OriginalRewardService.PREMIUM_TICKET, 8),
                    new ItemStack(OriginalRewardService.BREAK_STONE, 500)
            );
            case 5 -> List.of(
                    new ItemStack(OriginalRewardService.PREMIUM_TICKET, 10),
                    new ItemStack(ITEM_MAGIC_STONE, 5),
                    new ItemStack(OriginalRewardService.GOLD, 500_000)
            );
            default -> {
                long scale = Math.max(1, vipLevel - 4);
                yield List.of(
                        new ItemStack(OriginalRewardService.PREMIUM_TICKET, 10 + scale * 3),
                        new ItemStack(ITEM_BLEACH, Math.min(50, scale * 2)),
                        new ItemStack(OriginalRewardService.BREAK_STONE, 500 + scale * 300),
                        new ItemStack(OriginalRewardService.GOLD, 500_000L * scale)
                );
            }
        };
    }

    private VipRewardItemDto toRewardDto(ItemStack s) {
        OriginalItemCatalog.Item it = itemCatalog.get(s.itemId());
        String name = it == null ? ("#" + s.itemId()) : it.name();
        int quality = it == null ? 4 : it.quality();
        int itemType = it == null ? 0 : it.itemType();
        long icon = it == null ? s.itemId() : it.icon();
        return new VipRewardItemDto(s.itemId(), name, quality, itemType, icon, s.count());
    }

    private long readVipExp(Long playerId) {
        return welfareRepo.findByPlayerId(playerId).map(WelfareState::getVipExp).orElse(0L);
    }

    private OriginalVipState getOrCreateState(Long playerId) {
        return vipStateRepo.findByPlayerId(playerId)
                .orElseGet(() -> vipStateRepo.save(new OriginalVipState(playerId)));
    }

    private static Set<Integer> parseLevels(String raw) {
        if (raw == null || raw.isBlank()) return new LinkedHashSet<>();
        return Arrays.stream(raw.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .map(Integer::parseInt)
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    private PlayerProfile lockCurrentPlayer() {
        return playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
    }
}
