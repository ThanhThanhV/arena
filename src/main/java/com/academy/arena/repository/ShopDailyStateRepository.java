package com.academy.arena.repository;

import com.academy.arena.domain.entity.ShopDailyState;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface ShopDailyStateRepository extends JpaRepository<ShopDailyState, Long> {
    Optional<ShopDailyState> findByPlayerId(Long playerId);

    void deleteByPlayerId(Long playerId);
}
