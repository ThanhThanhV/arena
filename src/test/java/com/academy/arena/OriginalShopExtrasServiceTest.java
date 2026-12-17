package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalShopExtrasCatalog;
import com.academy.arena.domain.entity.OriginalShopExtrasState;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.GoldBuyResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineClaimResultDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OnlineOverviewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.OriginalShopViewDto;
import com.academy.arena.dto.OriginalShopExtrasDtos.ShopActionResultDto;
import com.academy.arena.repository.OriginalShopExtrasStateRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalShopExtrasService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class OriginalShopExtrasServiceTest {

    @Autowired private OriginalShopExtrasCatalog catalog;
    @Autowired private OriginalShopExtrasService service;
    @Autowired private PlayerBootstrapService bootstrapService;
    @Autowired private PlayerProfileRepository playerRepo;
    @Autowired private OriginalShopExtrasStateRepository stateRepo;

    @Test
    void loadsCanonicalShopGoodsGoldAndOnlineTables() {
        assertEquals(44, catalog.allShops().size());
        assertEquals(2157, catalog.goodsCount());
        assertEquals(3, catalog.goldTiers().size());
        assertEquals(12, catalog.onlineRewards().size());
    }

    @Test
    void buysFromOriginalShopRefreshesBuysGoldAndClaimsOnlineReward() {
        PlayerProfile player = bootstrapService.getOrCreateDefaultPlayer();
        player.setGold(10_000_000L);
        player.setGems(50_000L);
        player.setSoulCoins(50_000L);
        player.setHeroExp(100_000L); // Shop fixture's first selected good costs 50,000 EXP Anh Hùng.
        playerRepo.save(player);

        // 1. Cửa hàng Tiệm Tinh Linh (shopId=1): lấy hàng, mua 1 món, rồi làm mới
        OriginalShopViewDto shop = service.getShop(1);
        assertEquals("Tiệm Tinh Linh", shop.shopName());
        assertTrue(shop.canRefresh());
        assertFalse(shop.goods().isEmpty());

        var firstGood = shop.goods().get(0);
        ShopActionResultDto bought = service.buyGoods(1, firstGood.goodsId());
        assertFalse(bought.award().isEmpty());

        OriginalShopViewDto refreshed = service.refreshShop(1);
        assertEquals(1, refreshed.refreshesToday());
        assertFalse(refreshed.goods().isEmpty());

        // 2. Mua Vàng (TAB_Gold): mốc 1 miễn phí (60 phút) & mốc 2 tốn 20 KC (120 phút)
        GoldBuyOverviewDto goldOv = service.getGoldBuyOverview();
        assertEquals(3, goldOv.tiers().size());
        assertEquals(3, goldOv.tiers().get(0).remainingToday());

        GoldBuyResultDto freeRes = service.buyGold(1);
        assertTrue(freeRes.goldGained() > 0L);
        assertEquals(0L, freeRes.gemsSpent());

        GoldBuyResultDto gemRes = service.buyGold(2);
        assertTrue(gemRes.goldGained() >= freeRes.goldGained());
        assertEquals(20L, gemRes.gemsSpent());

        // 3. Quà Online (TAB_HangupTime): mốc 1 yêu cầu 30 giây -> nhận 50 Kim Cương (8002)
        OriginalShopExtrasState st = stateRepo.findByPlayerId(player.getId()).orElseThrow();
        st.setOnlineSeconds(150);
        stateRepo.save(st);

        OnlineOverviewDto onOv = service.getOnlineOverview();
        assertTrue(onOv.milestones().get(0).claimable());
        assertTrue(onOv.milestones().get(1).claimable());

        OnlineClaimResultDto claimed = service.claimOnlineReward(1);
        assertEquals(8002, claimed.award().get(0).itemId());
        assertEquals(50L, claimed.award().get(0).count());
        assertThrows(IllegalStateException.class, () -> service.claimOnlineReward(1));
    }
}
