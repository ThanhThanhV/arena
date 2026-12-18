package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalActivityState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalActivityStateRepository extends JpaRepository<OriginalActivityState, Long> {
    Optional<OriginalActivityState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
