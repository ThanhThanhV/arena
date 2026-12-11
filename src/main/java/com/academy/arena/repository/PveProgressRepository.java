package com.academy.arena.repository;

import com.academy.arena.domain.entity.PveProgress;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface PveProgressRepository extends JpaRepository<PveProgress, Long> {
    Optional<PveProgress> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
