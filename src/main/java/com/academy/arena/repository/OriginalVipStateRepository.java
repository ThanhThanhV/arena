package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalVipState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalVipStateRepository extends JpaRepository<OriginalVipState, Long> {

    Optional<OriginalVipState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
