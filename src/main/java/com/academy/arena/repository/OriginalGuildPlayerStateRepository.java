package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalGuildPlayerState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalGuildPlayerStateRepository extends JpaRepository<OriginalGuildPlayerState, Long> {
    Optional<OriginalGuildPlayerState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
