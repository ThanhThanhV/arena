package com.academy.arena;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import com.academy.arena.service.OriginalHeroFormationService;
import com.academy.arena.service.PlayerBootstrapService;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class OriginalHeroFormationServiceTest {

    @Test
    void defaultsEmptyOriginalFormationToTheFirstApkArrangement() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var players = mock(PlayerProfileRepository.class);
        var heroes = mock(OriginalHeroInstanceRepository.class);
        var slots = mock(FormationSlotRepository.class);
        var player = player(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(heroes.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(hero(125L, 12516L)));
        when(slots.findByPlayerIdOrderBySlotIndexAsc(77L)).thenReturn(List.of());
        when(slots.save(any(FormationSlot.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var service = new OriginalHeroFormationService(bootstrap, players, heroes, slots);
        var result = service.getFormation();

        assertEquals(FormationPattern.APK_RING_WIND, result.pattern());
        assertEquals(1, result.playerLevel());
        assertEquals(List.of(1, 3, 5, 6, 8),
                result.slots().stream().map(OriginalHeroFormationService.SlotDto::gridCell).toList());
        assertEquals(125L, result.slots().get(2).originalHeroInstanceId(),
                "Tutorial hero 12516 must be assigned to the middle formation slot.");
        assertEquals(5, result.slots().size());
        verify(slots, times(5)).save(argThat(slot -> slot.getHeroInstanceId() == null));
    }

    @Test
    void usesFirstOwnedOriginalHeroWhenTutorialHeroIsNotOwned() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var players = mock(PlayerProfileRepository.class);
        var heroes = mock(OriginalHeroInstanceRepository.class);
        var slots = mock(FormationSlotRepository.class);
        var player = player(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(heroes.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(
                hero(101L, 41514L), hero(102L, 12517L)));
        when(slots.findByPlayerIdOrderBySlotIndexAsc(77L)).thenReturn(List.of());
        when(slots.save(any(FormationSlot.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var result = new OriginalHeroFormationService(bootstrap, players, heroes, slots).getFormation();

        assertEquals(101L, result.slots().get(2).originalHeroInstanceId());
        assertTrue(result.slots().stream().filter(slot -> slot.slotIndex() != 2)
                .allMatch(slot -> slot.originalHeroInstanceId() == null));
    }

    @Test
    void migratesPreviouslySavedOriginalSlotsToTheFirstApkArrangement() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var players = mock(PlayerProfileRepository.class);
        var heroes = mock(OriginalHeroInstanceRepository.class);
        var slots = mock(FormationSlotRepository.class);
        var player = player(77L);
        var originalSlot = new FormationSlot();
        originalSlot.setPlayerId(77L);
        originalSlot.setSlotIndex(0);
        originalSlot.setOriginalHeroInstanceId(101L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(slots.findByPlayerIdOrderBySlotIndexAsc(77L)).thenReturn(List.of(originalSlot));

        var service = new OriginalHeroFormationService(bootstrap, players, heroes, slots);
        var result = service.getFormation();

        assertEquals(FormationPattern.APK_RING_WIND, player.getFormationPattern());
        assertEquals(FormationPattern.APK_RING_WIND, result.pattern());
        verify(players).save(player);
    }

    @Test
    void savesCanonicalInstanceIdsAndClearsPrototypeReferences() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var players = mock(PlayerProfileRepository.class);
        var heroes = mock(OriginalHeroInstanceRepository.class);
        var slots = mock(FormationSlotRepository.class);
        var player = player(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(players.findByIdForUpdate(77L)).thenReturn(Optional.of(player));
        when(heroes.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(hero(101L, 41514L), hero(102L, 12516L)));
        when(slots.findByPlayerIdOrderBySlotIndexAsc(77L)).thenReturn(existingSlots(77L));
        when(slots.save(any(FormationSlot.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var service = new OriginalHeroFormationService(bootstrap, players, heroes, slots);
        var result = service.updateFormation(new OriginalHeroFormationUpdateRequest(
                FormationPattern.APK_RING_WIND,
                List.of(
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(0, 101L),
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(2, 102L)
                )
        ));

        assertEquals(FormationPattern.APK_RING_WIND, result.pattern());
        assertEquals(1, result.playerLevel());
        assertEquals(List.of(1, 3, 5, 6, 8), result.slots().stream().map(OriginalHeroFormationService.SlotDto::gridCell).toList());
        assertEquals(5, result.slots().size());
        assertEquals(101L, result.slots().get(0).originalHeroInstanceId());
        assertNull(result.slots().get(1).originalHeroInstanceId());
        assertEquals(102L, result.slots().get(2).originalHeroInstanceId());
        verify(players).save(player);
        verify(slots, times(5)).save(argThat(slot ->
                slot.getHeroInstanceId() == null));
    }

    @Test
    void rejectsOriginalArrangementUntilItsApkPlayerLevelUnlocks() {
        var fixture = fixture();
        fixture.player.setPlayerLevel(19);
        var service = new OriginalHeroFormationService(
                fixture.bootstrap, fixture.players, fixture.heroes, fixture.slots);

        assertThrows(IllegalStateException.class, () -> service.updateFormation(
                new OriginalHeroFormationUpdateRequest(FormationPattern.APK_LINH_DU, List.of(
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(0, 101L)
                ))
        ));
        verify(fixture.slots, never()).save(any(FormationSlot.class));
    }

    @Test
    void rejectsDuplicateCanonicalInstanceAcrossSlots() {
        var fixture = fixture();
        var service = new OriginalHeroFormationService(
                fixture.bootstrap, fixture.players, fixture.heroes, fixture.slots);

        assertThrows(IllegalArgumentException.class, () -> service.updateFormation(
                new OriginalHeroFormationUpdateRequest(FormationPattern.APK_RING_WIND, List.of(
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(0, 101L),
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(1, 101L)
                ))
        ));
        verify(fixture.slots, never()).save(any(FormationSlot.class));
    }

    @Test
    void rejectsInstanceNotOwnedByCurrentPlayer() {
        var fixture = fixture();
        var service = new OriginalHeroFormationService(
                fixture.bootstrap, fixture.players, fixture.heroes, fixture.slots);

        assertThrows(IllegalArgumentException.class, () -> service.updateFormation(
                new OriginalHeroFormationUpdateRequest(FormationPattern.APK_RING_WIND, List.of(
                        new OriginalHeroFormationUpdateRequest.SlotAssignment(0, 999L)
                ))
        ));
        verify(fixture.slots, never()).save(any(FormationSlot.class));
    }

    private static Fixture fixture() {
        var bootstrap = mock(PlayerBootstrapService.class);
        var players = mock(PlayerProfileRepository.class);
        var heroes = mock(OriginalHeroInstanceRepository.class);
        var slots = mock(FormationSlotRepository.class);
        var player = player(77L);
        when(bootstrap.getOrCreateDefaultPlayerForUpdate()).thenReturn(player);
        when(players.findByIdForUpdate(77L)).thenReturn(Optional.of(player));
        when(heroes.findByPlayerIdOrderByIdAsc(77L)).thenReturn(List.of(hero(101L, 41514L)));
        when(slots.findByPlayerIdOrderBySlotIndexAsc(77L)).thenReturn(existingSlots(77L));
        when(slots.save(any(FormationSlot.class))).thenAnswer(invocation -> invocation.getArgument(0));
        return new Fixture(bootstrap, players, heroes, slots, player);
    }

    private static PlayerProfile player(long id) {
        var player = new PlayerProfile();
        player.setId(id);
        player.setFormationPattern(FormationPattern.BALANCED);
        player.setPlayerLevel(1);
        return player;
    }

    private static OriginalHeroInstance hero(long instanceId, long originalHeroId) {
        var hero = new OriginalHeroInstance();
        hero.setId(instanceId);
        hero.setPlayerId(77L);
        hero.setOriginalHeroId(originalHeroId);
        return hero;
    }

    private static List<FormationSlot> existingSlots(long playerId) {
        return java.util.stream.IntStream.range(0, FormationPattern.MAX_TEAM_SIZE)
                .mapToObj(index -> {
                    var slot = new FormationSlot();
                    slot.setPlayerId(playerId);
                    slot.setSlotIndex(index);
                    slot.setHeroInstanceId(200L + index);
                    return slot;
                }).toList();
    }

    private record Fixture(
            PlayerBootstrapService bootstrap,
            PlayerProfileRepository players,
            OriginalHeroInstanceRepository heroes,
            FormationSlotRepository slots,
            PlayerProfile player
    ) { }
}
