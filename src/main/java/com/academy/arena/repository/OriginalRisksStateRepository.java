package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalRisksState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalRisksStateRepository extends JpaRepository<OriginalRisksState, Long> {
    Optional<OriginalRisksState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
