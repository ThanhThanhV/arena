package com.academy.arena.repository;

import com.academy.arena.domain.entity.FormationSlot;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface FormationSlotRepository extends JpaRepository<FormationSlot, Long> {
    List<FormationSlot> findByPlayerIdOrderBySlotIndexAsc(Long playerId);
    void deleteByPlayerId(Long playerId);
}
