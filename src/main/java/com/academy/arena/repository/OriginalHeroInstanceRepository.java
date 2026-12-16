package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHeroInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalHeroInstanceRepository extends JpaRepository<OriginalHeroInstance, Long> {
    List<OriginalHeroInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<OriginalHeroInstance> findByIdAndPlayerId(Long id, Long playerId);
    Optional<OriginalHeroInstance> findFirstByPlayerIdAndOriginalHeroIdOrderByIdAsc(Long playerId, Long originalHeroId);
    boolean existsByPlayerIdAndOriginalHeroId(Long playerId, Long originalHeroId);
    long countByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
