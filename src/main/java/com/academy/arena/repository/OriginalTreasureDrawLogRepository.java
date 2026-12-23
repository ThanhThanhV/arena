package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalTreasureDrawLog;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface OriginalTreasureDrawLogRepository extends JpaRepository<OriginalTreasureDrawLog, Long> {
    List<OriginalTreasureDrawLog> findByPlayerIdOrderByIdDesc(Long playerId);

    List<OriginalTreasureDrawLog> findByValuableTrueOrderByIdDesc(Limit limit);

    void deleteByPlayerId(Long playerId);
}
