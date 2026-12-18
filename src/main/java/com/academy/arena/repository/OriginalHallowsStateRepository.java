package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHallowsState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalHallowsStateRepository extends JpaRepository<OriginalHallowsState, Long> {
    Optional<OriginalHallowsState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
