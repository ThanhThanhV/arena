package com.academy.arena.repository;

import com.academy.arena.domain.entity.ResonanceSlot;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ResonanceSlotRepository extends JpaRepository<ResonanceSlot, Long> {
    List<ResonanceSlot> findByPlayerIdOrderBySlotIndexAsc(Long playerId);
    Optional<ResonanceSlot> findByPlayerIdAndSlotIndex(Long playerId, int slotIndex);
    Optional<ResonanceSlot> findByPlayerIdAndOriginalHeroInstanceId(Long playerId, Long originalHeroInstanceId);
    void deleteByPlayerId(Long playerId);
}
