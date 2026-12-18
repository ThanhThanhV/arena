package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalBossState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalBossStateRepository extends JpaRepository<OriginalBossState, Long> {

    Optional<OriginalBossState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
