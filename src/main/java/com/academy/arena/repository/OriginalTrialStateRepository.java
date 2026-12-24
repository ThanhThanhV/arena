package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalTrialState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface OriginalTrialStateRepository extends JpaRepository<OriginalTrialState, Long> {
    Optional<OriginalTrialState> findByPlayerId(Long playerId);

    boolean existsByPlayDayBefore(LocalDate day);

    List<OriginalTrialState> findByPlayDayBefore(LocalDate day);

    void deleteByPlayerId(Long playerId);
}
