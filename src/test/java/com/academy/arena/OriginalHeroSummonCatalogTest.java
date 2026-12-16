package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroSummonCatalogTest {

    private final ObjectMapper mapper = new ObjectMapper();
    private final DefaultResourceLoader loader = new DefaultResourceLoader();
    private final OriginalHeroCatalog heroes = new OriginalHeroCatalog(mapper, loader);
    private final OriginalHeroSummonCatalog catalog =
            new OriginalHeroSummonCatalog(mapper, loader, heroes);

    @Test
    void loadsAllOriginalBannersAndTheirExactApkCosts() {
        assertEquals(6, catalog.getBanners().size());

        var normal = catalog.getBanner(1);
        assertEquals("Rút cấp thấp", normal.path("name").asText());
        assertEquals(1050, normal.path("dropIds").get(0).asInt());
        assertEquals(1002, normal.path("itemCost").path("itemId").asInt());
        assertEquals(1, normal.path("itemCost").path("count").asInt());
        assertEquals(1, normal.path("pointsPerPull").asInt());

        var friendship = catalog.getBanner(3);
        assertEquals(3050, friendship.path("dropIds").get(0).asInt());
        assertEquals(8027, friendship.path("itemCost").path("itemId").asInt());
        assertEquals(100, friendship.path("itemCost").path("count").asInt());
        assertEquals(2, friendship.path("pointsPerPull").asInt());

        var premium = catalog.getBanner(5);
        assertEquals(java.util.List.of(2050, 2051, 2040, 2030, 2052),
                java.util.stream.StreamSupport.stream(premium.path("dropIds").spliterator(), false)
                        .map(node -> node.asInt()).toList());
        assertEquals(1003, premium.path("itemCost").path("itemId").asInt());
        assertEquals(220, premium.path("alternativeCost").path("count").asInt());
        assertEquals(8002, premium.path("alternativeCost").path("itemId").asInt());
        assertEquals(20, premium.path("pointsPerPull").asInt());
    }

    @Test
    void validatesAllReferencedDropPoolsAgainstTheNinetySevenOriginalHeroes() {
        assertEquals(75, catalog.getDropPoolHeroCount(1050));
        assertEquals(1_000_034L, catalog.getDropPoolTotalWeight(1050));
        assertEquals(72, catalog.getDropPoolHeroCount(3050));
        assertEquals(1_000_060L, catalog.getDropPoolTotalWeight(3050));

        assertEquals(1, catalog.getDropPoolHeroCount(1001));
        assertEquals(11, catalog.getDropPoolHeroCount(1002));
        assertEquals(5, catalog.getDropPoolHeroCount(1003));
        assertEquals(1, catalog.getDropPoolHeroCount(2001));
        assertEquals(29, catalog.getDropPoolHeroCount(2002));
        assertEquals(1, catalog.getDropPoolHeroCount(2004));
        assertEquals(44, catalog.getDropPoolHeroCount(2053));

        var premiumIds = new java.util.HashSet<Long>();
        for (int dropId : new int[]{2050, 2051, 2040, 2030, 2052}) {
            catalog.getDropPool(dropId).stream()
                    .filter(row -> row.path("type").asInt() == 1)
                    .forEach(row -> premiumIds.add(row.path("itemId").asLong()));
        }
        assertEquals(69, premiumIds.size());

        assertEquals(140, catalog.getPityLevels().size());
        assertEquals(2, catalog.getLuckyRewards().size());
        assertEquals(61, catalog.getHeroDisplayOdds().size());
    }
}
