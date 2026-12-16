package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.ResetOrDismantleResultDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroAwakeningService;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@Transactional
class OriginalHeroAwakeningServiceTest {

    @Autowired private OriginalHeroAwakeningService awakeningService;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        heroRepo.deleteByPlayerId(player.getId());
        player.setGold(50_000_000L);
        player.setHeroExp(50_000_000L);
        player.setBreakthroughStones(50_000L);
        player.setSoulCoins(0L);
        playerRepo.saveAndFlush(player);
    }

    private OriginalHeroInstance spawn(long heroId, int stars, int level) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player.getId());
        h.setOriginalHeroId(heroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(0);
        h.setShards(0);
        return heroRepo.saveAndFlush(h);
    }

    @Test
    void tohkaAwakensFrom5To6StarUsingExactTabElevateStarFodderAndRefundsFodderInvestment() {
        // Tohka 41514 (race 4) từ 5★ -> 6★ cần: 1× self (41514), 1× specific (44403), 3× race 4 (5★)
        OriginalHeroInstance target = spawn(41514L, 5, 1);
        OriginalHeroInstance selfCopy = spawn(41514L, 5, 1);
        OriginalHeroInstance specific = spawn(44403L, 5, 1);
        OriginalHeroInstance fodder1 = spawn(43501L, 5, 1);
        OriginalHeroInstance fodder2 = spawn(43503L, 5, 1);
        OriginalHeroInstance fodder3 = spawn(44506L, 5, 1);

        // Nâng cấp fodder1 lên Lv.5 để xác minh hoàn 100% tài nguyên phôi khi thức tỉnh
        progressionService.levelUp(fodder1.getId(), 4);

        AwakenPreviewDto preview = awakeningService.getAwakenPreview(target.getId());
        assertThat(preview.canAwakenFurther()).isTrue();
        assertThat(preview.currentStars()).isEqualTo(5);
        assertThat(preview.nextStars()).isEqualTo(6);
        assertThat(preview.requirements()).hasSize(3);

        AwakenResultDto res = awakeningService.awaken(target.getId(), List.of(
                selfCopy.getId(), specific.getId(), fodder1.getId(), fodder2.getId(), fodder3.getId()
        ));

        assertThat(res.newStars()).isEqualTo(6);
        assertThat(res.foddersConsumed()).isEqualTo(5);
        assertThat(res.fodderRefund().goldRefunded()).isGreaterThan(0L);
        assertThat(res.fodderRefund().heroExpRefunded()).isGreaterThan(0L);
        assertThat(heroRepo.countByPlayerId(player.getId())).isEqualTo(1L);
        assertThat(heroRepo.findById(target.getId()).orElseThrow().getStars()).isEqualTo(6);
    }

    @Test
    void resetRefundsInvestedLevelCostAndDismantleGrantsTabElevateStarSacrifice() {
        OriginalHeroInstance hero = spawn(12516L, 5, 1);
        long goldBefore = playerRepo.findById(player.getId()).orElseThrow().getGold();
        long expBefore = playerRepo.findById(player.getId()).orElseThrow().getHeroExp();

        progressionService.levelUp(hero.getId(), 10);
        ResetOrDismantleResultDto reset = awakeningService.resetHero(hero.getId());
        assertThat(reset.action()).isEqualTo("RESET");
        assertThat(reset.refund().goldRefunded()).isGreaterThan(0L);
        assertThat(playerRepo.findById(player.getId()).orElseThrow().getGold()).isEqualTo(goldBefore);
        assertThat(playerRepo.findById(player.getId()).orElseThrow().getHeroExp()).isEqualTo(expBefore);

        // Điều trả tướng 5★ 12516 → TAB_ElevateStar.sacrifice: 5000 EXP, 250 Soul Coins, 250 Stones
        ResetOrDismantleResultDto dis = awakeningService.dismantleHero(hero.getId());
        assertThat(dis.action()).isEqualTo("DISMANTLE");
        assertThat(dis.refund().heroExpRefunded()).isEqualTo(5_000L);
        assertThat(dis.refund().soulCoinsRefunded()).isEqualTo(250L);
        assertThat(dis.refund().breakthroughStonesRefunded()).isEqualTo(250L);
        assertThat(heroRepo.findById(hero.getId())).isEmpty();
    }
}
