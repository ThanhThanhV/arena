package com.academy.arena.service;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.OriginalHeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.OriginalHeroFormationUpdateRequest;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.OriginalHeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Persists a formation made exclusively from owned original APK hero instances. */
@Service
public class OriginalHeroFormationService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepository;
    private final OriginalHeroInstanceRepository heroRepository;
    private final FormationSlotRepository slotRepository;

    public OriginalHeroFormationService(
            PlayerBootstrapService bootstrapService,
            PlayerProfileRepository playerRepository,
            OriginalHeroInstanceRepository heroRepository,
            FormationSlotRepository slotRepository) {
        this.bootstrapService = bootstrapService;
        this.playerRepository = playerRepository;
        this.heroRepository = heroRepository;
        this.slotRepository = slotRepository;
    }

    @Transactional
    public FormationDto getFormation() {
        PlayerProfile bootstrapped = bootstrapService.getOrCreateDefaultPlayer();
        PlayerProfile player = playerRepository.findByIdForUpdate(bootstrapped.getId()).orElse(bootstrapped);
        List<FormationSlot> slots = slotRepository.findByPlayerIdOrderBySlotIndexAsc(player.getId());
        boolean hasOriginalHero = slots.stream().anyMatch(slot -> slot.getOriginalHeroInstanceId() != null);
        if (!hasOriginalHero) {
            List<OriginalHeroInstance> ownedHeroes =
                    heroRepository.findByPlayerIdOrderByIdAsc(player.getId());
            if (!ownedHeroes.isEmpty()) {
                // QUY ƯỚC dự án: tự đưa tướng hướng dẫn vào vị trí giữa của đội hình 5 ô.
                OriginalHeroInstance defaultHero = ownedHeroes.stream()
                        .filter(hero -> hero.getOriginalHeroId() == 12516L)
                        .findFirst()
                        .orElse(ownedHeroes.getFirst());
                Map<Integer, FormationSlot> existingByIndex = new HashMap<>();
                for (FormationSlot slot : slots) existingByIndex.put(slot.getSlotIndex(), slot);
                List<FormationSlot> initialized = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
                for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
                    FormationSlot slot = existingByIndex.get(index);
                    if (slot == null) {
                        slot = new FormationSlot();
                        slot.setPlayerId(player.getId());
                        slot.setSlotIndex(index);
                    }
                    slot.setHeroInstanceId(null);
                    slot.setOriginalHeroInstanceId(index == 2 ? defaultHero.getId() : null);
                    initialized.add(slotRepository.save(slot));
                }
                slots = initialized;
                hasOriginalHero = true;
            }
        } else if (slots.stream().anyMatch(slot -> slot.getHeroInstanceId() != null)) {
            // Dọn tham chiếu prototype còn sót trên các slot đã chuyển sang tướng gốc.
            for (FormationSlot slot : slots) {
                if (slot.getHeroInstanceId() != null) {
                    slot.setHeroInstanceId(null);
                    slotRepository.save(slot);
                }
            }
        }
        if (hasOriginalHero && (player.getFormationPattern() == null
                || !player.getFormationPattern().isOriginalApkArrangement())) {
            player.setFormationPattern(FormationPattern.APK_RING_WIND);
            playerRepository.save(player);
        }
        return toDto(player, slots);
    }

    @Transactional
    public FormationDto updateFormation(OriginalHeroFormationUpdateRequest request) {
        if (request == null || request.pattern() == null || request.slots() == null) {
            throw new IllegalArgumentException("Dữ liệu đội hình tướng gốc không hợp lệ.");
        }

        PlayerProfile player = playerRepository.findByIdForUpdate(
                        bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        if (!request.pattern().isOriginalApkArrangement()) {
            throw new IllegalArgumentException("Chỉ chấp nhận 6 trận pháp trong TAB_Arrangment của APK gốc.");
        }
        if (player.getPlayerLevel() < request.pattern().getRequiredPlayerLevel()) {
            throw new IllegalStateException("Trận pháp " + request.pattern().getDisplayName()
                    + " mở ở cấp " + request.pattern().getRequiredPlayerLevel() + ".");
        }

        Set<Long> ownedInstanceIds = new HashSet<>();
        for (OriginalHeroInstance hero : heroRepository.findByPlayerIdOrderByIdAsc(player.getId())) {
            ownedInstanceIds.add(hero.getId());
        }

        Map<Integer, Long> assignedBySlot = new HashMap<>();
        Set<Integer> seenSlots = new HashSet<>();
        Set<Long> usedInstances = new HashSet<>();
        for (OriginalHeroFormationUpdateRequest.SlotAssignment assignment : request.slots()) {
            if (assignment == null) {
                throw new IllegalArgumentException("Vị trí đội hình không hợp lệ.");
            }
            int slotIndex = assignment.slotIndex();
            if (slotIndex < 0 || slotIndex >= FormationPattern.MAX_TEAM_SIZE) {
                throw new IllegalArgumentException("Vị trí ô đội hình không hợp lệ: " + slotIndex);
            }
            if (!seenSlots.add(slotIndex)) {
                throw new IllegalArgumentException("Không thể gán trùng vị trí ô đội hình: " + slotIndex);
            }

            Long instanceId = assignment.originalHeroInstanceId();
            if (instanceId != null) {
                if (!ownedInstanceIds.contains(instanceId)) {
                    throw new IllegalArgumentException(
                            "Tướng gốc instance #" + instanceId + " không thuộc sở hữu của bạn.");
                }
                if (!usedInstances.add(instanceId)) {
                    throw new IllegalArgumentException("Không thể xếp trùng cùng một tướng gốc vào nhiều ô.");
                }
            }
            assignedBySlot.put(slotIndex, instanceId);
        }

        if (usedInstances.isEmpty()) {
            throw new IllegalStateException("Đội hình phải có ít nhất 1 tướng gốc ra trận.");
        }

        player.setFormationPattern(request.pattern());
        playerRepository.save(player);

        Map<Integer, FormationSlot> existingByIndex = new HashMap<>();
        for (FormationSlot slot : slotRepository.findByPlayerIdOrderBySlotIndexAsc(player.getId())) {
            existingByIndex.put(slot.getSlotIndex(), slot);
        }

        List<FormationSlot> updated = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int slotIndex = 0; slotIndex < FormationPattern.MAX_TEAM_SIZE; slotIndex++) {
            FormationSlot slot = existingByIndex.get(slotIndex);
            if (slot == null) {
                slot = new FormationSlot();
                slot.setPlayerId(player.getId());
                slot.setSlotIndex(slotIndex);
            }
            slot.setHeroInstanceId(null);
            slot.setOriginalHeroInstanceId(assignedBySlot.get(slotIndex));
            updated.add(slotRepository.save(slot));
        }
        return toDto(player, updated);
    }

    private FormationDto toDto(PlayerProfile player, List<FormationSlot> slots) {
        FormationPattern pattern = player.getFormationPattern();
        if (pattern == null || !pattern.isOriginalApkArrangement()) {
            pattern = FormationPattern.APK_RING_WIND;
        }
        Map<Integer, Long> instanceBySlot = new HashMap<>();
        for (FormationSlot slot : slots) {
            if (slot.getSlotIndex() >= 0 && slot.getSlotIndex() < FormationPattern.MAX_TEAM_SIZE) {
                instanceBySlot.put(slot.getSlotIndex(), slot.getOriginalHeroInstanceId());
            }
        }
        List<SlotDto> result = new ArrayList<>(FormationPattern.MAX_TEAM_SIZE);
        for (int index = 0; index < FormationPattern.MAX_TEAM_SIZE; index++) {
            result.add(new SlotDto(index, pattern.getGridCellForSlot(index),
                    instanceBySlot.get(index)));
        }
        return new FormationDto(pattern, player.getPlayerLevel(), List.copyOf(result));
    }

    public record FormationDto(FormationPattern pattern, int playerLevel, List<SlotDto> slots) { }
    public record SlotDto(int slotIndex, int gridCell, Long originalHeroInstanceId) { }
}
