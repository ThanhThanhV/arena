package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.SummonBanner;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonPullDto;
import com.academy.arena.dto.OriginalHeroSummonDtos.OriginalSummonResultDto;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroSummonService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.OriginalBagService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.util.GameTime;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.Set;
import java.util.stream.Collectors;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@Transactional
class OriginalHeroSummonServiceTest {

    @Autowired
    private OriginalHeroSummonService summonService;

    @Autowired
    private OriginalHeroSummonCatalog summonCatalog;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private OriginalHeroInstanceRepository originalHeroRepo;

    @Autowired
    private HeroInstanceRepository legacyHeroRepo;

    @Autowired
    private OriginalRewardService rewardService;

    private PlayerProfile player;

    @BeforeEach
    void setupPlayer() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        originalHeroRepo.deleteByPlayerId(player.getId());
        player.setNormalSummonTickets(20);
        player.setSummonTickets(4);
        player.setGems(10_000L);
        player.setFriendshipPoints(1_500);
        player.setSummonPoints(0);
        player.setPityCounter(0);
        player.setOriginalSsPityCounter(0);
        player.setOriginalNormalPulls(0);
        player.setOriginalPremiumPulls(0);
        player.setLastFreeNormalSummon(null);
        player.setLastFreePremiumSummon(null);
        playerRepo.saveAndFlush(player);
    }

    @Test
    void premiumTenPullMixesTicketsAndGemsGuaranteesFiveStarAndNeverTouchesLegacyHeroes() {
        long legacyCountBefore = legacyHeroRepo.findByPlayerIdOrderByIdAsc(player.getId()).size();

        // 4 vé + thiếu 6 vé × 200 KC = 1200 KC (đúng UICall.lua:284)
        OriginalSummonResultDto res = summonService.summon(SummonBanner.PREMIUM, 10);

        assertThat(res.banner()).isEqualTo("PREMIUM");
        assertThat(res.count()).isEqualTo(10);
        assertThat(res.usedFreePull()).isFalse();
        assertThat(res.ticketsSpent()).isEqualTo(4);
        assertThat(res.gemsSpent()).isEqualTo(1_200L);
        assertThat(res.summonPointsGained()).isEqualTo(200);
        assertThat(res.pulls()).hasSize(10);
        assertThat(res.pulls()).anyMatch(p -> p.stars() >= 5);

        assertThat(originalHeroRepo.countByPlayerId(player.getId())).isEqualTo(10L);
        assertThat(legacyHeroRepo.findByPlayerIdOrderByIdAsc(player.getId())).hasSize((int) legacyCountBefore);
        assertThat(res.state().summonPoints()).isEqualTo(200);
        assertThat(res.state().premiumTickets()).isEqualTo(0);
        assertThat(res.state().gems()).isEqualTo(8_800L);
    }

    @Test
    void dailyFreePullWorksOncePerDayForNormalAndPremium() {
        OriginalSummonResultDto freeNormal = summonService.summon(SummonBanner.NORMAL, 1);
        assertThat(freeNormal.usedFreePull()).isTrue();
        assertThat(freeNormal.ticketsSpent()).isEqualTo(0);
        assertThat(freeNormal.pulls().get(0).sourceDropId()).isEqualTo(1001L);
        assertThat(freeNormal.state().normalFreeAvailable()).isFalse();

        OriginalSummonResultDto paidNormal = summonService.summon(SummonBanner.NORMAL, 1);
        assertThat(paidNormal.usedFreePull()).isFalse();
        assertThat(paidNormal.ticketsSpent()).isEqualTo(1);
        assertThat(paidNormal.pulls().get(0).sourceDropId()).isEqualTo(1050L);

        OriginalSummonResultDto freePremium = summonService.summon(SummonBanner.PREMIUM, 1);
        assertThat(freePremium.usedFreePull()).isTrue();
        assertThat(freePremium.ticketsSpent()).isEqualTo(0);
        assertThat(freePremium.gemsSpent()).isEqualTo(0L);
        assertThat(freePremium.pulls().get(0).sourceDropId()).isEqualTo(2002L);
        assertThat(freePremium.state().premiumFreeAvailable()).isFalse();
    }

    @Test
    void friendSummonUsesExactApkCost100AndDropPool3050() {
        Set<Long> pool3050 = summonCatalog.getDropPool(3050L).stream()
                .map(r -> r.path("itemId").asLong()).collect(Collectors.toSet());

        OriginalSummonResultDto res = summonService.summon(SummonBanner.FRIENDSHIP, 10);
        assertThat(res.friendshipPointsSpent()).isEqualTo(1_000);
        assertThat(res.summonPointsGained()).isEqualTo(20);
        assertThat(res.pulls()).hasSize(10);
        assertThat(res.pulls()).allSatisfy(p -> {
            assertThat(p.sourceDropId()).isEqualTo(3050L);
            assertThat(pool3050).contains(p.originalHeroId());
        });

        // Còn 500 điểm tình bạn → quay x10 phải báo lỗi
        assertThatThrownBy(() -> summonService.summon(SummonBanner.FRIENDSHIP, 10))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void luckyRedeemSpends1000PointsAndGrantsFiveStarFromDrop2053() {
        assertThatThrownBy(() -> summonService.redeemLuckyBox())
                .isInstanceOf(IllegalStateException.class);

        player.setSummonPoints(1_050);
        playerRepo.saveAndFlush(player);

        Set<Long> pool2053 = summonCatalog.getDropPool(2053L).stream()
                .map(r -> r.path("itemId").asLong()).collect(Collectors.toSet());

        OriginalSummonResultDto res = summonService.redeemLuckyBox();
        assertThat(res.banner()).isEqualTo("LUCKY_BOX");
        assertThat(res.pulls()).hasSize(1);
        OriginalSummonPullDto pull = res.pulls().get(0);
        assertThat(pull.stars()).isEqualTo(5);
        assertThat(pull.sourceDropId()).isEqualTo(2053L);
        assertThat(pool2053).contains(pull.originalHeroId());
        assertThat(res.state().summonPoints()).isEqualTo(50);
    }

    @Test
    void ssPityAtStep140GuaranteesRareFiveStarFromDrop2052AndResetsPity() {
        player.setLastFreePremiumSummon(GameTime.today());
        player.setOriginalSsPityCounter(139);
        player.setPityCounter(3);
        playerRepo.saveAndFlush(player);

        Set<Long> pool2052 = summonCatalog.getDropPool(2052L).stream()
                .map(r -> r.path("itemId").asLong()).collect(Collectors.toSet());

        OriginalSummonResultDto res = summonService.summon(SummonBanner.PREMIUM, 1);
        OriginalSummonPullDto pull = res.pulls().get(0);
        assertThat(pull.sourceDropId()).isEqualTo(2052L);
        assertThat(pull.rareFiveStar()).isTrue();
        assertThat(pull.pityTriggered()).isTrue();
        assertThat(pool2052).contains(pull.originalHeroId());
        assertThat(res.state().pityCounter()).isEqualTo(0);
        assertThat(res.state().ssPityCounter()).isEqualTo(0);
    }

    @Test
    void shardStorageModeConvertsEveryPullIntoMatchingHeroShards() {
        long heroesBefore = originalHeroRepo.countByPlayerId(player.getId());
        OriginalSummonResultDto res = summonService.summon(SummonBanner.PREMIUM, 10, true);

        assertThat(res.pulls()).hasSize(10);
        assertThat(originalHeroRepo.countByPlayerId(player.getId())).isEqualTo(heroesBefore);
        java.util.Map<Integer, Long> expected = new java.util.HashMap<>();
        for (OriginalSummonPullDto p : res.pulls()) {
            assertThat(p.storedAsShards()).isTrue();
            assertThat(p.instanceId()).isZero();
            assertThat(p.shardItemId()).isEqualTo((int) (1_600_000 + p.originalHeroId()));
            assertThat(p.shardCount()).isEqualTo(OriginalBagService.shardRequirementForStar(p.stars()));
            expected.merge(p.shardItemId(), (long) p.shardCount(), Long::sum);
        }
        expected.forEach((itemId, count) ->
                assertThat(rewardService.stackCount(player.getId(), itemId)).isGreaterThanOrEqualTo(count));

        OriginalSummonResultDto heroMode = summonService.summon(SummonBanner.NORMAL, 1, false);
        assertThat(heroMode.pulls().get(0).storedAsShards()).isFalse();
        assertThat(originalHeroRepo.countByPlayerId(player.getId())).isEqualTo(heroesBefore + 1);
    }
}
