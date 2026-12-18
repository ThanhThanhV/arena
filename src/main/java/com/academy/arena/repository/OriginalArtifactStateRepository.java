package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalArtifactState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalArtifactStateRepository extends JpaRepository<OriginalArtifactState, Long> {
    Optional<OriginalArtifactState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
