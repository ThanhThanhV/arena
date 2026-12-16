package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalEquipmentInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalEquipmentInstanceRepository extends JpaRepository<OriginalEquipmentInstance, Long> {
    List<OriginalEquipmentInstance> findByPlayerIdOrderByIdAsc(Long playerId);

    Optional<OriginalEquipmentInstance> findByIdAndPlayerId(Long id, Long playerId);

    List<OriginalEquipmentInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdOrderByEquippedSlotIndexAsc(
            Long playerId, Long originalHeroInstanceId);

    Optional<OriginalEquipmentInstance> findByPlayerIdAndEquippedOriginalHeroInstanceIdAndEquippedSlotIndex(
            Long playerId, Long originalHeroInstanceId, Integer slotIndex);

    void deleteByPlayerId(Long playerId);
}
