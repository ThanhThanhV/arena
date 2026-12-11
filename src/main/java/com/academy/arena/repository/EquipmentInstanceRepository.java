package com.academy.arena.repository;

import com.academy.arena.domain.entity.EquipmentInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface EquipmentInstanceRepository extends JpaRepository<EquipmentInstance, Long> {
    long countByPlayerId(Long playerId);
    List<EquipmentInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    List<EquipmentInstance> findByPlayerIdAndEquippedHeroId(Long playerId, Long equippedHeroId);
    Optional<EquipmentInstance> findByIdAndPlayerId(Long id, Long playerId);
    void deleteByPlayerId(Long playerId);
}
