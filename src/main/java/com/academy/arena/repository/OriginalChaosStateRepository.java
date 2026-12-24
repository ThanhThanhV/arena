package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalChaosState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface OriginalChaosStateRepository extends JpaRepository<OriginalChaosState, Long> {
    Optional<OriginalChaosState> findByPlayerId(Long playerId);

    boolean existsByWeekStartBefore(LocalDate monday);

    List<OriginalChaosState> findByWeekStartBefore(LocalDate monday);

    void deleteByPlayerId(Long playerId);
}
