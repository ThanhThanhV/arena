package com.academy.arena.repository;

import com.academy.arena.domain.entity.OriginalItemStack;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface OriginalItemStackRepository extends JpaRepository<OriginalItemStack, Long> {
    List<OriginalItemStack> findByPlayerIdOrderByItemIdAsc(Long playerId);

    Optional<OriginalItemStack> findByPlayerIdAndItemId(Long playerId, int itemId);

    void deleteByPlayerId(Long playerId);
}
