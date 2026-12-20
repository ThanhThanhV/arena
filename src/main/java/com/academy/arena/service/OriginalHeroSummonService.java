package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonResultDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonStateDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.util.GameTime;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Executor Triệu Hồi 97 tướng gốc bám trực tiếp bảng APK:
 * TAB_WildCatch (banner/chi phí/điểm), TAB_Drop (weighted DropID),
 * TAB_WildCatchLv (pity 10 lượt 5★ & 140 lượt 5★ hiếm), TAB_WildCatchLucky (1000 điểm đổi DropID 2053).
 * Luôn tạo OriginalHeroInstance, không bao giờ gọi GameCatalog/HeroInstance prototype.
 */
@Service
public class OriginalHeroSummonService {

    public static final int MAX_HERO_SLOTS = 500;
    public static final int PITY_FIVE_STAR_STEP = 10;
    public static final int PITY_SS_STEP = 140;

    private static final long BANNER_NORMAL_ONE = 1L;
    private static final long BANNER_NORMAL_TEN = 2L;
    private static final long BANNER_FRIEND_ONE = 3L;
    private static final long BANNER_FRIEND_TEN = 4L;
    private static final long BANNER_PREMIUM_ONE = 5L;
    private static final long BANNER_PREMIUM_TEN = 6L;

    private static final long DROP_PREMIUM_3STAR = 2030L;
    private static final long DROP_PREMIUM_4STAR = 2040L;
    private static final long DROP_PREMIUM_5STAR_REGULAR = 2051L;
    private static final long DROP_PREMIUM_5STAR_RARE = 2052L;
    private static final long DROP_PREMIUM_5STAR_ALL = 2053L;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final OriginalHeroInstanceRepository instanceRepo;
    private final OriginalHeroSummonCatalog summonCatalog;
    private final OriginalHeroCatalog heroCatalog;
    private final QuestService questService;
    private OriginalMissionService missionService;

    private OriginalSummonStorageService storageService;

    @Autowired(required = false)
    public void setMissionService(OriginalMissionService missionService) {
        this.missionService = missionService;
    }

    @Autowired(required = false)
    public void setStorageService(OriginalSummonStorageService storageService) {
        this.storageService = storageService;
    }
    private final Set<Long> rareFiveStarHeroIds;
    private final int luckyGoal;
    private final long luckyDropId;

    public OriginalHeroSummonService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepo,
            OriginalHeroInstanceRepository instanceRepo,
            OriginalHeroSummonCatalog summonCatalog,
            OriginalHeroCatalog heroCatalog,
            QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.instanceRepo = instanceRepo;
        this.summonCatalog = summonCatalog;
        this.heroCatalog = heroCatalog;
        this.questService = questService;

        Set<Long> rareIds = new HashSet<>();
        for (JsonNode row : summonCatalog.getDropPool(DROP_PREMIUM_5STAR_RARE)) {
            if (row.path("type").asInt() == 1) {
                rareIds.add(row.path("itemId").asLong());
            }
        }
        this.rareFiveStarHeroIds = Set.copyOf(rareIds);

