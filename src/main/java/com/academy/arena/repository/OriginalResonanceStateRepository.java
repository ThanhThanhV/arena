package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalResonanceState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalResonanceStateRepository extends JpaRepository<OriginalResonanceState, Long> {
    Optional<OriginalResonanceState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
