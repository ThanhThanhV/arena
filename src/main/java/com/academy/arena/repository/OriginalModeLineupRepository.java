package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalModeLineup;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalModeLineupRepository extends JpaRepository<OriginalModeLineup, Long> {
    Optional<OriginalModeLineup> findByPlayerIdAndLineupType(Long playerId, int lineupType);
    List<OriginalModeLineup> findByPlayerIdOrderByLineupTypeAsc(Long playerId);
    void deleteByPlayerId(Long playerId);
}
