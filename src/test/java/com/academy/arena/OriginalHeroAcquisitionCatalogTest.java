package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalHeroAcquisitionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSummonCatalog;
import com.fasterxml.jackson.databind.ObjectMapper;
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
    void acquisitionRecordMatchesTheActualGuideTaskRewardNotJustItsUiAction() throws IOException {
        String source = Files.readString(Path.of(
                "src/main/java/com/academy/arena/game/assets/src/data/TAB_GuideTask_1.lua"
        ));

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
