package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalShopExtrasState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OriginalShopExtrasStateRepository extends JpaRepository<OriginalShopExtrasState, Long> {
    Optional<OriginalShopExtrasState> findByPlayerId(Long playerId);
    void deleteByPlayerId(Long playerId);
}
