package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalMissionState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalMissionStateRepository extends JpaRepository<OriginalMissionState, Long> {
    Optional<OriginalMissionState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
