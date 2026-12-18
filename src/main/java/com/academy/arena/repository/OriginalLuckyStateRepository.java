package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalLuckyState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalLuckyStateRepository extends JpaRepository<OriginalLuckyState, Long> {
    Optional<OriginalLuckyState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
