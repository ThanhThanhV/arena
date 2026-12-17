package com.academy.arena;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.ResonanceSlot;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenPreviewDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.AwakenResultDto;
import com.academy.arena.dto.OriginalHeroAwakeningDtos.ResetOrDismantleResultDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.ResonanceSlotRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroAwakeningService;
import com.academy.arena.service.OriginalHeroInstanceProgressionService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@Transactional
class OriginalHeroAwakeningServiceTest {

    @Autowired private OriginalHeroAwakeningService awakeningService;
    @Autowired private OriginalHeroInstanceProgressionService progressionService;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private OriginalRewardService rewardService;
    @Autowired private FormationSlotRepository slotRepo;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalHeroInstanceRepository heroRepo;
    @Autowired private ResonanceSlotRepository resonanceRepo;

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

    @Test
    void dollsReplaceSameRaceFodderButNotSelfAsInUIMyHeroUp() {
        // Tohka 41514 5★→6★: [0,5,1] bản thể, [44403,5,1] Angela, [4,5,3] cùng hệ 4 → 3 Búp Bê Thần Minh 5 sao (10024)
        OriginalHeroInstance target = spawn(41514L, 5, 1);
        OriginalHeroInstance selfCopy = spawn(41514L, 5, 1);
        OriginalHeroInstance specific = spawn(44403L, 5, 1);
        rewardService.addStack(player.getId(), 10024, 3);

        AwakenPreviewDto preview = awakeningService.getAwakenPreview(target.getId());
        assertThat(preview.itemCandidates()).anyMatch(c -> c.itemId() == 10024 && c.count() == 3);
        assertThat(preview.requirements()).extracting(r -> r.quality()).containsExactly(4, 4, 4);

        // Búp Bê không thay được ô Bản Thể
        assertThatThrownBy(() -> awakeningService.awaken(target.getId(),
                List.of(specific.getId(), spawn(43501L, 5, 1).getId()), List.of(10024, 10024, 10024)))
                .isInstanceOf(IllegalStateException.class);

        AwakenResultDto res = awakeningService.awaken(target.getId(),
                List.of(selfCopy.getId(), specific.getId()), List.of(10024, 10024, 10024));
        assertThat(res.newStars()).isEqualTo(6);
        assertThat(res.foddersConsumed()).isEqualTo(5);
        assertThat(rewardService.stackCount(player.getId(), 10024)).isZero();
    }

    @Test
    void star11UsesItem1032FromBagAndNeedStarGate() {
        // Tohka 11★→12★: u_Consume2 {{1001,20000},{1032,20}}, u_NeedStar {{11,3},{10,5}}
        OriginalHeroInstance target = spawn(41514L, 11, 1);
        OriginalHeroInstance selfCopy = spawn(41514L, 6, 1);
        OriginalHeroInstance any10 = spawn(43501L, 10, 1);
        rewardService.addStack(player.getId(), 1032, 20);

        AwakenPreviewDto gated = awakeningService.getAwakenPreview(target.getId());
        assertThat(gated.starGate().met()).isFalse();
        assertThat(gated.soulEssenceCost()).isEqualTo(20L);
        assertThat(gated.soulEssenceOwned()).isEqualTo(20L);
        assertThatThrownBy(() -> awakeningService.awaken(target.getId(), List.of(selfCopy.getId(), any10.getId()), List.of()))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("Cần sở hữu");

        spawn(43503L, 11, 1);
        spawn(44506L, 11, 1);
        spawn(44403L, 10, 1);
        AwakenPreviewDto open = awakeningService.getAwakenPreview(target.getId());
        assertThat(open.starGate().met()).isTrue();

        AwakenResultDto res = awakeningService.awaken(target.getId(), List.of(selfCopy.getId(), any10.getId()), List.of());
        assertThat(res.newStars()).isEqualTo(12);
        PlayerProfile after = playerRepo.findById(player.getId()).orElseThrow();
        assertThat(rewardService.stackCount(player.getId(), 1032)).isZero();
        assertThat(after.getSoulCoins()).isZero();
        assertThat(after.getBreakthroughStones()).isEqualTo(50_000L - 20_000L);
    }

