package com.academy.arena.service;

import com.academy.arena.domain.entity.FormationSlot;
import com.academy.arena.domain.entity.HeroInstance;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.domain.enums.FormationPattern;
import com.academy.arena.dto.FormationUpdateRequest;
import com.academy.arena.repository.FormationSlotRepository;
import com.academy.arena.repository.HeroInstanceRepository;
import com.academy.arena.repository.PlayerProfileRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class FormationService {

    private final PlayerBootstrapService bootstrapService;
    private final PlayerProfileRepository playerRepo;
    private final HeroInstanceRepository heroRepo;
    private final FormationSlotRepository slotRepo;

    public FormationService(PlayerBootstrapService bootstrapService,
                            PlayerProfileRepository playerRepo,
                            HeroInstanceRepository heroRepo,
                            FormationSlotRepository slotRepo) {
        this.bootstrapService = bootstrapService;
        this.playerRepo = playerRepo;
        this.heroRepo = heroRepo;
        this.slotRepo = slotRepo;
    }

    @Transactional
    public void updateFormation(FormationUpdateRequest request) {
        if (request == null || request.pattern() == null || request.slots() == null) {
            throw new IllegalArgumentException("Dữ liệu đội hình không hợp lệ.");
        }

        PlayerProfile profile = playerRepo.findByIdForUpdate(bootstrapService.getOrCreateDefaultPlayer().getId())
                .orElseThrow(() -> new IllegalStateException("Không tìm thấy hồ sơ người chơi."));
        Set<Long> ownedIds = new HashSet<>();
        for (HeroInstance h : heroRepo.findByPlayerIdOrderByIdAsc(profile.getId())) {
            ownedIds.add(h.getId());
        }

        Map<Integer, Long> assignedBySlot = new HashMap<>();
        Set<Integer> seenSlots = new HashSet<>();
        Set<Long> usedHeroIds = new HashSet<>();

        for (FormationUpdateRequest.SlotAssignment assignment : request.slots()) {
            int idx = assignment.slotIndex();
            if (idx < 0 || idx >= FormationPattern.MAX_TEAM_SIZE) {
                throw new IllegalArgumentException("Vị trí ô đội hình không hợp lệ: " + idx);
            }
            if (!seenSlots.add(idx)) {
                throw new IllegalArgumentException("Không thể gán trùng vị trí ô đội hình: " + idx);
            }
            Long heroId = assignment.heroInstanceId();
            if (heroId != null) {
                if (!ownedIds.contains(heroId)) {
                    throw new IllegalArgumentException("Tướng #" + heroId + " không thuộc sở hữu của bạn.");
                }
                if (!usedHeroIds.add(heroId)) {
                    throw new IllegalArgumentException("Không thể xếp trùng cùng một tướng vào nhiều ô.");
                }
            }
            assignedBySlot.put(idx, heroId);
        }

        if (usedHeroIds.isEmpty()) {
            throw new IllegalStateException("Đội hình phải có ít nhất 1 tướng ra trận.");
        }

        profile.setFormationPattern(request.pattern());
        playerRepo.save(profile);

        List<FormationSlot> existingSlots = slotRepo.findByPlayerIdOrderBySlotIndexAsc(profile.getId());
        for (FormationSlot slot : existingSlots) {
            slot.setHeroInstanceId(assignedBySlot.getOrDefault(slot.getSlotIndex(), null));
            slot.setOriginalHeroInstanceId(null);
            slotRepo.save(slot);
        }
    }
}