        JsonNode lucky = summonCatalog.getLuckyRewards().path(0);
        this.luckyGoal = lucky.path("cumulative").asInt(1000);
        this.luckyDropId = lucky.path("dropId").asLong(DROP_PREMIUM_5STAR_ALL);
    }

    @Transactional
    public OriginalSummonStateDto getState() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        return toState(profile);
    }

    @Transactional
    public OriginalSummonResultDto summon(SummonBanner banner, int count) {
        return summon(banner, count, false);
    }

    /** toShards = chế độ "Lưu kho" (xem {@link OriginalSummonStorageService}). */
    @Transactional
    public OriginalSummonResultDto summon(SummonBanner banner, int count, boolean toShards) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ triệu hồi x1 hoặc x10.");
        }
        SummonBanner targetBanner = banner == null ? SummonBanner.PREMIUM : banner;

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        boolean shards = toShards && storageService != null;
        if (!shards) ensureCapacity(profile.getId(), count);

        JsonNode bannerCfg = summonCatalog.getBanner(bannerConfigId(targetBanner, count));
        LocalDate today = GameTime.today();

        boolean usedFree = false;
        int ticketsSpent = 0;
        long gemsSpent = 0L;
        int friendshipSpent = 0;

        switch (targetBanner) {
            case NORMAL -> {
                if (count == 1 && !today.equals(profile.getLastFreeNormalSummon())) {
                    usedFree = true;
                    profile.setLastFreeNormalSummon(today);
                } else {
                    int cost = bannerCfg.path("itemCost").path("count").asInt(count);
                    if (profile.getNormalSummonTickets() < cost) {
                        throw new IllegalStateException("Không đủ Vé Triệu Hồi Thường (cần " + cost + ").");
                    }
                    profile.setNormalSummonTickets(profile.getNormalSummonTickets() - cost);
                    ticketsSpent = cost;
                }
            }
            case FRIENDSHIP -> {
                int cost = bannerCfg.path("itemCost").path("count").asInt(count * 100);
                if (profile.getFriendshipPoints() < cost) {
                    throw new IllegalStateException("Không đủ Điểm Tình Bạn (cần " + cost + ").");
                }
                profile.setFriendshipPoints(profile.getFriendshipPoints() - cost);
                friendshipSpent = cost;
            }
            case PREMIUM -> {
                if (count == 1 && !today.equals(profile.getLastFreePremiumSummon())) {
                    usedFree = true;
                    profile.setLastFreePremiumSummon(today);
                } else if (count == 1) {
                    int ticketCost = bannerCfg.path("itemCost").path("count").asInt(1);
                    long gemCost = bannerCfg.path("alternativeCost").path("count").asLong(220L);
                    if (profile.getSummonTickets() >= ticketCost) {
                        profile.setSummonTickets(profile.getSummonTickets() - ticketCost);
                        ticketsSpent = ticketCost;
                    } else if (profile.getGems() >= gemCost) {
                        profile.setGems(profile.getGems() - gemCost);
                        gemsSpent = gemCost;
                    } else {
                        throw new IllegalStateException("Không đủ Vé Triệu Hồi Cao Cấp hoặc Kim Cương (cần " + gemCost + ").");
                    }
                } else {
                    int ticketCost = bannerCfg.path("itemCost").path("count").asInt(10);
                    long gemPerMissing = bannerCfg.path("alternativeCost").path("count").asLong(200L);
                    int useTickets = Math.min(profile.getSummonTickets(), ticketCost);
                    int missing = ticketCost - useTickets;
                    long needGems = missing * gemPerMissing;
                    if (profile.getGems() < needGems) {
                        throw new IllegalStateException("Không đủ Vé Cao Cấp / Kim Cương (cần thêm " + needGems + " Kim Cương).");
                    }
                    profile.setSummonTickets(profile.getSummonTickets() - useTickets);
                    profile.setGems(profile.getGems() - needGems);
                    ticketsSpent = useTickets;
                    gemsSpent = needGems;
                }
            }
        }

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }

        List<OriginalSummonPullDto> pulls = new ArrayList<>(count);
        for (int i = 0; i < count; i++) {
            PullRoll roll = executeSingleRoll(profile, targetBanner, bannerCfg, usedFree && i == 0);
            pulls.add(persistPull(profile.getId(), roll, ownedBefore));
        }

        if (shards) pulls = new ArrayList<>(storageService.storeAsShards(profile.getId(), pulls));

        int pointsGained = bannerCfg.path("pointsPerPull").asInt(0);
        if (pointsGained > 0) {
            profile.setSummonPoints(profile.getSummonPoints() + pointsGained);
        }
        playerRepo.save(profile);
        questService.recordSummon(profile.getId(), count);
        if (missionService != null) {
            missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_SUMMON, count);
            if (targetBanner == SummonBanner.PREMIUM) {
                missionService.recordProgress(profile.getId(), OriginalMissionService.TYPE_PREMIUM_SUMMON, count);
            }
        }

        return new OriginalSummonResultDto(
                targetBanner.name(),
                count,
                usedFree,
                ticketsSpent,
                gemsSpent,
                friendshipSpent,
                pointsGained,
                pulls,
                toState(profile)
        );
    }

    @Transactional
    public OriginalSummonResultDto redeemLuckyBox() {
        return redeemLuckyBox(false);
    }

    @Transactional
    public OriginalSummonResultDto redeemLuckyBox(boolean toShards) {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayerForUpdate();
        boolean shards = toShards && storageService != null;
        if (!shards) ensureCapacity(profile.getId(), 1);

        if (profile.getSummonPoints() < luckyGoal) {
            throw new IllegalStateException("Cần đủ " + luckyGoal + " điểm triệu hồi để đổi rương 5★.");
        }
        profile.setSummonPoints(profile.getSummonPoints() - luckyGoal);

        Set<Long> ownedBefore = new HashSet<>();
        for (OriginalHeroInstance inst : instanceRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            ownedBefore.add(inst.getOriginalHeroId());
        }

        long heroId = rollWeightedHeroId(luckyDropId);
        PullRoll roll = new PullRoll(heroId, luckyDropId, true, rareFiveStarHeroIds.contains(heroId));
        OriginalSummonPullDto pull = persistPull(profile.getId(), roll, ownedBefore);
        if (shards) pull = storageService.storeAsShards(profile.getId(), List.of(pull)).get(0);
        playerRepo.save(profile);

        return new OriginalSummonResultDto(
                "LUCKY_BOX",
                1,
                false,
                0,
                0L,
                0,
                -luckyGoal,
                List.of(pull),
                toState(profile)
        );
    }

    private PullRoll executeSingleRoll(PlayerProfile profile, SummonBanner banner, JsonNode bannerCfg, boolean isDailyFree) {
        if (banner == SummonBanner.NORMAL) {
            long dropId;
            if (isDailyFree) {
                dropId = profile.getOriginalNormalPulls() == 0
                        ? bannerCfg.path("firstFreeDropId").asLong(1001L)
                        : bannerCfg.path("dailyFreeDropId").asLong(1002L);
            } else {
                dropId = bannerCfg.path("dropIds").path(0).asLong(1050L);
            }
            profile.setOriginalNormalPulls(profile.getOriginalNormalPulls() + 1);
            long heroId = rollWeightedHeroId(dropId);
            return new PullRoll(heroId, dropId, false, rareFiveStarHeroIds.contains(heroId));
        }

        if (banner == SummonBanner.FRIENDSHIP) {
            long dropId = bannerCfg.path("dropIds").path(0).asLong(3050L);
            long heroId = rollWeightedHeroId(dropId);
            return new PullRoll(heroId, dropId, false, rareFiveStarHeroIds.contains(heroId));
        }

        // PREMIUM — tuân theo TAB_WildCatchLv (pity 10 lượt chắc chắn 5★, 140 lượt chắc chắn 5★ hiếm 2052)
        profile.setOriginalPremiumPulls(profile.getOriginalPremiumPulls() + 1);
        int nextPityStep = Math.min(PITY_FIVE_STAR_STEP, profile.getPityCounter() + 1);
        int nextSsStep = Math.min(PITY_SS_STEP, profile.getOriginalSsPityCounter() + 1);

        if (isDailyFree) {
            long freeDropId = bannerCfg.path("dailyFreeDropId").asLong(2002L);
            long heroId = rollWeightedHeroId(freeDropId);
            int stars = heroCatalog.getHero(heroId).path("initialStar").asInt(3);
            boolean isRare = rareFiveStarHeroIds.contains(heroId);
            updatePremiumPity(profile, stars >= 5, isRare, nextPityStep, nextSsStep);
            return new PullRoll(heroId, freeDropId, false, isRare);
        }

        JsonNode pityRow = findPityRow(nextPityStep);
        JsonNode ssPityRow = findPityRow(nextSsStep);
        int findSS = ssPityRow.path("findSS").asInt(0);
        int findSn = pityRow.path("findSn").asInt(0);
        int findAn = pityRow.path("findAn").asInt(0);

        ThreadLocalRandom rng = ThreadLocalRandom.current();

        // 1. Bảo hiểm 5★ hiếm (pool 2052) theo TAB_WildCatchLv.findSS (đạt 100% ở lượt 140)
        if (findSS > 0 && rng.nextInt(10_000) < findSS) {
            long heroId = rollWeightedHeroId(DROP_PREMIUM_5STAR_RARE);
            profile.setPityCounter(0);
            profile.setOriginalSsPityCounter(0);
            return new PullRoll(heroId, DROP_PREMIUM_5STAR_RARE, true, true);
        }

        // 2. Bảo hiểm 5★ theo TAB_WildCatchLv.findSn (đạt 100% ở lượt 10)
        if (findSn > 0 && rng.nextInt(10_000) < findSn) {
            long heroId = rollWeightedHeroId(DROP_PREMIUM_5STAR_ALL);
            boolean isRare = rareFiveStarHeroIds.contains(heroId);
            updatePremiumPity(profile, true, isRare, nextPityStep, nextSsStep);
            return new PullRoll(heroId, DROP_PREMIUM_5STAR_ALL, true, isRare);
        }

        // 3. Tỉ lệ nền banner Cao cấp theo TAB_WildCatchShow / TAB_Drop:
        //    10.00% 5★ (2051 thường 87.12% / 2052 hiếm 12.88%), 13.00% 4★ (hoặc nâng theo findAn), 77.00% 3★
        int tierRoll = rng.nextInt(10_000);
        if (tierRoll < 1_000) {
            long dropId = rng.nextInt(100_005) < 12_880 ? DROP_PREMIUM_5STAR_RARE : DROP_PREMIUM_5STAR_REGULAR;
            long heroId = rollWeightedHeroId(dropId);
            boolean isRare = dropId == DROP_PREMIUM_5STAR_RARE || rareFiveStarHeroIds.contains(heroId);
            updatePremiumPity(profile, true, isRare, nextPityStep, nextSsStep);
            return new PullRoll(heroId, dropId, false, isRare);
        }

        int fourStarChance = Math.max(1_300, findAn);
        if (tierRoll < 1_000 + fourStarChance) {
            long heroId = rollWeightedHeroId(DROP_PREMIUM_4STAR);
            updatePremiumPity(profile, false, false, nextPityStep, nextSsStep);
            return new PullRoll(heroId, DROP_PREMIUM_4STAR, findAn >= 10_000, false);
        }

        long heroId = rollWeightedHeroId(DROP_PREMIUM_3STAR);
        updatePremiumPity(profile, false, false, nextPityStep, nextSsStep);
        return new PullRoll(heroId, DROP_PREMIUM_3STAR, false, false);
    }

    private void updatePremiumPity(PlayerProfile profile, boolean gotFiveStar, boolean gotRareFiveStar, int nextPity, int nextSs) {
        if (gotFiveStar) {
            profile.setPityCounter(0);
        } else {
            profile.setPityCounter(nextPity);
        }
        if (gotRareFiveStar) {
            profile.setOriginalSsPityCounter(0);
        } else {
            profile.setOriginalSsPityCounter(nextSs);
        }
    }

    private JsonNode findPityRow(int level) {
        JsonNode pityLevels = summonCatalog.getPityLevels();
        int idx = Math.max(0, Math.min(pityLevels.size() - 1, level - 1));
        return pityLevels.path(idx);
    }

    long rollWeightedHeroId(long dropId) {
        List<JsonNode> pool = summonCatalog.getDropPool(dropId);
        long totalWeight = 0L;
        for (JsonNode row : pool) {
            totalWeight += row.path("weight").asLong(0L);
        }
        long roll = ThreadLocalRandom.current().nextLong(totalWeight);
        long acc = 0L;
        for (JsonNode row : pool) {
            acc += row.path("weight").asLong(0L);
            if (roll < acc) {
                return row.path("itemId").asLong();
            }
        }
        return pool.get(pool.size() - 1).path("itemId").asLong();
    }

    private OriginalSummonPullDto persistPull(long playerId, PullRoll roll, Set<Long> ownedBefore) {
        JsonNode hero = heroCatalog.getHero(roll.originalHeroId());
        int stars = hero.path("initialStar").asInt(1);
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(playerId);
        inst.setOriginalHeroId(roll.originalHeroId());
        inst.setLevel(1);
        inst.setBreakthrough(0);
        inst.setStars(stars);
        inst.setShards(0);
        inst = instanceRepo.save(inst);

        boolean isNew = ownedBefore.add(roll.originalHeroId());
        String origName = hero.path("originalName").asText("");
        String displayName = !origName.isBlank() ? origName : hero.path("name").asText("");
        return new OriginalSummonPullDto(
                inst.getId(),
                roll.originalHeroId(),
                displayName,
                origName,
                hero.path("race").asInt(),
                hero.path("type").asInt(),
                hero.path("quality").asInt(),
                stars,
                hero.path("modelId").asText(""),
                roll.dropId(),
                isNew,
                roll.pityTriggered(),
                roll.rareFiveStar()
        );
    }

    private void ensureCapacity(long playerId, int adding) {
        long current = instanceRepo.countByPlayerId(playerId);
        if (current + adding > MAX_HERO_SLOTS) {
            throw new IllegalStateException("Kho tướng gốc đã đầy (" + current + "/" + MAX_HERO_SLOTS + ").");
        }
    }

    private static long bannerConfigId(SummonBanner banner, int count) {
        return switch (banner) {
            case NORMAL -> count == 10 ? BANNER_NORMAL_TEN : BANNER_NORMAL_ONE;
            case FRIENDSHIP -> count == 10 ? BANNER_FRIEND_TEN : BANNER_FRIEND_ONE;
            case PREMIUM -> count == 10 ? BANNER_PREMIUM_TEN : BANNER_PREMIUM_ONE;
        };
    }

    private OriginalSummonStateDto toState(PlayerProfile p) {
        LocalDate today = GameTime.today();
        LocalDateTime now = GameTime.nowDateTime();
        long secondsLeft = Math.max(0L, Duration.between(now, today.plusDays(1).atStartOfDay()).getSeconds());
        long owned = instanceRepo.countByPlayerId(p.getId());

        JsonNode normal1 = summonCatalog.getBanner(BANNER_NORMAL_ONE);
        JsonNode normal10 = summonCatalog.getBanner(BANNER_NORMAL_TEN);
        JsonNode friend1 = summonCatalog.getBanner(BANNER_FRIEND_ONE);
        JsonNode friend10 = summonCatalog.getBanner(BANNER_FRIEND_TEN);
        JsonNode prem1 = summonCatalog.getBanner(BANNER_PREMIUM_ONE);
        JsonNode prem10 = summonCatalog.getBanner(BANNER_PREMIUM_TEN);

        return new OriginalSummonStateDto(
                p.getNormalSummonTickets(),
                p.getSummonTickets(),
                p.getGems(),
                p.getFriendshipPoints(),
                p.getSummonPoints(),
                luckyGoal,
                p.getSummonPoints() >= luckyGoal,
                owned,
                MAX_HERO_SLOTS,
                owned == 0,
                p.getPityCounter(),
                PITY_FIVE_STAR_STEP,
                Math.max(1, PITY_FIVE_STAR_STEP - p.getPityCounter()),
                p.getOriginalSsPityCounter(),
                PITY_SS_STEP,
                !today.equals(p.getLastFreeNormalSummon()),
                !today.equals(p.getLastFreePremiumSummon()),
                secondsLeft,
                normal1.path("itemCost").path("count").asInt(1),
                normal10.path("itemCost").path("count").asInt(10),
                prem1.path("itemCost").path("count").asInt(1),
                prem1.path("alternativeCost").path("count").asLong(220L),
                prem10.path("itemCost").path("count").asInt(10),
                prem10.path("alternativeCost").path("count").asLong(200L),
                friend1.path("itemCost").path("count").asInt(100),
                friend10.path("itemCost").path("count").asInt(1000)
        );
    }

    private record PullRoll(long originalHeroId, long dropId, boolean pityTriggered, boolean rareFiveStar) {
    }
}
