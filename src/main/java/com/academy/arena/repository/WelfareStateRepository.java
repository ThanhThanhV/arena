package com.academy.arena.repository;

import com.academy.arena.domain.entity.WelfareState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface WelfareStateRepository extends JpaRepository<WelfareState, Long> {
    Optional<WelfareState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
