package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalRaceTowerState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalRaceTowerStateRepository extends JpaRepository<OriginalRaceTowerState, Long> {

    Optional<OriginalRaceTowerState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
