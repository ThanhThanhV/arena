package com.academy.arena;

import com.academy.arena.domain.catalog.OriginalEquipmentCatalog;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.catalog.OriginalHeroProgressionCatalog;
import com.academy.arena.domain.catalog.OriginalHeroSourceCatalog;
import com.academy.arena.domain.catalog.OriginalHeroStarModel;
import com.academy.arena.domain.catalog.OriginalHeroStarProgression;
import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import com.academy.arena.domain.enums.Faction;
import com.academy.arena.domain.enums.HeroRole;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.OriginalHeroStatCalculatorService;
import com.academy.arena.service.PlayerBootstrapService;
import com.academy.arena.service.StatCalculatorService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.DefaultResourceLoader;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;

class OriginalHeroStatCalculatorTest {

    private final ObjectMapper mapper = new ObjectMapper();
    private final DefaultResourceLoader loader = new DefaultResourceLoader();
    private final OriginalHeroCatalog heroCatalog = new OriginalHeroCatalog(mapper, loader);
    private final OriginalHeroSourceCatalog sourceCatalog = new OriginalHeroSourceCatalog(mapper, loader);
    private final OriginalHeroProgressionCatalog progressionCatalog = new OriginalHeroProgressionCatalog(mapper, loader);
    private final OriginalEquipmentCatalog equipmentCatalog = new OriginalEquipmentCatalog(mapper, loader);
    private final StatCalculatorService statCalc = new StatCalculatorService();
    private final OriginalHeroStatCalculatorService calculator =
            new OriginalHeroStatCalculatorService(progressionCatalog, equipmentCatalog, statCalc);

    @Test
    void matchesTabStarModelWithZeroErrorAcrossFiveToThirteenStars() {
        long[] heroIds = {41514L, 12516L, 11512L}; // Tohka, Angewomon, Mikasa
        for (long heroId : heroIds) {
            var base = sourceCatalog.getBaseProfile(heroId);
            var heroNode = progressionCatalog.getHero(heroId);
            for (var starRow : heroNode.path("starModels")) {
                int star = starRow.path("values").get(1).asInt();
                if (star < 5 || star > 13) continue;
                OriginalHeroStarModel expectedModel = progressionCatalog.getStarModel(heroId, star);
                OriginalHeroStarProgression starProg = progressionCatalog.getStarProgression(heroId, star);
                Map<Integer, Long> actual = calculator.computeRawBaseAttributes(
                        base, expectedModel.maxLevel(), star, starProg.maxBreakLevel());

                assertEquals(expectedModel.attributes().get(18), actual.get(2),
                        () -> "HP mismatch for hero " + heroId + " at " + star + "★");
                assertEquals(expectedModel.attributes().get(19), actual.get(3),
                        () -> "ATK mismatch for hero " + heroId + " at " + star + "★");
                assertEquals(expectedModel.attributes().get(20), actual.get(4),
                        () -> "DEF mismatch for hero " + heroId + " at " + star + "★");
                assertEquals(expectedModel.attributes().get(21), actual.get(5),
                        () -> "SPD mismatch for hero " + heroId + " at " + star + "★");
            }
        }
    }

    @Test
    void scalesWithPassiveAttributesAndCanonicalEquipment() {
        var profileService = new OriginalHeroCombatProfileService(
                heroCatalog, sourceCatalog, progressionCatalog,
                mock(PlayerBootstrapService.class), mock(OriginalHeroInstanceRepository.class));
        var tohkaLv1 = profileService.getDefaultProfile(41514L);

        var bareStats = calculator.computeCoreWithPassivesAndEquipment(tohkaLv1, List.of());
        var rawLv1 = calculator.computeRawBaseAttributes(tohkaLv1.base(), 1, 5, 0);

        // Tohka 5★ mở khóa nội tại tăng % Công/HP nên chỉ số thực phải cao hơn chỉ số gốc thuần
        assertTrue(bareStats.hp() > rawLv1.get(2), "Unlocked passive should boost Tohka HP");
        assertTrue(bareStats.atk() > rawLv1.get(3), "Unlocked passive should boost Tohka ATK");
        assertTrue(bareStats.combatPower() > 0L);

        // Mặc trang bị canonical từ TAB_Item + cường hóa +10 phải tăng chỉ số & lực chiến
        var anyWeapon = equipmentCatalog.getByType(4001).getFirst();
        OriginalEquipmentInstance eq = new OriginalEquipmentInstance();
        eq.setConfigId(anyWeapon.configId());
        eq.setEnhanceLevel(10);

        var equippedStats = calculator.computeCoreWithPassivesAndEquipment(tohkaLv1, List.of(eq));
        assertTrue(equippedStats.atk() > bareStats.atk() || equippedStats.hp() > bareStats.hp(),
                "Canonical equipment should increase core stats");
        assertTrue(equippedStats.combatPower() > bareStats.combatPower());
    }

    @Test
    void mapsHeroRaceAndHeroTypeExactlyToCanonicalEnums() {
        assertEquals(Faction.SCIENCE, OriginalHeroStatCalculatorService.mapRaceToFaction(1));
        assertEquals(Faction.MAGIC, OriginalHeroStatCalculatorService.mapRaceToFaction(2));
        assertEquals(Faction.COMBAT, OriginalHeroStatCalculatorService.mapRaceToFaction(3));
        assertEquals(Faction.DIVINE, OriginalHeroStatCalculatorService.mapRaceToFaction(4));
        assertEquals(Faction.DEMON, OriginalHeroStatCalculatorService.mapRaceToFaction(5));
        assertEquals(Faction.CHAOS, OriginalHeroStatCalculatorService.mapRaceToFaction(7));

        assertEquals(HeroRole.DPS, OriginalHeroStatCalculatorService.mapHeroTypeToRole(1));
        assertEquals(HeroRole.CONTROL, OriginalHeroStatCalculatorService.mapHeroTypeToRole(2));
        assertEquals(HeroRole.TANK, OriginalHeroStatCalculatorService.mapHeroTypeToRole(3));
        assertEquals(HeroRole.SUPPORT, OriginalHeroStatCalculatorService.mapHeroTypeToRole(4));
    }
}
