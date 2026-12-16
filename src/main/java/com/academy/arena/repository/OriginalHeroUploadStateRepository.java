package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalHeroUploadState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalHeroUploadStateRepository extends JpaRepository<OriginalHeroUploadState, Long> {
    Optional<OriginalHeroUploadState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
