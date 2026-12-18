package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalArenaState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalArenaStateRepository extends JpaRepository<OriginalArenaState, Long> {
    Optional<OriginalArenaState> findByPlayerId(Long playerId);
    List<OriginalArenaState> findAllByOrderByScoreDescIdAsc();
    void deleteByPlayerId(Long playerId);
}
