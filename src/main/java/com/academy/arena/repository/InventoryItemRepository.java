package com.academy.arena.repository;

import com.academy.arena.domain.entity.InventoryItem;
import com.academy.arena.domain.enums.InventoryItemCode;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface InventoryItemRepository extends JpaRepository<InventoryItem, Long> {
    long countByPlayerId(Long playerId);
    List<InventoryItem> findByPlayerIdOrderByIdAsc(Long playerId);
    Optional<InventoryItem> findByPlayerIdAndItemCode(Long playerId, InventoryItemCode itemCode);
    void deleteByPlayerId(Long playerId);
}
