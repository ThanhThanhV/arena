package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHeroExpansionState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalHeroExpansionStateRepository extends JpaRepository<OriginalHeroExpansionState, Long> {
    Optional<OriginalHeroExpansionState> findByHeroInstanceId(Long heroInstanceId);
    List<OriginalHeroExpansionState> findByPlayerId(Long playerId);
    List<OriginalHeroExpansionState> findByFollowerGradeGreaterThanEqual(int followerGrade);
    void deleteByHeroInstanceId(Long heroInstanceId);
    void deleteByPlayerId(Long playerId);
}
