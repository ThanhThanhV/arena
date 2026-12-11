package com.academy.arena.repository;

import com.academy.arena.domain.entity.ArtifactInstance;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ArtifactInstanceRepository extends JpaRepository<ArtifactInstance, Long> {
    long countByPlayerId(Long playerId);
    List<ArtifactInstance> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<ArtifactInstance> findByPlayerIdAndArtifactCode(Long playerId, String artifactCode);
    void deleteByPlayerId(Long playerId);
}
