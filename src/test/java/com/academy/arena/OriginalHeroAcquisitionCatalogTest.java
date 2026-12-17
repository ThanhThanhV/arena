package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.junit.jupiter.api.Assertions.*;

class OriginalHeroAcquisitionCatalogTest {

    @Test
    void resolvesFixedFirstTutorialSummonFromOriginalApkGuideTask() {
        var mapper = new ObjectMapper();
        var heroCatalog = new OriginalHeroCatalog(mapper, new DefaultResourceLoader());
        var loader = new DefaultResourceLoader();
        var summonCatalog = new OriginalHeroSummonCatalog(mapper, loader, heroCatalog);
        var acquisitionCatalog = new OriginalHeroAcquisitionCatalog(
                mapper, loader, heroCatalog, summonCatalog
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

    @Test
    void mapsAllPlayableHeroesToSourceAcquisitionAndClassifiesTheTwoNonPlayableEntries() {
        var mapper = new ObjectMapper();
        var loader = new DefaultResourceLoader();
        var heroCatalog = new OriginalHeroCatalog(mapper, loader);
        var summonCatalog = new com.academy.arena.domain.catalog.OriginalHeroSummonCatalog(
                mapper, loader, heroCatalog);
        var catalog = new OriginalHeroAcquisitionCatalog(mapper, loader, heroCatalog, summonCatalog);

        var coverage = catalog.getAcquisitionCoverage();
        assertEquals(95, coverage.path("playableHeroCount").asInt());
        assertEquals(95, coverage.path("coveredPlayableHeroIds").size());
        assertEquals(0, coverage.path("uncoveredPlayableHeroIds").size());
        assertEquals(64, catalog.getActivityHeroExchange().size());
        assertEquals(6, catalog.getProphetExchange().size());
        assertEquals(39, catalog.getHeroSoulRules().size());

        var nonPlayable = catalog.getNonPlayableHeroes();
        assertEquals(2, nonPlayable.size());
        assertEquals(12408, nonPlayable.get(0).path("originalHeroId").asInt());
        assertEquals("placeholder", nonPlayable.get(0).path("kind").asText());
        assertEquals(52512, nonPlayable.get(1).path("originalHeroId").asInt());
        assertEquals("npc", nonPlayable.get(1).path("kind").asText());
    }

    @Test
    void acquisitionRecordMatchesTheActualGuideTaskRewardNotJustItsUiAction() throws IOException {
        String configured = System.getProperty("academy.classic.game-dir");
        if (configured == null || configured.isBlank()) {
            configured = System.getenv("ACADEMY_CLASSIC_GAME_DIR");
        }
        Assumptions.assumeTrue(configured != null && !configured.isBlank(),
                "Set academy.classic.game-dir or ACADEMY_CLASSIC_GAME_DIR to the extracted APK assets directory.");
        Path sourceFile = Path.of(configured).resolve("src/data/TAB_GuideTask_1.lua");
        Assumptions.assumeTrue(Files.isRegularFile(sourceFile),
                "The extracted APK guide-task source is not available: " + sourceFile);
        String source = Files.readString(sourceFile);

        // TAB_GuideTask[5003]: next task 5004, action Button_call_one, fixed reward {{12516}}.
        assertTrue(source.contains(
                "TAB_GuideTask[5003] = {5004,{},0,{\"g_openDlgWithName(%s,DlgManager._ui):changeCall({index = 1})\",\"UICall\"},0,{},{{\"UICall\",300}},100,1,{\"UICall\",\"Button_call_one\"},3,{{12516}},3,1,{},{},5,{},{},75,{0}}"
        ));

        // The later tutorial tasks use 12516 as a battle target / hero to inspect or upgrade.
        // They are not additional summon rewards.
        assertTrue(source.contains("TAB_GuideTask[5010] = {5011"));
        assertTrue(source.contains("TAB_GuideTask[5011] = {5012"));
    }
}
