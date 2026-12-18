package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalFavorState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalFavorStateRepository extends JpaRepository<OriginalFavorState, Long> {
    Optional<OriginalFavorState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
