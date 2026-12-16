package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroAcquisitionCatalogTest {

    @Test
    void resolvesFixedFirstTutorialSummonFromOriginalApkGuideTask() {
        var mapper = new ObjectMapper();
        var heroCatalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var acquisitionCatalog = new OriginalHeroAcquisitionCatalog(
                mapper, new DefaultResourceLoader(), heroCatalog
        );

        var firstSummon = acquisitionCatalog.getTutorialFirstSummon();

        assertEquals(5003, firstSummon.guideTaskId());
        assertEquals(5004, firstSummon.nextGuideTaskId());
        assertEquals("UICall.Button_call_one", firstSummon.action());
        assertEquals(12516L, firstSummon.originalHeroId());
        assertTrue(firstSummon.fixedHeroReward());
        assertTrue(heroCatalog.contains(firstSummon.originalHeroId()));
        assertTrue(firstSummon.sourceFile().endsWith("TAB_GuideTask_1.lua"));
    }
}