    @Test
    void deployedFodderIsUnloadedAndLockedFodderRejectedAsInUIMyHeroUp() {
        // Tohka 41514 6★→7★: u_Consume1 {{4,5,4,4}} = 4 tướng hệ Thần Minh 5★
        OriginalHeroInstance target = spawn(41514L, 6, 1);
        OriginalHeroInstance a = spawn(43501L, 5, 1);
        OriginalHeroInstance b = spawn(43503L, 5, 1);
        OriginalHeroInstance c = spawn(44506L, 5, 1);
        OriginalHeroInstance d = spawn(44403L, 5, 1);

        FormationSlot slot = slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId()).stream()
                .filter(x -> x.getSlotIndex() == 4).findFirst().orElseGet(() -> {
                    FormationSlot n = new FormationSlot();
                    n.setPlayerId(player.getId());
                    n.setSlotIndex(4);
                    return n;
                });
        slot.setOriginalHeroInstanceId(a.getId());
        slotRepo.saveAndFlush(slot);

        AwakenPreviewDto preview = awakeningService.getAwakenPreview(target.getId());
        assertThat(preview.candidates()).anyMatch(x -> x.instanceId() == a.getId() && x.deployed());
        assertThat(preview.hasItemCost()).isTrue();
        assertThat(preview.currentMaxLevel()).isGreaterThan(0);

        awakeningService.setLocked(d.getId(), true);
        assertThatThrownBy(() -> awakeningService.awaken(target.getId(),
                List.of(a.getId(), b.getId(), c.getId(), d.getId()), List.of()))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("khóa");

        awakeningService.setLocked(d.getId(), false);
        AwakenResultDto res = awakeningService.awaken(target.getId(),
                List.of(a.getId(), b.getId(), c.getId(), d.getId()), List.of());
        assertThat(res.newStars()).isEqualTo(7);
        assertThat(slotRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId()))
                .noneMatch(s -> a.getId().equals(s.getOriginalHeroInstanceId()));
    }

    @Test
    void lockedHeroesCannotBeDismantledOrIncludedInBatchPreview() {
        OriginalHeroInstance locked = spawn(12516L, 5, 1);
        spawn(43501L, 5, 1); // giữ lại một tướng khác để test đi tới guard khóa trong batch
        awakeningService.setLocked(locked.getId(), true);

        assertThatThrownBy(() -> awakeningService.dismantleHero(locked.getId()))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("khóa");
        assertThatThrownBy(() -> awakeningService.previewBatchDismantle(List.of(locked.getId())))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("khóa");
        assertThatThrownBy(() -> awakeningService.batchDismantle(List.of(locked.getId())))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("khóa");
        assertThat(heroRepo.findById(locked.getId())).isPresent();
    }

    @Test
    void resonanceFodderIsConfirmedInPreviewAndRemovedWhenConsumed() {
        // Tohka 41514 6★→7★ cần 4 tướng hệ Thần Minh 5★; phôi Cộng Hưởng phải được gỡ trước khi tiêu hao.
        OriginalHeroInstance target = spawn(41514L, 6, 1);
        OriginalHeroInstance resonating = spawn(43501L, 5, 40);
        OriginalHeroInstance b = spawn(43503L, 5, 1);
        OriginalHeroInstance c = spawn(44506L, 5, 1);
        OriginalHeroInstance d = spawn(44403L, 5, 1);

        ResonanceSlot resonance = new ResonanceSlot();
        resonance.setPlayerId(player.getId());
        resonance.setSlotIndex(0);
        resonance.setOriginalHeroInstanceId(resonating.getId());
        resonance.setSavedBaseLevel(10);
        resonance.setSavedBaseBreakthrough(1);
        resonanceRepo.saveAndFlush(resonance);

        AwakenPreviewDto preview = awakeningService.getAwakenPreview(target.getId());
        assertThat(preview.candidates())
                .anyMatch(x -> x.instanceId() == resonating.getId() && x.inResonance());

        AwakenResultDto result = awakeningService.awaken(target.getId(),
                List.of(resonating.getId(), b.getId(), c.getId(), d.getId()), List.of());

        assertThat(result.newStars()).isEqualTo(7);
        assertThat(heroRepo.findById(resonating.getId())).isEmpty();
        assertThat(resonanceRepo.findByPlayerIdOrderBySlotIndexAsc(player.getId()))
                .noneMatch(x -> resonating.getId().equals(x.getOriginalHeroInstanceId()));
    }

}
