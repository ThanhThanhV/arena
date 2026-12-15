package com.academy.arena.service;

import com.academy.arena.util.GameTime;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.HeroTemplate;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.Rarity;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.SummonInfoDto;
import com.academy.arena.dto.SummonPullDto;
import com.academy.arena.dto.SummonResultDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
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
 * Triệu Hồi theo bản gốc Học Viện Bá Vương (Epic 11 / BL-51):
 * <ul>
 *   <li><b>Thường</b>: 1 lượt miễn phí mỗi ngày, sau đó Vé Triệu Hồi Thường. +1 điểm/lượt.</li>
 *   <li><b>Cao cấp</b>: 1 lượt miễn phí mỗi ngày, sau đó Vé Triệu Hồi (cao cấp) hoặc Kim Cương. +20 điểm/lượt.
 *       Bảo hiểm: trong {@value #PITY_THRESHOLD} lượt chắc chắn có 5★; quay x10 luôn có ít nhất 1 thẻ 5★.</li>
 *   <li><b>Tình bạn</b>: tốn {@value #FRIENDSHIP_COST_PER_PULL} Điểm Tình Bạn/lượt. +2 điểm/lượt.</li>
 *   <li>Đủ {@value #SUMMON_POINTS_GOAL} điểm triệu hồi đổi 1 tướng 5★ ngẫu nhiên.</li>
 * </ul>
 */
@Service
public class SummonService {

    public static final int PITY_THRESHOLD = 10;
    public static final int MAX_HERO_SLOTS = 500; // Kho tướng (các kho khác trong Túi không giới hạn)
    public static final long GEM_COST_SINGLE = 250L;
    public static final long GEM_COST_TEN = 2200L;
    public static final int FRIENDSHIP_COST_PER_PULL = 10;
    public static final int SUMMON_POINTS_GOAL = 1000;

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final GameCatalog catalog;
    private final QuestService questService;

    public SummonService(PlayerBootstrapService bootstrapService,
                         PlayerProfileRepository playerRepo,
                         HeroInstanceRepository heroRepo,
                         GameCatalog catalog,
                         QuestService questService) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.catalog = catalog;
        this.questService = questService;
    }

    /** Giữ tương thích API cũ: mặc định là banner Cao cấp. */
    @Transactional
    public SummonResultDto summon(int count) {
        return summon(count, SummonBanner.PREMIUM);
    }

    @Transactional
    public SummonInfoDto getInfo() {
        return toInfo(bootstrapService.getOrCreateDefaultPlayer());
    }

    @Transactional
    public SummonResultDto summon(int count, SummonBanner banner) {
        if (count != 1 && count != 10) {
            throw new IllegalArgumentException("Chỉ hỗ trợ quay x1 hoặc x10.");
        }
        if (banner == null) {
            banner = SummonBanner.PREMIUM;
        }

        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        ensureHeroSlots(profile, count);

        LocalDate today = GameTime.today();
        boolean usedFree = false;
        switch (banner) {
            case NORMAL -> {
                if (count == 1 && !today.equals(profile.getLastFreeNormalSummon())) {
                    profile.setLastFreeNormalSummon(today);
                    usedFree = true;
                } else if (profile.getNormalSummonTickets() >= count) {
                    profile.setNormalSummonTickets(profile.getNormalSummonTickets() - count);
                } else {
                    throw new IllegalStateException("Không đủ Vé Triệu Hồi Thường (cần " + count + ", có "
                            + profile.getNormalSummonTickets() + "). Nhận thêm từ Rương treo máy.");
                }
            }
            case PREMIUM -> {
                if (count == 1 && !today.equals(profile.getLastFreePremiumSummon())) {
                    profile.setLastFreePremiumSummon(today);
                    usedFree = true;
                } else if (profile.getSummonTickets() >= count) {
                    profile.setSummonTickets(profile.getSummonTickets() - count);
                } else {
                    long gemCost = count == 10 ? GEM_COST_TEN : GEM_COST_SINGLE;
                    if (profile.getGems() < gemCost) {
                        throw new IllegalStateException("Không đủ Vé Chiêu Mộ (" + count + ") hoặc Kim Cương (" + gemCost + ").");
                    }
                    profile.setGems(profile.getGems() - gemCost);
                }
            }
            case FRIENDSHIP -> {
                int cost = FRIENDSHIP_COST_PER_PULL * count;
                if (profile.getFriendshipPoints() < cost) {
                    throw new IllegalStateException("Không đủ Điểm Tình Bạn (cần " + cost + ", có "
                            + profile.getFriendshipPoints() + "). Nhận thêm từ Rương treo máy.");
                }
                profile.setFriendshipPoints(profile.getFriendshipPoints() - cost);
            }
        }

        List<SummonPullDto> pulls = new ArrayList<>();
        Set<String> seenInBatch = new HashSet<>();
        ThreadLocalRandom rng = ThreadLocalRandom.current();
        boolean hasFiveStarInBatch = false;

        for (int i = 0; i < count; i++) {
            Rarity rolledRarity;
            if (banner == SummonBanner.PREMIUM) {
                int nextPity = profile.getPityCounter() + 1;
                if (nextPity >= PITY_THRESHOLD || (count == 10 && i == count - 1 && !hasFiveStarInBatch)) {
                    rolledRarity = Rarity.SSR;
                } else {
                    rolledRarity = roll(banner, rng);
                }
                if (rolledRarity == Rarity.SSR) {
                    profile.setPityCounter(0);
                } else {
                    profile.setPityCounter(nextPity);
                }
            } else {
                rolledRarity = roll(banner, rng);
            }
            if (rolledRarity == Rarity.SSR) {
                hasFiveStarInBatch = true;
            }
            pulls.add(grantHero(profile, rolledRarity, seenInBatch, rng));
        }
        profile.setSummonPoints(profile.getSummonPoints() + banner.getPointsPerPull() * count);

        profile = playerRepo.save(profile);
        questService.recordSummon(profile.getId(), count);
        return new SummonResultDto(pulls, profile.getPityCounter(), profile.getSummonTickets(), profile.getGems(),
                banner.name(), usedFree, toInfo(profile));
    }

    /** Đổi {@value #SUMMON_POINTS_GOAL} điểm triệu hồi lấy 1 tướng 5★ ngẫu nhiên. */
    @Transactional
    public SummonResultDto redeemSummonPoints() {
        PlayerProfile profile = bootstrapService.getOrCreateDefaultPlayer();
        profile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        if (profile.getSummonPoints() < SUMMON_POINTS_GOAL) {
            throw new IllegalStateException("Cần " + SUMMON_POINTS_GOAL + " điểm triệu hồi (hiện có "
                    + profile.getSummonPoints() + ").");
        }
        ensureHeroSlots(profile, 1);
        profile.setSummonPoints(profile.getSummonPoints() - SUMMON_POINTS_GOAL);
        SummonPullDto pull = grantHero(profile, Rarity.SSR, new HashSet<>(), ThreadLocalRandom.current());
        profile = playerRepo.save(profile);
        return new SummonResultDto(List.of(pull), profile.getPityCounter(), profile.getSummonTickets(), profile.getGems(),
                "POINTS", false, toInfo(profile));
    }

    public void ensureHeroSlots(PlayerProfile profile, int count) {
        // Kiểm tra sức chứa Kho Tướng trước khi trừ vé / kim cương
        long currentHeroes = heroRepo.countByPlayerId(profile.getId());
        long remainingSlots = MAX_HERO_SLOTS - currentHeroes;
        if (remainingSlots < count) {
            throw new IllegalStateException(
                    "Kho tướng không đủ chỗ trống (" + currentHeroes + "/" + MAX_HERO_SLOTS
                            + ", cần " + count + " ô trống)! Hãy Tách mảnh, Phân rã hoặc Thức Tỉnh bớt tướng trước khi triệu hồi."
            );
        }
    }

    private static Rarity roll(SummonBanner banner, ThreadLocalRandom rng) {
        double roll = rng.nextDouble();
        if (roll < banner.getSsrRate()) {
            return Rarity.SSR;
        }
        if (roll < banner.getSsrRate() + banner.getSrRate()) {
            return Rarity.SR;
        }
        return Rarity.R;
    }

    private SummonPullDto grantHero(PlayerProfile profile, Rarity rarity, Set<String> seenInBatch, ThreadLocalRandom rng) {
        return grantHero(profile, rarity, null, null, seenInBatch, rng);
    }

    /**
     * Tạo 1 bản thể tướng cho người chơi (dùng chung cho Triệu Hồi Hệ / Tiệm hệ — Epic 13).
     * @param faction nếu khác null chỉ chọn tướng thuộc hệ này (không có thì nới sang mọi độ hiếm của hệ)
     * @param templateCode nếu khác null tạo đúng tướng này
     */
    @Transactional
    public SummonPullDto grantHero(PlayerProfile profile, Rarity rarity, com.academy.arena.domain.enums.Faction faction,
                                   String templateCode, Set<String> seenInBatch, ThreadLocalRandom rng) {
        // Guard this shared grant entry point too: callers must not be able to bypass the 500-slot cap.
        PlayerProfile lockedProfile = playerRepo.findByIdForUpdate(profile.getId()).orElseThrow();
        ensureHeroSlots(lockedProfile, 1);

        List<HeroTemplate> pool = catalog.getHeroesByRarity(rarity);
        if (templateCode != null) {
            pool = List.of(catalog.getHero(templateCode));
        } else if (faction != null) {
            List<HeroTemplate> byFaction = pool.stream().filter(h -> h.faction() == faction).toList();
            pool = byFaction.isEmpty()
                    ? catalog.getAllHeroes().stream().filter(h -> h.faction() == faction).toList()
                    : byFaction;
        }
        HeroTemplate chosen = pool.get(rng.nextInt(pool.size()));

        boolean isNew = seenInBatch.add(chosen.code())
                && !heroRepo.existsByPlayerIdAndTemplateCode(lockedProfile.getId(), chosen.code());

        // Chuẩn Học Viện Bá Vương: mỗi lần quay luôn nhận 1 bản thể tướng thực sự (dùng làm phôi Thức Tỉnh hoặc tách thành mảnh)
        HeroInstance h = new HeroInstance();
        h.setPlayerId(lockedProfile.getId());
        h.setTemplateCode(chosen.code());
        h.setLevel(1);
        h.setTier(1);
        h.setStars(chosen.rarity().getBaseStars());
        h.setShards(0);
        heroRepo.save(h);
        CodexService.appendUnlockedCode(lockedProfile, chosen.code());

        return new SummonPullDto(
                chosen.code(),
                chosen.name(),
                chosen.title(),
                chosen.faction(),
                chosen.faction().getDisplayName(),
                chosen.faction().getColorHex(),
                chosen.role(),
                chosen.rarity(),
                chosen.rarity().getColorHex(),
                isNew,
                0,
                chosen.assetKey(),
                chosen.primaryColor(),
                chosen.accentColor()
        );
    }

    private SummonInfoDto toInfo(PlayerProfile p) {
        LocalDate today = GameTime.today();
        long secondsToMidnight = Duration.between(GameTime.nowDateTime(), today.plusDays(1).atStartOfDay()).getSeconds();
        return new SummonInfoDto(
                p.getNormalSummonTickets(),
                p.getSummonTickets(),
                p.getGems(),
                p.getFriendshipPoints(),
                p.getSummonPoints(),
                SUMMON_POINTS_GOAL,
                !today.equals(p.getLastFreeNormalSummon()),
                !today.equals(p.getLastFreePremiumSummon()),
                Math.max(0L, secondsToMidnight),
                p.getPityCounter(),
                PITY_THRESHOLD,
                GEM_COST_SINGLE,
                GEM_COST_TEN,
                FRIENDSHIP_COST_PER_PULL
        );
    }
}
