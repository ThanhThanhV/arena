package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.StageDefinition;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.AfkClaimResultDto;
import com.academy.arena.dto.AfkStatusDto;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;

@Service
public class AfkService {

    public static final long MAX_AFK_SECONDS = 12L * 3600L;
    /** Tốc chiến theo bản gốc: 1 lần miễn phí + mua thêm 3 lần bằng Kim Cương mỗi ngày (VIP được thêm lượt). */
    public static final int MAX_DAILY_QUICK_BATTLES = 4;
    /** Giá Kim Cương theo lượt đã dùng trong ngày (0 = miễn phí); lượt VIP vượt quá bảng dùng giá cuối. */
    public static final long[] QUICK_BATTLE_GEM_COSTS = {0L, 50L, 80L, 120L};
    /** Rơi thêm khi treo máy: 1 Vé Triệu Hồi Thường / 120 phút, 1 Điểm Tình Bạn / 30 phút. */
    public static final int MINUTES_PER_NORMAL_TICKET = 120;
    public static final int MINUTES_PER_FRIENDSHIP_POINT = 30;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final GameCatalog catalog;
    private final WelfareService welfareService;
    private final QuestService questService;

    public AfkService(PlayerBootstrapService bootstrapService,
                      PlayerProfileRepository playerRepo,
                      GameCatalog catalog,
                      WelfareService welfareService,
                      QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.catalog = catalog;
        this.welfareService = welfareService;
        this.questService = questService;
    }

    public AfkStatusDto getAfkStatus(PlayerProfile profile) {
        int effectiveStage = Math.max(1, Math.min(catalog.getAllStages().size(), profile.getHighestClearedStage() + 1));
        StageDefinition stage = catalog.getStage(effectiveStage);
        double vipMult = 1.0 + welfareService.getVipPerks(profile.getId()).afkBonusPct();

        double exactGoldPerMin = stage.afkGoldPerMin() * vipMult;
        double exactExpPerMin = stage.afkExpPerMin() * vipMult;
        double exactStonesPerMin = stage.afkStonesPerMin() * vipMult;

        long elapsed = Math.max(0L, Duration.between(profile.getLastAfkClaimAt(), Instant.now()).getSeconds());
        long capped = Math.min(MAX_AFK_SECONDS, elapsed);
        double minutes = capped / 60.0;

        long gold = Math.round(exactGoldPerMin * minutes);
        long exp = Math.round(exactExpPerMin * minutes);
        long stones = Math.round(exactStonesPerMin * minutes);

        int usedToday = quickBattlesUsedToday(profile);
        int maxDaily = MAX_DAILY_QUICK_BATTLES + welfareService.getVipPerks(profile.getId()).extraQuickBattles();

        return new AfkStatusDto(
                capped,
                MAX_AFK_SECONDS,
                gold,
                exp,
                stones,
                exactGoldPerMin,
                exactExpPerMin,
                exactStonesPerMin,
                stage.stageCode(),
                (int) (capped / 60L / MINUTES_PER_NORMAL_TICKET),
                (int) (capped / 60L / MINUTES_PER_FRIENDSHIP_POINT),
                usedToday,
                maxDaily,
                usedToday >= maxDaily ? -1L : quickBattleGemCost(usedToday)
        );
    }

    public static long quickBattleGemCost(int usedToday) {
        int idx = Math.max(0, Math.min(QUICK_BATTLE_GEM_COSTS.length - 1, usedToday));
        return QUICK_BATTLE_GEM_COSTS[idx];
    }

    private static int quickBattlesUsedToday(PlayerProfile profile) {
        return GameTime.today().equals(profile.getQuickBattleResetDate()) ? profile.getQuickBattleUsedToday() : 0;
    }

    @Transactional
    public AfkClaimResultDto claimAfkRewards() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        AfkStatusDto status = getAfkStatus(profile);
        if (status.accruedGold() <= 0 && status.accruedExp() <= 0 && status.accruedStones() <= 0) {
            throw new IllegalStateException("Rương AFK chưa tích lũy đủ tài nguyên, hãy chờ thêm một chút.");
        }

        profile.setGold(profile.getGold() + status.accruedGold());
        profile.setHeroExp(profile.getHeroExp() + status.accruedExp());
        profile.setBreakthroughStones(profile.getBreakthroughStones() + status.accruedStones());
        profile.setNormalSummonTickets(profile.getNormalSummonTickets() + status.accruedNormalTickets());
        profile.setFriendshipPoints(profile.getFriendshipPoints() + status.accruedFriendshipPoints());
        profile.setLastAfkClaimAt(Instant.now());
        playerRepo.save(profile);
        questService.recordAfkClaim(profile.getId());

        return new AfkClaimResultDto(status.accruedGold(), status.accruedExp(), status.accruedStones(), false,
                status.accruedNormalTickets(), status.accruedFriendshipPoints(), 0L);
    }

    @Transactional
    public AfkClaimResultDto quickBattle() {
        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        LocalDate today = GameTime.today();
        if (!today.equals(profile.getQuickBattleResetDate())) {
            profile.setQuickBattleResetDate(today);
            profile.setQuickBattleUsedToday(0);
        }
        WelfareService.VipPerks vip = welfareService.getVipPerks(profile.getId());
        int maxDaily = MAX_DAILY_QUICK_BATTLES + vip.extraQuickBattles();
        if (profile.getQuickBattleUsedToday() >= maxDaily) {
            throw new IllegalStateException("Bạn đã hết lượt Tốc Chiến hôm nay (" + maxDaily + "/" + maxDaily + ").");
        }
        long gemCost = quickBattleGemCost(profile.getQuickBattleUsedToday());
        if (profile.getGems() < gemCost) {
            throw new IllegalStateException("Không đủ Kim Cương để Tốc Chiến (cần " + gemCost + ").");
        }

        int effectiveStage = Math.max(1, Math.min(catalog.getAllStages().size(), profile.getHighestClearedStage() + 1));
        StageDefinition stage = catalog.getStage(effectiveStage);
        double vipMult = 1.0 + vip.afkBonusPct();

        // 120 minutes of AFK rewards instantly (+ VIP bonus)
        long gold = Math.round(stage.afkGoldPerMin() * 120.0 * vipMult);
        long exp = Math.round(stage.afkExpPerMin() * 120.0 * vipMult);
        long stones = Math.round(stage.afkStonesPerMin() * 120.0 * vipMult);

        profile.setGold(profile.getGold() + gold);
        profile.setHeroExp(profile.getHeroExp() + exp);
        profile.setBreakthroughStones(profile.getBreakthroughStones() + stones);
        int tickets = 120 / MINUTES_PER_NORMAL_TICKET;
        int friendship = 120 / MINUTES_PER_FRIENDSHIP_POINT;
        profile.setNormalSummonTickets(profile.getNormalSummonTickets() + tickets);
        profile.setFriendshipPoints(profile.getFriendshipPoints() + friendship);
        profile.setGems(profile.getGems() - gemCost);
        profile.setQuickBattleUsedToday(profile.getQuickBattleUsedToday() + 1);
        playerRepo.save(profile);
        questService.recordAfkClaim(profile.getId());

        return new AfkClaimResultDto(gold, exp, stones, true, tickets, friendship, gemCost);
    }
}
