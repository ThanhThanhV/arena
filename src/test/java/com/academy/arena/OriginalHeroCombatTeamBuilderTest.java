package com.academy.arena;

import com.academy.arena.domain.catalog.GameCatalog;
import com.academy.arena.domain.catalog.OriginalHeroBaseProfile;
import com.academy.arena.domain.catalog.OriginalHeroCatalog;
import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.domain.enums.BattleEventType;
import com.academy.arena.dto.FactionAuraDto;
import com.academy.arena.dto.HeroStatsDto;
import com.academy.arena.repository.EquipmentInstanceRepository;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.GuildTechRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.RelicRepository;
import com.academy.arena.repository.SigilRepository;
import com.academy.arena.repository.TalentItemRepository;
import com.academy.arena.service.ArtifactService;
import com.academy.arena.service.CombatTeamBuilderService;
import com.academy.arena.service.CombatEngineService;
import com.academy.arena.service.CombatUnit;
import com.academy.arena.service.DuelDiskService;
import com.academy.arena.service.OriginalHeroCombatProfileService;
import com.academy.arena.service.StatCalculatorService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class OriginalHeroCombatTeamBuilderTest {

    @Test
    void refusesPrototypeFallbackWhenNoOriginalHeroIsOwned() {
        HeroInstanceRepository legacyHeroes = mock(HeroInstanceRepository.class);
        FormationSlotRepository slots = mock(FormationSlotRepository.class);
        OriginalHeroInstanceRepository originalHeroes = mock(OriginalHeroInstanceRepository.class);
        GameCatalog prototypeCatalog = mock(GameCatalog.class);
        PlayerProfile player = new PlayerProfile();
        player.setId(8L);
        player.setFormationPattern(FormationPattern.BALANCED);
        when(slots.findByPlayerIdOrderBySlotIndexAsc(8L)).thenReturn(List.of());
        when(originalHeroes.findByPlayerIdOrderByIdAsc(8L)).thenReturn(List.of());

        CombatTeamBuilderService builder = new CombatTeamBuilderService(
                legacyHeroes, slots,
                mock(EquipmentInstanceRepository.class),
                mock(GuildTechRepository.class),
                mock(TalentItemRepository.class),
                mock(SigilRepository.class),
                mock(RelicRepository.class),
                mock(ArtifactService.class),
                mock(DuelDiskService.class),
                prototypeCatalog,
                mock(StatCalculatorService.class),
                originalHeroes, mock(OriginalHeroCatalog.class),
                mock(OriginalHeroCombatProfileService.class)
        );

        CombatTeamBuilderService.TeamBuild team = builder.buildActiveFormationTeam(player);

        assertTrue(team.units().isEmpty(), "An empty canonical roster must not be replaced by prototype heroes.");
        assertEquals(0L, team.totalPower());
        verify(prototypeCatalog, never()).getHero(anyString());
        verify(legacyHeroes, never()).findByPlayerIdOrderByIdAsc(8L);
    }

    @Test
    void buildsCampaignTeamFromOwnedOriginalHeroWithoutLoadingPrototypeTemplate() {
        HeroInstanceRepository legacyHeroes = mock(HeroInstanceRepository.class);
        FormationSlotRepository slots = mock(FormationSlotRepository.class);
        OriginalHeroInstanceRepository originalHeroes = mock(OriginalHeroInstanceRepository.class);
        OriginalHeroCatalog originalCatalog = mock(OriginalHeroCatalog.class);
        OriginalHeroCombatProfileService profiles = mock(OriginalHeroCombatProfileService.class);
        GameCatalog prototypeCatalog = mock(GameCatalog.class);
        ArtifactService artifacts = mock(ArtifactService.class);

        PlayerProfile player = new PlayerProfile();
        player.setId(7L);
        player.setFormationPattern(FormationPattern.BALANCED);

        OriginalHeroInstance instance = new OriginalHeroInstance();
        instance.setId(71L);
        instance.setPlayerId(7L);
        instance.setOriginalHeroId(12516L);

        when(slots.findByPlayerIdOrderBySlotIndexAsc(7L)).thenReturn(List.of());
        when(originalHeroes.findByPlayerIdOrderByIdAsc(7L)).thenReturn(List.of(instance));

        OriginalHeroBaseProfile base = new OriginalHeroBaseProfile(
                12516L, "Angewomon", "source hero", 1, 2, "Pháp Sư",
                12516L, 5, 12516L, 12516L, 125160L, 125160L,
                List.of(125161L, 125162L, 125163L), List.of(125161L, 125162L, 125163L),
                List.of(), List.of(), 1_010_500L, 221_500L, 57_800L, 55_300L,
                Map.of(2, 726L, 3, 155L, 4, 42L, 5, 104L, 105, 10_000L, 106, 15_000L),
                13, 151609L, 205, false, List.of(4001, 4002, 4003, 4004), List.of()
        );
        var profileData = new OriginalHeroCombatProfileService.CombatProfileDto(
                71L, 12516L, 1, 205, 5, 0,
                base, null, null, null, null, Map.of(), List.of()
        );
        when(profiles.getOwnedProfile(71L, 7L)).thenReturn(profileData);
        var heroJson = new ObjectMapper().createObjectNode()
                .put("playable", true)
                .put("modelId", "125161");
        when(originalCatalog.getHero(12516L)).thenReturn(heroJson);

        CombatTeamBuilderService builder = new CombatTeamBuilderService(
                legacyHeroes, slots,
                mock(EquipmentInstanceRepository.class),
                mock(GuildTechRepository.class),
                mock(TalentItemRepository.class),
                mock(SigilRepository.class),
                mock(RelicRepository.class),
                artifacts,
                mock(DuelDiskService.class),
                prototypeCatalog,
                mock(StatCalculatorService.class),
                originalHeroes, originalCatalog, profiles
        );

        CombatTeamBuilderService.TeamBuild team = builder.buildActiveFormationTeam(player);

        assertEquals(1, team.units().size());
        var unit = team.units().getFirst();
        assertEquals("ORIGINAL_12516", unit.getTemplate().code());
        assertEquals("Angewomon", unit.getTemplate().name());
        assertEquals("sanim_125161", unit.toSnapshot().assetKey());
        assertEquals(726L, unit.getMaxHp());
        assertEquals(155L, unit.getBaseAtk());
        assertEquals(Integer.MAX_VALUE, unit.getTemplate().activeSkill1().firstCastRound());
        assertEquals(Integer.MAX_VALUE, unit.getTemplate().ultimateSkill().firstCastRound());
        assertNull(team.duelDiskSpec());
        assertEquals(0.0, team.aura().atkBonusPct());
        verify(prototypeCatalog, never()).getHero(anyString());
        verify(profiles).getOwnedProfile(71L, 7L);

        var enemyTemplate = new GameCatalog().getHero("SCI_KAEL");
        CombatUnit enemy = new CombatUnit("E_0", false, 0, enemyTemplate, 1, 1,
                false, new HeroStatsDto(10_000, 10, 10, 1, 0.0, 100));
        FactionAuraDto noAura = new FactionAuraDto("None", "", 0.0, 0.0, 0.0);
        var report = new CombatEngineService().simulate(
                1, "1-1", "Original hero smoke test", "academy_courtyard",
                team.units(), List.of(enemy), team.aura(), noAura, 123L
        );
        assertTrue(report.events().stream().anyMatch(event ->
                event.type() == BattleEventType.BASIC_ATTACK && "P_5".equals(event.actorUnitId())),
                "Canonical original hero must execute a basic attack in the combat engine.");
    }
}
