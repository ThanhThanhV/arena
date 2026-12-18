package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalSupportState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalSupportStateRepository extends JpaRepository<OriginalSupportState, Long> {
    Optional<OriginalSupportState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
