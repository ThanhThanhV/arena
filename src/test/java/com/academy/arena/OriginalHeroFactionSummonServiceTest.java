package com.academy.arena;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.OriginalHeroFactionSummonDtos.OriginalFactionSummonResultDto;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroFactionSummonService;
import com.academy.arena.service.OriginalHeroFormationService;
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
class OriginalHeroFactionSummonServiceTest {

    @Autowired
    private OriginalHeroFactionSummonService factionService;

    @Autowired
    private OriginalHeroFormationService formationService;

    @Autowired
    private PlayerBootstrapService bootstrapService;

    @Autowired
    private PlayerProfileRepository playerRepo;

    @Autowired
    private OriginalHeroInstanceRepository instanceRepo;

    private PlayerProfile player;

    @BeforeEach
    void setup() {
        player = bootstrapService.getOrCreateDefaultPlayer();
        instanceRepo.deleteByPlayerId(player.getId());
        player.setMagicCrystals(20);
        player.setTransmuteOrders(250);
        player.setHeroCards(500);
        playerRepo.saveAndFlush(player);
    }

    @Test
    void crystalTenPullGrantsTenOriginalHeroesWithGuaranteedFiveStarAndHeroCards() {
        OriginalFactionSummonResultDto res = factionService.summon(1, 10);

        assertThat(res.pulls()).hasSize(10);
        assertThat(res.pulls()).anyMatch(p -> p.stars() >= 5);
        assertThat(res.pulls()).allSatisfy(p -> assertThat(p.race()).isEqualTo(1));
        assertThat(res.state().magicCrystals()).isEqualTo(10);
        assertThat(res.state().heroCards()).isEqualTo(600);
        assertThat(instanceRepo.countByPlayerId(player.getId())).isEqualTo(10L);
    }

    @Test
    void transmuteChangesOriginalHeroWithinSameRaceStarAndRejectsDeployed() {
        OriginalHeroInstance inst = new OriginalHeroInstance();
        inst.setPlayerId(player.getId());
        inst.setOriginalHeroId(12516L); // Race 1, 5★
        inst.setLevel(42);
        inst.setBreakthrough(2);
        inst.setStars(5);
        inst.setShards(0);
        inst = instanceRepo.saveAndFlush(inst);

        // Xếp vào đội hình -> không cho chuyển đổi
        formationService.updateFormation(new OriginalHeroFormationUpdateRequest(
                FormationPattern.APK_RING_WIND,
                List.of(new OriginalHeroFormationUpdateRequest.SlotAssignment(0, inst.getId()))
        ));
        long deployedId = inst.getId();
        assertThatThrownBy(() -> factionService.transmute(deployedId))
                .isInstanceOf(IllegalStateException.class);

        // Đổi đội hình sang bản thể khác rồi chuyển đổi inst
        OriginalHeroInstance other = new OriginalHeroInstance();
        other.setPlayerId(player.getId());
        other.setOriginalHeroId(11513L);
        other.setLevel(1);
        other.setBreakthrough(0);
        other.setStars(5);
        other.setShards(0);
        other = instanceRepo.saveAndFlush(other);
        formationService.updateFormation(new OriginalHeroFormationUpdateRequest(
                FormationPattern.APK_RING_WIND,
                List.of(new OriginalHeroFormationUpdateRequest.SlotAssignment(0, other.getId()))
        ));

        OriginalFactionSummonResultDto res = factionService.transmute(deployedId);
        assertThat(res.pulls()).hasSize(1);
        assertThat(res.pulls().get(0).originalHeroId()).isNotEqualTo(12516L);
        assertThat(res.pulls().get(0).race()).isEqualTo(1);
        assertThat(res.state().transmuteOrders()).isEqualTo(150);

        OriginalHeroInstance reloaded = instanceRepo.findById(deployedId).orElseThrow();
        assertThat(reloaded.getLevel()).isEqualTo(42);
        assertThat(reloaded.getBreakthrough()).isEqualTo(2);
        assertThat(reloaded.getStars()).isEqualTo(5);
    }

    @Test
    void shopPurchaseSupportsAll64ApkHeroesIncludingTohkaAndChaos() {
        assertThat(factionService.getState().shop()).hasSize(66);
        assertThat(factionService.getState().shop()).anyMatch(e -> e.originalHeroId() == 11515L && e.costCards() == 60);

        // Tohka 41514 giá 100 Thẻ Anh Hùng theo TAB_ActivityHeroExchange[54]
        OriginalFactionSummonResultDto tohka = factionService.buyShopHero(41514L);
        assertThat(tohka.pulls().get(0).originalHeroId()).isEqualTo(41514L);
        assertThat(tohka.state().heroCards()).isEqualTo(400);

        // Hệ Hỗn Loạn 63501 giá 200 Thẻ Anh Hùng theo TAB_ActivityHeroExchange[50]
        OriginalFactionSummonResultDto chaos = factionService.buyShopHero(63501L);
        assertThat(chaos.pulls().get(0).originalHeroId()).isEqualTo(63501L);
        assertThat(chaos.state().heroCards()).isEqualTo(200);

        // Mua nhiều bản sao cùng lúc (1..99): Mikasa 11512 giá 60 × 3 = 180 Thẻ Anh Hùng
        OriginalFactionSummonResultDto bulk = factionService.buyShopHero(11512L, 3);
        assertThat(bulk.pulls()).hasSize(3);
        assertThat(bulk.pulls()).allSatisfy(p -> assertThat(p.originalHeroId()).isEqualTo(11512L));
        assertThat(bulk.state().heroCards()).isEqualTo(20);

        // Số lượng ngoài khoảng 1..99 bị từ chối
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> factionService.buyShopHero(11512L, 0))
                .isInstanceOf(IllegalArgumentException.class);
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> factionService.buyShopHero(11512L, 100))
                .isInstanceOf(IllegalArgumentException.class);
    }

    /** Naruto 51518 bán 110 Thẻ Anh Hùng (QUY ƯỚC Q81). */
    @Test
    void shopSellsNaruto() {
        OriginalFactionSummonResultDto naruto = factionService.buyShopHero(51518L);
        assertThat(naruto.pulls().get(0).originalHeroId()).isEqualTo(51518L);
        assertThat(naruto.state().heroCards()).isEqualTo(390);
    }
}
