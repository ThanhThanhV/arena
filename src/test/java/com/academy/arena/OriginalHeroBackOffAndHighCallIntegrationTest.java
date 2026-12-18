package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalHeroBackOffDtos.BackOffActionResultDto;
import com.academy.arena.dto.OriginalHeroBackOffDtos.ReturnPreviewDto;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonResultDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroBackOffService;
import com.academy.arena.service.OriginalHeroFactionSummonService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@Transactional
class OriginalHeroBackOffAndHighCallIntegrationTest {

    @Autowired
    private OriginalHeroBackOffService backOffService;

    @Autowired
    private OriginalHeroFactionSummonService factionService;

    @Autowired
    private OriginalRewardService rewardService;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private OriginalHeroInstanceRepository heroRepo;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        heroRepo.deleteByPlayerId(player.getId());
        player.setGems(100_000);
        player.setHeroExp(50_000);
        player.setTransmuteOrders(500);
        player.setPendingProphetInstanceId(null);
        player.setPendingProphetHeroId(null);
        playerRepo.saveAndFlush(player);
    }

    private OriginalHeroInstance createHero(long heroId, int stars, int level, int brk) {
        OriginalHeroInstance h = new OriginalHeroInstance();
        h.setPlayerId(player.getId());
        h.setOriginalHeroId(heroId);
        h.setStars(stars);
        h.setLevel(level);
        h.setBreakthrough(brk);
        h.setShards(0);
        return heroRepo.saveAndFlush(h);
    }

    @Test
    void heroReturnSevenToNineStarRefundsSelfCopiesAndDolls() {
        // 7★ Khoa Học (12516)
        OriginalHeroInstance hero = createHero(12516L, 7, 100, 4);
        backOffService.buyStone(OriginalHeroBackOffService.ITEM_RETURN_SCROLL, 10);

        ReturnPreviewDto preview = backOffService.previewReturn(hero.getId());
        assertThat(preview.advancedMode()).isFalse();
        assertThat(preview.selfCopiesCount()).isEqualTo(2);
        assertThat(preview.costItemId()).isEqualTo(1020);
        assertThat(preview.costCount()).isEqualTo(10);
        assertThat(preview.dolls()).hasSize(1);
        assertThat(preview.dolls().get(0).itemId()).isEqualTo(10021);
        assertThat(preview.dolls().get(0).count()).isEqualTo(8);

        BackOffActionResultDto res = backOffService.executeReturn(hero.getId());
        assertThat(res.selfCopiesGranted()).isEqualTo(2);
        assertThat(res.goldRefunded()).isGreaterThan(0);
        assertThat(heroRepo.findById(hero.getId())).isEmpty();
        List<OriginalHeroInstance> owned = heroRepo.findByPlayerIdOrderByIdAsc(player.getId());
        assertThat(owned).hasSize(2);
        assertThat(owned).allSatisfy(h -> {
            assertThat(h.getOriginalHeroId()).isEqualTo(12516L);
            assertThat(h.getStars()).isEqualTo(5);
        });
        assertThat(rewardService.stackCount(player.getId(), 10021)).isGreaterThanOrEqualTo(8L);
    }

    @Test
    void contractConvertTenStarSwapsHeroPreservesProgressAndRefundsOldCopies() {
        OriginalHeroInstance source = createHero(12516L, 10, 220, 9); // 10★ Khoa Học
        List<Long> copies = new ArrayList<>();
        for (int i = 0; i < 5; i++) {
            copies.add(createHero(11513L, 5, 1, 0).getId()); // 5 bản thể 5★ Khoa Học khác
        }
        backOffService.buyStone(OriginalHeroBackOffService.ITEM_CONTRACT_BOOK, 10);

        BackOffActionResultDto res = backOffService.convertHero(source.getId(), copies);
        assertThat(res.resultStars()).isEqualTo(10);
        assertThat(res.resultLevel()).isEqualTo(220);

        OriginalHeroInstance updated = heroRepo.findById(source.getId()).orElseThrow();
        assertThat(updated.getOriginalHeroId()).isEqualTo(11513L);
        assertThat(updated.getStars()).isEqualTo(10);
        assertThat(updated.getLevel()).isEqualTo(220);

        // 5 bản thể 5★ của tướng cũ 12516 được hoàn trả lại kho
        long refundedOldCopies = heroRepo.findByPlayerIdOrderByIdAsc(player.getId()).stream()
                .filter(h -> h.getOriginalHeroId() == 12516L && h.getStars() == 5)
                .count();
        assertThat(refundedOldCopies).isEqualTo(5L);
    }

    @Test
    void spaceTimeReturnDowngradesTenStarToNineAndRefundsExcess() {
        OriginalHeroInstance hero = createHero(12516L, 10, 230, 10);
        backOffService.buyStone(OriginalHeroBackOffService.ITEM_CONTRACT_BOOK, 10);

        ReturnPreviewDto preview = backOffService.previewReturn(hero.getId());
        assertThat(preview.advancedMode()).isTrue();
        assertThat(preview.targetStars()).isEqualTo(9);
        assertThat(preview.targetLevel()).isEqualTo(205);
        assertThat(preview.selfCopiesCount()).isEqualTo(2);

        BackOffActionResultDto res = backOffService.executeReturn(hero.getId());
        assertThat(res.resultStars()).isEqualTo(9);
        assertThat(res.resultLevel()).isEqualTo(205);

        OriginalHeroInstance reloaded = heroRepo.findById(hero.getId()).orElseThrow();
        assertThat(reloaded.getStars()).isEqualTo(9);
        assertThat(reloaded.getLevel()).isEqualTo(205);
        assertThat(rewardService.stackCount(player.getId(), 10031)).isGreaterThanOrEqualTo(1L);
    }

    @Test
    void twoStepProphetTransmuteAndCardSummonWorkEndToEnd() {
        OriginalHeroInstance inst = createHero(12516L, 5, 40, 2);

        // Bước 1: Roll ứng viên (chưa đổi hero gốc)
        OriginalFactionSummonResultDto rolled = factionService.rollTransmute(inst.getId());
        assertThat(rolled.state().pendingTransmute()).isNotNull();
        long candidateId = rolled.state().pendingTransmute().candidateHeroId();
        assertThat(candidateId).isNotEqualTo(12516L);
        assertThat(heroRepo.findById(inst.getId()).orElseThrow().getOriginalHeroId()).isEqualTo(12516L);

        // Bước 2a: Hủy -> giữ nguyên tướng gốc
        OriginalFactionSummonResultDto cancelled = factionService.cancelTransmute();
        assertThat(cancelled.state().pendingTransmute()).isNull();
        assertThat(heroRepo.findById(inst.getId()).orElseThrow().getOriginalHeroId()).isEqualTo(12516L);

        // Bước 2b: Roll lại rồi Lưu -> đổi sang ứng viên mới, giữ nguyên Lv/Breakthrough
        OriginalFactionSummonResultDto rolled2 = factionService.rollTransmute(inst.getId());
        long candidateId2 = rolled2.state().pendingTransmute().candidateHeroId();
        OriginalFactionSummonResultDto saved = factionService.saveTransmute();
        assertThat(saved.state().pendingTransmute()).isNull();
        OriginalHeroInstance afterSave = heroRepo.findById(inst.getId()).orElseThrow();
        assertThat(afterSave.getOriginalHeroId()).isEqualTo(candidateId2);
        assertThat(afterSave.getLevel()).isEqualTo(40);
        assertThat(afterSave.getBreakthrough()).isEqualTo(2);

        // Triệu hồi thẻ hệ (UIHighCallCard)
        OriginalFactionSummonResultDto card = factionService.cardSummon(1);
        assertThat(card.pulls()).hasSize(1);
        assertThat(card.pulls().get(0).stars()).isEqualTo(5);
        assertThat(card.pulls().get(0).race()).isEqualTo(1);
    }
}
