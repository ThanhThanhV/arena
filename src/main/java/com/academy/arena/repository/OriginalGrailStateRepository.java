package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalGrailState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalGrailStateRepository extends JpaRepository<OriginalGrailState, Long> {
    Optional<OriginalGrailState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
