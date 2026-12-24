package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalTempleState;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OriginalTempleStateRepository extends JpaRepository<OriginalTempleState, Long> {
    void deleteByPlayerId(Long playerId);
}
