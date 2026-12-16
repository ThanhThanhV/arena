package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalPveState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalPveStateRepository extends JpaRepository<OriginalPveState, Long> {
    Optional<OriginalPveState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
