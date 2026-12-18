package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalDuelDiskState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalDuelDiskStateRepository extends JpaRepository<OriginalDuelDiskState, Long> {
    Optional<OriginalDuelDiskState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
