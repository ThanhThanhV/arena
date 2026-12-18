package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalVideoUserState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalVideoUserStateRepository extends JpaRepository<OriginalVideoUserState, Long> {
    Optional<OriginalVideoUserState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
