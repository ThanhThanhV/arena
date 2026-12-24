package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalModeRun;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalModeRunRepository extends JpaRepository<OriginalModeRun, Long> {
    Optional<OriginalModeRun> findByPlayerIdAndMode(Long playerId, String mode);
    List<OriginalModeRun> findByModeAndScoreGreaterThanOrderByScoreDescScoreAtAsc(String mode, long score);
    List<OriginalModeRun> findByModeAndPeriodDayAndScoreGreaterThanOrderByScoreDescScoreAtAsc(String mode, long periodDay, long score);
    void deleteByPlayerId(Long playerId);
}
