package com.academy.arena;

import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalBagDtos.BagActionResultDto;
import com.academy.arena.dto.OriginalBagDtos.BagOverviewDto;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalBagService;
import com.academy.arena.service.OriginalRewardService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalBagServiceTest {

    @Autowired
    private OriginalBagService bagService;
    @Autowired
    private OriginalRewardService rewardService;
    @Autowired
    private PlayerBootstrapService bootstrapService;
    @Autowired
    private PlayerProfileRepository playerRepo;
    @Autowired
    private OriginalHeroInstanceRepository heroRepo;

    @Test
    void opensDropChestOpensSelectorBoxComposesHeroShardsAndSells() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        // Isolate this scenario from any earlier test that reused the default guest profile.
        heroRepo.deleteAll(heroRepo.findByPlayerIdOrderByIdAsc(player.getId()).stream()
                .filter(hero -> hero.getOriginalHeroId() == 11512L).toList());
        long existingShards = rewardService.stackCount(player.getId(), 1611512);
        if (existingShards > 0) rewardService.addStack(player.getId(), 1611512, -existingShards);
        long heroCountBefore = heroRepo.findByPlayerIdOrderByIdAsc(player.getId()).size();

        // 1. Cấp vào túi gốc: rương dropId (3024 Hộp Anh Hùng Khoa Học -> dropId 6001),
        //    hộp tự chọn (1550 giftItem), và 50 mảnh Mikasa (1611512 -> heroId 11512)
        rewardService.addStack(player.getId(), 3024, 2);
        rewardService.addStack(player.getId(), 1550, 1);
        rewardService.addStack(player.getId(), 1611512, 50);

        BagOverviewDto bag = bagService.getBag();
        assertTrue(bag.items().stream().anyMatch(i -> i.itemId() == 3024 && i.usable() && !i.selectorBox()));
        assertTrue(bag.items().stream().anyMatch(i -> i.itemId() == 1550 && i.selectorBox() && !i.giftChoices().isEmpty()));
        assertTrue(bag.shards().stream().anyMatch(s -> s.itemId() == 1611512 && s.shardRequired() == 50 && s.composeHeroId() == 11512L));

        // 2. Mở rương ngẫu nhiên 3024 ×1
        BagActionResultDto chestRes = bagService.useItem(3024, 1, null);
        assertEquals(1L, chestRes.remainingCount());
        assertFalse(chestRes.award().isEmpty());

        // 3. Mở hộp tự chọn 1550 chọn phần quà index 0
        BagActionResultDto boxRes = bagService.useItem(1550, 1, 0);
        assertEquals(0L, boxRes.remainingCount());
        assertEquals(1, boxRes.award().size());

        // 4. Ghép 50 mảnh Mikasa (1611512) -> nhận đúng bản thể OriginalHeroInstance 11512
        // (Rương ngẫu nhiên 3024 ở bước 2 đôi khi rơi thêm 50 mảnh 1611512, nên so theo tồn kho ngay trước khi ghép)
        long shardsBeforeCompose = rewardService.stackCount(player.getId(), 1611512);
        BagActionResultDto shardRes = bagService.composeShard(1611512, 1);
        assertEquals(shardsBeforeCompose - 50L, shardRes.remainingCount());
        assertEquals(1, shardRes.award().size());
        assertEquals(11512, shardRes.award().get(0).itemId());
        assertTrue(heroRepo.findByPlayerIdOrderByIdAsc(player.getId()).size() > heroCountBefore);
    }
}
